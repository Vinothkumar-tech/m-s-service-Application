from pathlib import Path
from decimal import Decimal
from datetime import timedelta
import random
import urllib.parse
# pyrefly: ignore[missing-import, untyped-import]
from django.utils import timezone
# pyrefly: ignore[missing-import, untyped-import]
from django.core.mail import send_mail
# pyrefly: ignore[missing-import, untyped-import]
from django.conf import settings

# pyrefly: ignore[missing-import]
from .models import (
    UserLogin,
    CustomerAddress,
    Notification,
    NotificationLog,
    FCMDeviceToken,
    Invoice,
    ServiceOTP,
)


def _send_fcm_push(tokens, title, body, data=None):
    """
    Safely sends FCM push notifications using Firebase Admin SDK and service account key.
    """
    if not tokens:
        return 0

    try:
        # pyrefly: ignore[missing-import]
        import firebase_admin
        # pyrefly: ignore[missing-import]
        from firebase_admin import credentials, messaging

        if not firebase_admin._apps:
            key_path = Path(__file__).resolve().parent.parent / 'firebase-service-account.json'
            if key_path.exists():
                cred = credentials.Certificate(str(key_path))
                firebase_admin.initialize_app(cred)

        if firebase_admin._apps:
            sent = 0
            for t in tokens:
                try:
                    clean_data = {str(k): str(v) for k, v in (data or {}).items()}
                    msg = messaging.Message(
                        notification=messaging.Notification(
                            title=title,
                            body=body,
                        ),
                        data=clean_data,
                        token=t,
                    )
                    messaging.send(msg)
                    sent += 1
                except Exception as err:
                    print(f"[FCM push dispatch notice for {t[:12]}...]: {err}")
            return sent
    except Exception as fe:
        print(f"[Firebase Admin SDK dispatch notice]: {fe}")
    return 0


def _get_customer_location(customer):
    """Resolves full street address and city for a customer."""
    if not customer:
        return 'Chennai'
    try:
        addr_obj = CustomerAddress.objects.filter(customer=customer).order_by('-is_default').first()
        if addr_obj and addr_obj.address_line1:
            parts = [p for p in [addr_obj.address_line1, addr_obj.address_line2, addr_obj.city, addr_obj.pincode] if p]
            return ', '.join(parts)
    except Exception:
        pass
    return 'Chennai'


# ==============================================================================
# 1. NEW SERVICE REQUEST CREATED -> NOTIFY ADMIN
# ==============================================================================

def notify_admin_on_service_request(complaint, service_type, customer, location, desc, schedule_date='', schedule_time=''):
    """
    Dispatches detailed notification to ALL Admins when a service request is booked:
    Includes:
      - Service Type & description
      - Customer Name & Mobile number
      - Exact Location / Address
      - Schedule Date & Time Slot
    """
    clean_service = (service_type or complaint.complaint_title or 'General Service').strip()
    clean_desc = (desc or complaint.complaint_description or clean_service).strip()
    final_location = (location or '').strip()
    if not final_location or final_location.lower() == 'chennai':
        final_location = _get_customer_location(customer)

    notif_title = f"🔔 New Service Request #{complaint.complaint_id}: {clean_service}"
    sched_info = f" | ⏰ Slot: {schedule_date} {schedule_time}".rstrip() if (schedule_date or schedule_time) else ""
    notif_message = (
        f"🛠️ Service: {clean_service} | 📍 Location: {final_location} | "
        f"👤 Customer: {customer.customer_name} ({customer.mobile_number}) | 📝 Issue: {clean_desc}{sched_info}"
    )

    # 1. DB Notification for all Admins
    for adm in UserLogin.objects.filter(role__role_name='Admin'):
        try:
            notif = Notification.objects.create(
                user=adm,
                title=notif_title,
                message=notif_message,
                notification_type='Service',
                is_read=False
            )
            NotificationLog.objects.create(
                notification=notif,
                delivery_method='APP',
                delivery_status='Sent'
            )
        except Exception as e:
            print(f"[DB Admin Notification notice]: {e}")

    # 1B. DB & FCM Notification for Customer (Booking Confirmation)
    if customer and customer.user:
        cust_title = f"📝 Service Booked Successfully: #{complaint.complaint_id}"
        cust_msg = (
            f"Dear {customer.customer_name}, your request for {clean_service} has been received. "
            f"Admin will verify and assign a technician shortly.{sched_info}"
        )
        try:
            notif_c = Notification.objects.create(
                user=customer.user,
                title=cust_title,
                message=cust_msg,
                notification_type='Service',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_c, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[DB Customer Booking Confirmation notice]: {e}")

        cust_tokens = list(FCMDeviceToken.objects.filter(user=customer.user, is_active=True).values_list('fcm_token', flat=True))
        if not cust_tokens:
            cust_tokens = list(FCMDeviceToken.objects.filter(app_role__iexact='Customer', is_active=True).values_list('fcm_token', flat=True))

        _send_fcm_push(
            tokens=cust_tokens,
            title=cust_title,
            body=cust_msg,
            data={
                'notification_type': 'Service',
                'complaint_id': str(complaint.complaint_id),
                'service_type': str(clean_service),
                'route': '/orders',
                'click_action': 'FLUTTER_NOTIFICATION_CLICK',
            }
        )

    # 2. FCM Push to Admin devices
    admin_tokens = list(
        FCMDeviceToken.objects.filter(is_active=True, app_role__iexact='Admin')
        .values_list('fcm_token', flat=True)
    )
    _send_fcm_push(
        tokens=admin_tokens,
        title=f"🔔 New Service: {clean_service}",
        body=f"📍 Location: {final_location}\n👤 {customer.customer_name} ({customer.mobile_number})\n🛠️ {clean_service}: {clean_desc[:60]}",
        data={
            'notification_type': 'Service',
            'complaint_id': str(complaint.complaint_id),
            'service_type': str(clean_service),
            'location': str(final_location),
            'customer_name': str(customer.customer_name),
            'customer_mobile': str(customer.mobile_number),
            'route': '/services',
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        }
    )


def generate_service_otp(complaint, technician=None, customer=None, validity_minutes=10):
    """
    Generates a secure 4-digit Service OTP with 10-minute validity
    when technician reaches the customer's place (or upon resend after 10 minutes).
    """
    if not complaint:
        return None

    cust = customer or complaint.customer
    tech = technician or (complaint.assignments.last().technician if complaint.assignments.exists() else None)

    # Invalidate previous unverified OTPs for this complaint
    ServiceOTP.objects.filter(complaint=complaint, is_verified=False).delete()

    # Generate 4-digit code (1000 - 9999)
    otp_code = str(random.randint(1000, 9999))
    expires_at = timezone.now() + timedelta(minutes=validity_minutes)

    otp_obj = ServiceOTP.objects.create(
        complaint=complaint,
        technician=tech,
        customer=cust,
        otp_code=otp_code,
        is_verified=False,
        expires_at=expires_at,
    )
    return otp_obj


# ==============================================================================
# 2. ADMIN ASSIGNS COMPLAINT -> NOTIFY TECHNICIAN & CUSTOMER
# ==============================================================================

def notify_parties_on_assignment(complaint, technician, remarks=''):
    """
    Step 1: Admin assigns free technician to complaint
    -> Technician receives job assignment alert (tapping opens job to Accept / OK)
    -> Customer receives notification that technician has been assigned
    (Note: 10-min Service OTP is generated when technician clicks 'Reached Customer Place')
    """
    if not technician or not complaint:
        return

    cust = complaint.customer
    location = _get_customer_location(cust)
    cust_name = cust.customer_name if cust else 'Customer'
    cust_phone = cust.mobile_number if cust else ''
    service_name = complaint.complaint_title or 'Appliance Service'
    tech_name = technician.technician_name or 'Assigned Technician'
    tech_phone = technician.mobile_number or ''

    # --- A. NOTIFY TECHNICIAN ---
    if technician.user:
        tech_title = f"🔧 New Job Assigned: #{complaint.complaint_id}"
        tech_msg = (
            f"Tap to review & Accept (OK) | 🛠️ {service_name} | 📍 Location: {location} | "
            f"👤 Customer: {cust_name} ({cust_phone}) | 📝 {(complaint.complaint_description or '')[:80]}"
        )
        try:
            notif_tech = Notification.objects.create(
                user=technician.user,
                title=tech_title,
                message=tech_msg,
                notification_type='Job',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_tech, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[DB Tech Assignment notice]: {e}")

        # FCM to Technician
        tech_tokens = list(
            FCMDeviceToken.objects.filter(user=technician.user, is_active=True).values_list('fcm_token', flat=True)
        )
        if not tech_tokens:
            tech_tokens = list(FCMDeviceToken.objects.filter(app_role__iexact='Technician', is_active=True).values_list('fcm_token', flat=True))

        _send_fcm_push(
            tokens=tech_tokens,
            title=tech_title,
            body=f"📍 {location}\n👤 {cust_name} ({cust_phone})\n🛠️ {service_name} — Tap to Accept!",
            data={
                'notification_type': 'Job',
                'complaint_id': str(complaint.complaint_id),
                'job_id': f"JOB-{2000 + complaint.complaint_id}",
                'service_type': str(service_name),
                'location': str(location),
                'customer_name': str(cust_name),
                'customer_mobile': str(cust_phone),
                'route': '/jobs',
                'click_action': 'FLUTTER_NOTIFICATION_CLICK',
            }
        )

    # --- B. NOTIFY CUSTOMER ---
    cust_title = f"👨‍🔧 Technician Assigned: #{complaint.complaint_id}"
    cust_msg = (
        f"Dear {cust_name}, Technician {tech_name} (📞 {tech_phone}) has been assigned to your complaint #{complaint.complaint_id} ({service_name}). "
        f"You will be notified as soon as the technician confirms and starts heading to your place."
    )
    if cust and cust.user:
        try:
            notif_cust = Notification.objects.create(
                user=cust.user,
                title=cust_title,
                message=cust_msg,
                notification_type='Service',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_cust, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[DB Customer Assignment notice]: {e}")

    # FCM to Customer
    cust_tokens = []
    if cust and cust.user:
        cust_tokens = list(FCMDeviceToken.objects.filter(user=cust.user, is_active=True).values_list('fcm_token', flat=True))
    if not cust_tokens:
        cust_tokens = list(FCMDeviceToken.objects.filter(app_role__iexact='Customer', is_active=True).values_list('fcm_token', flat=True))

    _send_fcm_push(
        tokens=cust_tokens,
        title=cust_title,
        body=f"Technician {tech_name} ({tech_phone}) has been assigned to your service request #{complaint.complaint_id}.",
        data={
            'notification_type': 'Service',
            'complaint_id': str(complaint.complaint_id),
            'technician_name': str(tech_name),
            'technician_phone': str(tech_phone),
            'route': '/orders',
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        }
    )


def notify_technician_doorstep_arrival(complaint, technician, force_regenerate=False):
    """
    Called when technician clicks 'Reached Customer Place' (or 'Resend OTP' after 10 mins).
    1. Generates a fresh 4-digit Service OTP valid for 10 MINUTES.
    2. Notifies Customer: Technician reached your place + shows 10-min OTP in Customer App!
    3. Notifies Admin: Automated live update that Technician reached customer place & OTP generated.
    Returns the active ServiceOTP instance.
    """
    if not complaint or not technician:
        return None

    cust = complaint.customer
    cust_name = cust.customer_name if cust else 'Customer'
    tech_name = technician.technician_name or 'Assigned Technician'
    tech_phone = technician.mobile_number or ''
    service_name = complaint.complaint_title or 'Appliance Service'
    location = _get_customer_location(cust)

    # Get active non-expired OTP or generate a fresh 10-minute OTP
    active_otp = None
    if not force_regenerate:
        active_otp = ServiceOTP.objects.filter(
            complaint=complaint,
            is_verified=False,
            expires_at__gt=timezone.now()
        ).first()
    if not active_otp:
        active_otp = generate_service_otp(complaint, technician=technician, customer=cust, validity_minutes=10)
    otp_code = active_otp.otp_code if active_otp else ""

    # A. Notify Admin: Automated update that technician reached customer place
    action_label = "OTP Re-generated (10 min)" if force_regenerate else "Reached Customer Place & 10-min OTP Generated"
    admin_title = f"📍 Tech Reached Customer Place: #{complaint.complaint_id}"
    admin_msg = (
        f"Technician {tech_name} (📞 {tech_phone}) reached customer {cust_name}'s place ({location}) "
        f"for service #{complaint.complaint_id} ({service_name}). Status: {action_label}."
    )
    for adm in UserLogin.objects.filter(role__role_name='Admin'):
        try:
            notif_adm = Notification.objects.create(
                user=adm,
                title=admin_title,
                message=admin_msg,
                notification_type='Service',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_adm, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[DB Admin Tech Arrival notice]: {e}")

    admin_tokens = list(FCMDeviceToken.objects.filter(is_active=True, app_role__iexact='Admin').values_list('fcm_token', flat=True))
    _send_fcm_push(
        tokens=admin_tokens,
        title=admin_title,
        body=admin_msg,
        data={
            'notification_type': 'Service',
            'complaint_id': str(complaint.complaint_id),
            'status': 'Arrived',
            'technician_name': str(tech_name),
            'customer_name': str(cust_name),
            'route': '/services',
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        }
    )

    # B. Notify Customer: Technician arrived & 10-min OTP generated in app
    cust_title = f"📍 Technician Reached Your Place! (#{complaint.complaint_id})"
    cust_msg = (
        f"Dear {cust_name}, Technician {tech_name} (📞 {tech_phone}) has reached your doorstep for {service_name}.\n"
        f"🔐 Your Service Start OTP is: {otp_code} (Valid for 10 minutes).\n"
        f"Share this OTP with the technician to verify and start work."
    )
    if cust and cust.user:
        try:
            notif_cust = Notification.objects.create(
                user=cust.user,
                title=cust_title,
                message=cust_msg,
                notification_type='Service',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_cust, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[DB Customer Tech Arrival notice]: {e}")

    cust_tokens = []
    if cust and cust.user:
        cust_tokens = list(FCMDeviceToken.objects.filter(user=cust.user, is_active=True).values_list('fcm_token', flat=True))
    if not cust_tokens:
        cust_tokens = list(FCMDeviceToken.objects.filter(app_role__iexact='Customer', is_active=True).values_list('fcm_token', flat=True))

    _send_fcm_push(
        tokens=cust_tokens,
        title=cust_title,
        body=cust_msg,
        data={
            'notification_type': 'Service',
            'complaint_id': str(complaint.complaint_id),
            'technician_name': str(tech_name),
            'technician_phone': str(tech_phone),
            'service_otp': str(otp_code),
            'otp_expires_at': active_otp.expires_at.isoformat() if active_otp else '',
            'route': '/orders',
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        }
    )
    return active_otp


def notify_on_service_otp_verified(complaint, technician):
    """
    Called when technician submits valid 10-min OTP received from customer.
    1. Customer receives: 'Verified! Correct Technician confirmed' + work timer started.
    2. Technician receives: 'Verified OK! Correct Customer confirmed' + work timer started.
    3. Admin receives: Automated live update that OTP verified & work duration timer started.
    """
    if not complaint:
        return

    cust = complaint.customer
    cust_name = cust.customer_name if cust else 'Customer'
    tech_name = technician.technician_name if technician else 'Technician'
    tech_phone = technician.mobile_number if technician else ''
    service_name = complaint.complaint_title or 'Appliance Service'

    # A. Customer Alert: Correct Technician Verified & Live Timer Started
    cust_title = f"✅ Correct Technician Verified! Service Started (#{complaint.complaint_id})"
    cust_msg = (
        f"Dear {cust_name}, OTP verified successfully! "
        f"Correct Technician {tech_name} (📞 {tech_phone}) is confirmed at your doorstep. "
        f"Service work & live duration timer have started for your {service_name}."
    )
    if cust and cust.user:
        try:
            notif_cust = Notification.objects.create(
                user=cust.user,
                title=cust_title,
                message=cust_msg,
                notification_type='Service',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_cust, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[DB Customer OTP Verified notice]: {e}")

    cust_tokens = []
    if cust and cust.user:
        cust_tokens = list(FCMDeviceToken.objects.filter(user=cust.user, is_active=True).values_list('fcm_token', flat=True))
    if not cust_tokens:
        cust_tokens = list(FCMDeviceToken.objects.filter(app_role__iexact='Customer', is_active=True).values_list('fcm_token', flat=True))

    _send_fcm_push(
        tokens=cust_tokens,
        title=cust_title,
        body=cust_msg,
        data={
            'notification_type': 'Service',
            'complaint_id': str(complaint.complaint_id),
            'status': 'In Progress',
            'route': '/orders',
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        }
    )

    # B. Technician Alert: Correct Customer Verified OK & Work Timer Running
    if technician and technician.user:
        tech_title = f"✅ Correct Customer Verified OK! (#{complaint.complaint_id})"
        tech_msg = (
            f"Customer OTP verified OK! Correct customer ({cust_name}) confirmed for complaint #{complaint.complaint_id}. "
            f"Work duration timer is now running."
        )
        try:
            notif_tech = Notification.objects.create(
                user=technician.user,
                title=tech_title,
                message=tech_msg,
                notification_type='Job',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_tech, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[DB Tech OTP Verified notice]: {e}")

        tech_tokens = list(FCMDeviceToken.objects.filter(user=technician.user, is_active=True).values_list('fcm_token', flat=True))
        _send_fcm_push(
            tokens=tech_tokens,
            title=tech_title,
            body=tech_msg,
            data={
                'notification_type': 'Job',
                'complaint_id': str(complaint.complaint_id),
                'status': 'In Progress',
                'route': '/jobs',
                'click_action': 'FLUTTER_NOTIFICATION_CLICK',
            }
        )

    # C. Admin Alert: Tech & Customer Verified OTP
    admin_title = f"✅ OTP Verified & Service Started: #{complaint.complaint_id}"
    admin_msg = (
        f"Technician {tech_name} has verified customer {cust_name}'s OTP on-site. "
        f"Service #{complaint.complaint_id} ({service_name}) is now actively In Progress."
    )
    for adm in UserLogin.objects.filter(role__role_name='Admin'):
        try:
            notif_adm = Notification.objects.create(
                user=adm,
                title=admin_title,
                message=admin_msg,
                notification_type='Service',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_adm, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[DB Admin OTP Verified notice]: {e}")

    admin_tokens = list(FCMDeviceToken.objects.filter(is_active=True, app_role__iexact='Admin').values_list('fcm_token', flat=True))
    _send_fcm_push(
        tokens=admin_tokens,
        title=admin_title,
        body=admin_msg,
        data={
            'notification_type': 'Service',
            'complaint_id': str(complaint.complaint_id),
            'status': 'In Progress',
            'route': '/services',
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        }
    )



# ==============================================================================
# 3. TECHNICIAN ACCEPTS / ARRIVES ON SITE -> NOTIFY CUSTOMER & ADMIN
# ==============================================================================

def notify_customer_on_technician_accept(complaint, technician, action_type='On The Way', eta=''):
    """
    Step 2: Technician accepts complaint & is on the way (with ETA) OR arrives on customer site
    -> Customer gets notification with full Technician details (Name, Phone, ETA)!
    -> Admin also gets notification that Technician accepted & is on the way (or arrived on site)!
    """
    if not complaint or not technician:
        return

    from datetime import timedelta
    cust = complaint.customer
    cust_name = cust.customer_name if cust else 'Customer'
    tech_name = technician.technician_name or 'Your Technician'
    tech_phone = technician.mobile_number or ''
    service_name = complaint.complaint_title or 'Appliance Service'
    location = _get_customer_location(cust)

    is_travel = str(action_type).lower() in ['travel', 'on the way', 'accept', 'accepted']

    # Resolve estimated arrival time (ETA)
    if not eta or not str(eta).strip():
        # Default approx ETA: 30-45 minutes from now
        approx_time = (timezone.now() + timedelta(minutes=35)).strftime('%I:%M %p')
        eta_str = f"Within 30–45 mins (approx. {approx_time})"
    else:
        eta_str = str(eta).strip()

    if is_travel:
        # A. Customer Alert: Tech Accepted & ETA (technician yappa varuvar)
        cust_title = f"🚗 Technician Accepted & On The Way! (#{complaint.complaint_id})"
        cust_msg = (
            f"Dear {cust_name}, Technician {tech_name} (📞 {tech_phone}) has accepted your service request for {service_name}. "
            f"⏱️ Expected Arrival: {eta_str}. You can reach them directly at {tech_phone}."
        )

        # B. Admin Alert: Tech Accepted Job & ETA
        admin_title = f"🚗 Tech Accepted Job #{complaint.complaint_id}: {service_name}"
        admin_msg = (
            f"Technician {tech_name} (📞 {tech_phone}) has accepted service #{complaint.complaint_id} ({service_name}) "
            f"for customer {cust_name} and is en route. ⏱️ ETA: {eta_str} | 📍 Location: {location}."
        )
    else:
        # A. Customer Alert: Technician Arrived at Customer Place
        cust_title = f"📍 Technician Arrived at Your Location! (#{complaint.complaint_id})"
        cust_msg = (
            f"Dear {cust_name}, Technician {tech_name} (📞 {tech_phone}) has arrived at your address/premises and started "
            f"inspection and service on your {service_name}."
        )

        # B. Admin Alert: Technician Arrived on Site
        admin_title = f"📍 Tech Arrived on Site: #{complaint.complaint_id}"
        admin_msg = (
            f"Technician {tech_name} has arrived at customer {cust_name}'s site ({location}) and started service "
            f"#{complaint.complaint_id} ({service_name})."
        )

    # 1. DB & FCM to Customer
    target_user = None
    if cust and cust.user:
        target_user = cust.user
    elif cust:
        target_user = UserLogin.objects.filter(username=cust.mobile_number).first() or UserLogin.objects.filter(role__role_name='Customer').first()

    if target_user:
        try:
            notif_cust = Notification.objects.create(
                user=target_user,
                title=cust_title,
                message=cust_msg,
                notification_type='Service',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_cust, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[DB Customer Tech Status notice]: {e}")

    cust_tokens = []
    if target_user:
        cust_tokens = list(FCMDeviceToken.objects.filter(user=target_user, is_active=True).values_list('fcm_token', flat=True))
    if not cust_tokens:
        cust_tokens = list(FCMDeviceToken.objects.filter(app_role__iexact='Customer', is_active=True).values_list('fcm_token', flat=True))

    _send_fcm_push(
        tokens=cust_tokens,
        title=cust_title,
        body=cust_msg,
        data={
            'notification_type': 'Service',
            'complaint_id': str(complaint.complaint_id),
            'technician_name': str(tech_name),
            'technician_phone': str(tech_phone),
            # pyrefly: ignore[unnecessary-type-conversion]
            'eta': str(eta_str) if is_travel else '',
            'action_type': str(action_type),
            'route': '/orders',
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        }
    )

    # 2. DB & FCM to Admin
    for adm in UserLogin.objects.filter(role__role_name='Admin'):
        try:
            notif_adm = Notification.objects.create(
                user=adm,
                title=admin_title,
                message=admin_msg,
                notification_type='Service',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_adm, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[DB Admin Tech Status notice]: {e}")

    admin_tokens = list(FCMDeviceToken.objects.filter(is_active=True, app_role__iexact='Admin').values_list('fcm_token', flat=True))
    _send_fcm_push(
        tokens=admin_tokens,
        title=admin_title,
        body=admin_msg,
        data={
            'notification_type': 'Service',
            'complaint_id': str(complaint.complaint_id),
            'technician_name': str(tech_name),
            'technician_phone': str(tech_phone),
            # pyrefly: ignore[unnecessary-type-conversion]
            'eta': str(eta_str) if is_travel else '',
            'action_type': str(action_type),
            'route': '/services',
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        }
    )


# ==============================================================================
# 4. TECHNICIAN COMPLETES COMPLAINT -> NOTIFY ADMIN & CUSTOMER
# ==============================================================================

def notify_parties_on_job_completed(complaint, technician, final_notes=''):
    """
    Step 3: Technician completes complaint
    -> Admin receives alert to review, generate bill & close complaint
    -> Customer receives completion notice & bill preparation status
    """
    if not complaint:
        return

    cust = complaint.customer
    cust_name = cust.customer_name if cust else 'Customer'
    tech_name = technician.technician_name if technician else 'Technician'
    service_name = complaint.complaint_title or 'Appliance Service'

    # --- A. NOTIFY ADMIN ---
    admin_title = f"✅ Service Completed by Tech: #{complaint.complaint_id}"
    admin_msg = (
        f"Technician {tech_name} has completed service #{complaint.complaint_id} ({service_name}) for {cust_name}. "
        f"Notes: '{final_notes or 'Service Completed'}'. Please review bill and verify to close."
    )
    for adm in UserLogin.objects.filter(role__role_name='Admin'):
        try:
            notif_adm = Notification.objects.create(
                user=adm,
                title=admin_title,
                message=admin_msg,
                notification_type='Service',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_adm, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[DB Admin Completion notice]: {e}")

    admin_tokens = list(FCMDeviceToken.objects.filter(is_active=True, app_role__iexact='Admin').values_list('fcm_token', flat=True))
    _send_fcm_push(
        tokens=admin_tokens,
        title=admin_title,
        body=f"Tech {tech_name} completed service #{complaint.complaint_id} for {cust_name}. Ready for review & close.",
        data={
            'notification_type': 'Service',
            'complaint_id': str(complaint.complaint_id),
            'status': 'Completed',
            'route': '/services',
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        }
    )

    # --- B. NOTIFY CUSTOMER ---
    cust_title = f"✅ Service Completed: #{complaint.complaint_id}"
    cust_msg = (
        f"Dear {cust_name}, your service #{complaint.complaint_id} ({service_name}) has been successfully completed by Technician {tech_name}. "
        f"Your invoice receipt will be sent shortly."
    )
    if cust and cust.user:
        try:
            notif_cust = Notification.objects.create(
                user=cust.user,
                title=cust_title,
                message=cust_msg,
                notification_type='Service',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_cust, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[DB Customer Completion notice]: {e}")

    cust_tokens = []
    if cust and cust.user:
        cust_tokens = list(FCMDeviceToken.objects.filter(user=cust.user, is_active=True).values_list('fcm_token', flat=True))
    if not cust_tokens:
        cust_tokens = list(FCMDeviceToken.objects.filter(app_role__iexact='Customer', is_active=True).values_list('fcm_token', flat=True))

    _send_fcm_push(
        tokens=cust_tokens,
        title=cust_title,
        body=cust_msg,
        data={
            'notification_type': 'Service',
            'complaint_id': str(complaint.complaint_id),
            'status': 'Completed',
            'route': '/orders',
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        }
    )


# ==============================================================================
# 5. BILL GENERATED -> DISPATCH VIA WHATSAPP, EMAIL & CUSTOMER NOTIFICATION
# ==============================================================================

def notify_customer_and_send_invoice(invoice, base_url=None):
    """
    Step 4: Bill generated & sent
    -> Formats WhatsApp direct click-to-chat receipt URL
    -> Dispatches Email with official PDF Tax Invoice attachment
    -> Dispatches In-App & FCM Push notification to Customer & Admin
    """
    if not invoice:
        return {}

    cust = invoice.customer
    cust_name = cust.customer_name if cust else "Valued Customer"
    cust_mobile = cust.mobile_number if cust else ""
    cust_email = cust.email if (cust and cust.email) else ""
    inv_no = invoice.invoice_number
    inv_date = invoice.invoice_date.strftime('%d-%b-%Y') if invoice.invoice_date else timezone.now().strftime('%d-%b-%Y')
    total_str = f"{invoice.grand_total:,.2f}"
    status_val = invoice.invoice_status
    service = invoice.complaint.complaint_title if (invoice.complaint and invoice.complaint.complaint_title) else "Appliance Service"

    # Item breakdown
    items = []
    for d in invoice.items.all():
        if d.item_type == 'SERVICE':
            items.append(f"• {d.description}: Rs. {d.amount:,.2f}")
        else:
            items.append(f"• {d.description} (Qty {d.quantity}): Rs. {d.amount:,.2f}")
    if not items:
        items.append(f"• Service Charge: Rs. {invoice.subtotal:,.2f}")
    items_text = "\n".join(items)

    resolved_base = (base_url or getattr(settings, 'BACKEND_BASE_URL', 'http://127.0.0.1:8000')).rstrip('/')
    pdf_url = f"{resolved_base}/api/bills/{inv_no}/pdf/"

    share_text = (
        f"🧾 *M.S. SERVICE INVOICE RECEIPT*\n"
        f"━━━━━━━━━━━━━━━━━━━━\n"
        f"Invoice No : *{inv_no}*\n"
        f"Date       : {inv_date}\n"
        f"Customer   : *{cust_name}*\n"
        f"Mobile     : {cust_mobile}\n"
        f"Service    : {service}\n"
        f"━━━━━━━━━━━━━━━━━━━━\n"
        f"*Itemized Charges:*\n"
        f"{items_text}\n"
        f"Subtotal   : Rs. {invoice.subtotal:,.2f}\n"
        f"GST Tax    : Rs. {invoice.tax_amount:,.2f}\n"
        f"Discount   : Rs. {invoice.discount_amount:,.2f}\n"
        f"━━━━━━━━━━━━━━━━━━━━\n"
        f"💰 *Grand Total : Rs. {total_str}*\n"
        f"Status     : *{status_val.upper()}*\n"
        f"━━━━━━━━━━━━━━━━━━━━\n"
        f"📄 *Download Official PDF Tax Invoice:*\n{pdf_url}\n"
        f"━━━━━━━━━━━━━━━━━━━━\n"
        f"Thank you for choosing M.S. Service Centre!\n"
        f"📞 Helpline: 9845012345 | ✉️ support@msservice.in"
    )

    encoded = urllib.parse.quote(share_text)
    clean_mob = ''.join(c for c in str(cust_mobile) if c.isdigit())
    if len(clean_mob) == 10:
        clean_mob = f"91{clean_mob}"
    whatsapp_url = f"https://wa.me/{clean_mob}?text={encoded}" if clean_mob else f"https://wa.me/?text={encoded}"

    # Email dispatch with official PDF Tax Invoice attachment
    email_sent = False
    if cust_email:
        try:
            # pyrefly: ignore[missing-import, untyped-import]
            from django.core.mail import EmailMultiAlternatives
            from .pdf_generator import generate_invoice_pdf_buffer

            email_msg = EmailMultiAlternatives(
                subject=f"M.S. Service Official PDF Tax Invoice #{inv_no}",
                body=share_text.replace('*', ''),
                from_email=getattr(settings, 'DEFAULT_FROM_EMAIL', 'MS Service Centre <vijyokumar@gmail.com>'),
                to=[cust_email],
            )
            try:
                pdf_buf = generate_invoice_pdf_buffer(invoice)
                email_msg.attach(f"Invoice_{inv_no}.pdf", pdf_buf.getvalue(), 'application/pdf')
            except Exception as pdf_err:
                print(f"[PDF Attachment notice]: {pdf_err}")

            email_msg.send(fail_silently=True)
            email_sent = True
        except Exception as ee:
            print(f"[Email dispatch notice]: {ee}")

    # In-App & DB Notification for Customer
    cust_title = f"🧾 Bill Ready & PDF Invoice: #{inv_no}"
    cust_msg = f"Dear {cust_name}, your official bill #{inv_no} for Rs.{total_str} has been automatically created ({status_val}). Tap to view/download PDF."
    if cust and cust.user:
        try:
            notif = Notification.objects.create(
                user=cust.user,
                title=cust_title,
                message=cust_msg,
                notification_type='Billing',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[DB Bill Customer Notification notice]: {e}")

    # Automated Live Update Notification for Admin (Bill Generated)
    admin_bill_title = f"🧾 Bill Auto-Generated: #{inv_no}"
    admin_bill_msg = (
        f"Invoice #{inv_no} for Rs.{total_str} ({status_val}) created for customer {cust_name} "
        f"(Service: {service}). PDF ready & customer notified."
    )
    for adm in UserLogin.objects.filter(role__role_name='Admin'):
        try:
            notif_adm = Notification.objects.create(
                user=adm,
                title=admin_bill_title,
                message=admin_bill_msg,
                notification_type='Payment',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_adm, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[DB Admin Bill Notification notice]: {e}")

    admin_tokens = list(FCMDeviceToken.objects.filter(is_active=True, app_role__iexact='Admin').values_list('fcm_token', flat=True))
    _send_fcm_push(
        tokens=admin_tokens,
        title=admin_bill_title,
        body=admin_bill_msg,
        data={
            'notification_type': 'Payment',
            'invoice_id': str(inv_no),
            # pyrefly: ignore[unnecessary-type-conversion]
            'amount': str(total_str),
            'status': str(status_val),
            'route': '/billing',
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        }
    )

    # FCM Push to Customer
    cust_tokens = []
    if cust and cust.user:
        cust_tokens = list(FCMDeviceToken.objects.filter(user=cust.user, is_active=True).values_list('fcm_token', flat=True))
    if not cust_tokens:
        cust_tokens = list(FCMDeviceToken.objects.filter(app_role__iexact='Customer', is_active=True).values_list('fcm_token', flat=True))

    _send_fcm_push(
        tokens=cust_tokens,
        title=cust_title,
        body=f"Bill #{inv_no} for Rs.{total_str} has been generated ({status_val}).",
        data={
            'notification_type': 'Billing',
            'invoice_id': str(inv_no),
            # pyrefly: ignore[unnecessary-type-conversion]
            'amount': str(total_str),
            'status': str(status_val),
            'route': '/bills',
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        }
    )

    return {
        'invoiceId': inv_no,
        'customerName': cust_name,
        'customerMobile': cust_mobile,
        'customerEmail': cust_email,
        'totalAmount': float(invoice.grand_total),
        'status': status_val,
        'shareText': share_text,
        'whatsappUrl': whatsapp_url,
        'emailSent': email_sent,
        'pdfUrl': pdf_url,
    }


# ==============================================================================
# 6. ADMIN CHECKS & CLOSES COMPLAINT -> NOTIFY CUSTOMER & TECHNICIAN
# ==============================================================================

def notify_parties_on_complaint_closed(complaint):
    """
    Step 5: Admin verifies and closes the complaint
    -> Customer receives thank-you closure confirmation
    -> Technician receives job approval notice
    """
    if not complaint:
        return

    cust = complaint.customer
    cust_name = cust.customer_name if cust else "Valued Customer"
    service_name = complaint.complaint_title or "Appliance Service"

    # --- A. NOTIFY CUSTOMER ---
    cust_title = f"✨ Service Verified & Closed: #{complaint.complaint_id}"
    cust_msg = (
        f"Dear {cust_name}, your complaint #{complaint.complaint_id} ({service_name}) has been verified and successfully closed by Admin. "
        f"Thank you for choosing M.S. Service Centre! We value your feedback."
    )
    if cust and cust.user:
        try:
            notif_cust = Notification.objects.create(
                user=cust.user,
                title=cust_title,
                message=cust_msg,
                notification_type='Service',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_cust, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[DB Customer Close notice]: {e}")

    cust_tokens = []
    if cust and cust.user:
        cust_tokens = list(FCMDeviceToken.objects.filter(user=cust.user, is_active=True).values_list('fcm_token', flat=True))
    if not cust_tokens:
        cust_tokens = list(FCMDeviceToken.objects.filter(app_role__iexact='Customer', is_active=True).values_list('fcm_token', flat=True))

    _send_fcm_push(
        tokens=cust_tokens,
        title=cust_title,
        body=cust_msg,
        data={
            'notification_type': 'Service',
            'complaint_id': str(complaint.complaint_id),
            'status': 'Closed',
            'route': '/orders',
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        }
    )

    # --- B. NOTIFY TECHNICIAN ---
    assign = complaint.assignments.last()
    tech = assign.technician if assign else None
    if tech and tech.user:
        tech_title = f"✨ Job Closed & Approved: #{complaint.complaint_id}"
        tech_msg = f"Job #{complaint.complaint_id} ({service_name}) for {cust_name} has been verified and approved by Admin."
        try:
            notif_tech = Notification.objects.create(
                user=tech.user,
                title=tech_title,
                message=tech_msg,
                notification_type='Job',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_tech, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[DB Tech Close notice]: {e}")

        tech_tokens = list(FCMDeviceToken.objects.filter(user=tech.user, is_active=True).values_list('fcm_token', flat=True))
        if not tech_tokens:
            tech_tokens = list(FCMDeviceToken.objects.filter(app_role__iexact='Technician', is_active=True).values_list('fcm_token', flat=True))

        _send_fcm_push(
            tokens=tech_tokens,
            title=tech_title,
            body=tech_msg,
            data={
                'notification_type': 'Job',
                'complaint_id': str(complaint.complaint_id),
                'status': 'Closed',
                'route': '/jobs',
                'click_action': 'FLUTTER_NOTIFICATION_CLICK',
            }
        )


# ==============================================================================
# 7. CUSTOMER SETTLES BILL (UPI / CASH) -> NOTIFY ADMIN, TECH & CUSTOMER
# ==============================================================================

def notify_on_payment_received(invoice, payment_mode='UPI', amount=None):
    """
    Step 6: Customer pays for completed service via UPI or Cash.
    Notifies:
    -> Customer with receipt confirmation
    -> Admin with real-time collection alert
    -> Technician with payment settlement confirmation
    """
    if not invoice:
        return

    complaint = getattr(invoice, 'complaint', None)
    cust = invoice.customer or (complaint.customer if complaint else None)
    cust_name = cust.customer_name if cust else "Customer"
    inv_no = invoice.invoice_number or f"INV-{invoice.pk}"
    pay_amount = float(amount or invoice.grand_total)
    cmp_id_str = f"#{complaint.complaint_id}" if complaint else inv_no

    mode_label = "Cash (Handover to Tech)" if "cash" in payment_mode.lower() else "UPI / Online"

    # --- A. NOTIFY CUSTOMER ---
    if cust and cust.user:
        cust_title = f"🎉 Payment Received: ₹{pay_amount:,.2f} ({mode_label})"
        cust_msg = f"Thank you {cust_name}! Your payment of ₹{pay_amount:,.2f} via {mode_label} for Invoice #{inv_no} has been recorded successfully."
        try:
            notif_c = Notification.objects.create(
                user=cust.user,
                title=cust_title,
                message=cust_msg,
                notification_type='Billing',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_c, delivery_method='APP', delivery_status='Sent')
        except Exception as e:
            print(f"[Notif Customer Pay Error]: {e}")

        cust_tokens = list(FCMDeviceToken.objects.filter(user=cust.user, is_active=True).values_list('fcm_token', flat=True))
        _send_fcm_push(
            tokens=cust_tokens,
            title=cust_title,
            body=cust_msg,
            data={
                'notification_type': 'Billing',
                'invoice_id': str(inv_no),
                'status': 'Paid',
                'route': '/bills',
                'click_action': 'FLUTTER_NOTIFICATION_CLICK',
            }
        )

    # --- B. NOTIFY ADMIN ---
    admin_users = UserLogin.objects.filter(role__role_name__in=['Admin', 'SuperAdmin'], is_active=True)
    admin_title = f"💰 Payment Collected: ₹{pay_amount:,.2f} ({mode_label})"
    admin_msg = f"{cust_name} paid ₹{pay_amount:,.2f} via {mode_label} for {cmp_id_str} (Invoice #{inv_no})."
    for adm in admin_users:
        try:
            notif_a = Notification.objects.create(
                user=adm,
                title=admin_title,
                message=admin_msg,
                notification_type='Billing',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_a, delivery_method='APP', delivery_status='Sent')
        except Exception:
            pass

    admin_tokens = list(FCMDeviceToken.objects.filter(app_role__iexact='Admin', is_active=True).values_list('fcm_token', flat=True))
    _send_fcm_push(
        tokens=admin_tokens,
        title=admin_title,
        body=admin_msg,
        data={
            'notification_type': 'Billing',
            'invoice_id': str(inv_no),
            'status': 'Paid',
            'route': '/billing',
            'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        }
    )

    # --- C. NOTIFY TECHNICIAN ---
    assign = complaint.assignments.last() if complaint else None
    tech = assign.technician if assign else None
    if tech and tech.user:
        tech_title = f"💵 Payment Settled: ₹{pay_amount:,.2f} ({mode_label})"
        tech_msg = f"Customer {cust_name} confirmed payment of ₹{pay_amount:,.2f} via {mode_label} for {cmp_id_str}."
        try:
            notif_t = Notification.objects.create(
                user=tech.user,
                title=tech_title,
                message=tech_msg,
                notification_type='Billing',
                is_read=False
            )
            NotificationLog.objects.create(notification=notif_t, delivery_method='APP', delivery_status='Sent')
        except Exception:
            pass
        tech_tokens = list(FCMDeviceToken.objects.filter(user=tech.user, is_active=True).values_list('fcm_token', flat=True))
        _send_fcm_push(
            tokens=tech_tokens,
            title=tech_title,
            body=tech_msg,
            data={
                'notification_type': 'Billing',
                'invoice_id': str(inv_no),
                'status': 'Paid',
                'route': '/jobs',
                'click_action': 'FLUTTER_NOTIFICATION_CLICK',
            }
        )


