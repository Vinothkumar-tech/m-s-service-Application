import random
import logging
from datetime import timedelta
# pyrefly: ignore[missing-import]
from django.utils import timezone
# pyrefly: ignore[missing-import]
from django.conf import settings
# pyrefly: ignore[missing-import]
from django.core.mail import EmailMultiAlternatives
# pyrefly: ignore[missing-import]
from .models import EmailOTP, UserLogin, AdminBasicInfo, TechnicianBasicInfo, CustomerBasicInfo

logger = logging.getLogger(__name__)


def resolve_email_from_identifier(identifier: str) -> str:
    """
    Given an email, username, or phone number, resolves the associated email address.
    """
    clean = (identifier or '').strip()
    if not clean:
        return ''

    # If it already looks like an email
    if '@' in clean:
        return clean.lower()

    # Try AdminBasicInfo
    admin = AdminBasicInfo.objects.filter(
        models_Q_helper(clean)
    ).first()
    if admin and admin.email:
        return admin.email.lower()

    # Try TechnicianBasicInfo
    clean_digits = ''.join(c for c in clean if c.isdigit())
    tech = TechnicianBasicInfo.objects.filter(
        models_Q_tech(clean, clean_digits)
    ).first()
    if tech and tech.email:
        return tech.email.lower()

    # Try CustomerBasicInfo
    cust = CustomerBasicInfo.objects.filter(
        models_Q_cust(clean, clean_digits)
    ).first()
    if cust and cust.email:
        return cust.email.lower()

    return ''


def models_Q_helper(clean):
    # pyrefly: ignore[missing-import]
    from django.db.models import Q
    return Q(email__iexact=clean) | Q(mobile_number=clean) | Q(user__username__iexact=clean)


def models_Q_tech(clean, clean_digits):
    # pyrefly: ignore[missing-import]
    from django.db.models import Q
    clean_id = clean.replace('TECH-', '').strip()
    q = Q(email__iexact=clean) | Q(user__username__iexact=clean)
    if clean_digits:
        q = q | Q(mobile_number=clean_digits)
    if clean_id.isdigit():
        q = q | Q(technician_id=int(clean_id))
    return q


def models_Q_cust(clean, clean_digits):
    # pyrefly: ignore[missing-import]
    from django.db.models import Q
    clean_id = clean.replace('CUST-', '').strip()
    q = Q(email__iexact=clean) | Q(user__username__iexact=clean)
    if clean_digits:
        q = q | Q(mobile_number=clean_digits)
    if clean_id.isdigit():
        q = q | Q(customer_id=int(clean_id))
    return q


def generate_and_send_email_otp(email: str, purpose: str = 'PASSWORD_RESET', user_name: str = '') -> tuple[bool, str, str]:
    """
    Generates a 6-digit OTP, saves it in Email_OTP table with a 10-minute expiry,
    and sends a branded HTML email using Django SMTP / Gmail.
    Returns: (success: bool, message: str, otp_code: str)
    """
    email_clean = (email or '').strip().lower()
    if not email_clean or '@' not in email_clean:
        return False, "Please provide a valid email address.", ""

    # Generate 6-digit numeric OTP
    otp_code = str(random.randint(100000, 999999))
    expires_at = timezone.now() + timedelta(minutes=10)

    # Invalidate previous unverified OTPs for this email and purpose
    EmailOTP.objects.filter(email=email_clean, purpose=purpose, is_verified=False).update(is_verified=True)

    # Create new active OTP record
    EmailOTP.objects.create(
        email=email_clean,
        otp_code=otp_code,
        purpose=purpose,
        is_verified=False,
        expires_at=expires_at,
    )

    # Map purpose to user-friendly label
    purpose_labels = {
        'PASSWORD_RESET': 'Password Reset',
        'LOGIN_OTP': 'Secure Account Login',
        'VERIFY_EMAIL': 'Email Verification',
    }
    purpose_title = purpose_labels.get(purpose, 'Account Verification')
    display_name = user_name or 'Valued User'

    subject = f"M.S. Service - Your Verification Code is {otp_code}"
    from_email = getattr(settings, 'DEFAULT_FROM_EMAIL', 'MS Service Centre <vijyokumar@gmail.com>')

    plain_message = (
        f"Hello {display_name},\n\n"
        f"Your One-Time Password (OTP) for {purpose_title} is:\n\n"
        f"    *** {otp_code} ***\n\n"
        f"This code will expire in 10 minutes.\n"
        f"If you did not request this OTP, please ignore this email or contact support.\n\n"
        f"Best regards,\n"
        f"M.S. Service Centre Team\n"
        f"Support: 9845012345 | support@msservice.in"
    )

    html_message = f"""<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>{purpose_title}</title>
</head>
<body style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, Helvetica, Arial, sans-serif; background-color: #f1f5f9; margin: 0; padding: 24px;">
  <div style="max-width: 520px; margin: 0 auto; background-color: #ffffff; border-radius: 16px; overflow: hidden; box-shadow: 0 10px 25px -5px rgba(0, 0, 0, 0.1), 0 8px 10px -6px rgba(0, 0, 0, 0.1); border: 1px solid #e2e8f0;">
    
    <!-- Header -->
    <div style="background: linear-gradient(135deg, #1e3a8a 0%, #2563eb 100%); padding: 28px 24px; text-align: center;">
      <h1 style="color: #ffffff; margin: 0; font-size: 22px; font-weight: 800; letter-spacing: 1px;">M.S. SERVICE CENTRE</h1>
      <p style="color: #bfdbfe; margin: 6px 0 0; font-size: 13px; font-weight: 500;">Home Appliances & Field Workforce Management</p>
    </div>

    <!-- Body -->
    <div style="padding: 32px 28px;">
      <h2 style="color: #0f172a; margin: 0 0 12px; font-size: 18px; font-weight: 700;">{purpose_title}</h2>
      <p style="color: #475569; font-size: 14px; line-height: 1.6; margin: 0 0 20px;">
        Hello <strong>{display_name}</strong>,<br>
        We received a request to verify your account using a one-time passcode. Enter this code on your screen to proceed:
      </p>

      <!-- OTP Card -->
      <div style="background-color: #eff6ff; border: 2px dashed #3b82f6; border-radius: 12px; padding: 20px; text-align: center; margin: 24px 0;">
        <span style="font-size: 34px; font-weight: 800; letter-spacing: 10px; color: #1e40af; font-family: monospace;">{otp_code}</span>
        <p style="color: #60a5fa; font-size: 11px; margin: 8px 0 0; font-weight: 600; text-transform: uppercase;">One-Time Verification Code</p>
      </div>

      <!-- Warning note -->
      <div style="background-color: #fffbeb; border-left: 4px solid #f59e0b; padding: 12px 14px; border-radius: 6px; margin-bottom: 24px;">
        <p style="color: #92400e; font-size: 12px; margin: 0; line-height: 1.5;">
          ⏱️ <strong>Valid for 10 minutes.</strong> Never share this code with anyone. M.S. Service staff will never ask for your OTP.
        </p>
      </div>

      <p style="color: #64748b; font-size: 13px; line-height: 1.5; margin: 0;">
        If you did not request this verification, your account is still secure — you can safely disregard this email.
      </p>
    </div>

    <!-- Footer -->
    <div style="background-color: #f8fafc; border-top: 1px solid #e2e8f0; padding: 20px 24px; text-align: center;">
      <p style="color: #94a3b8; font-size: 12px; margin: 0 0 6px;">
        M.S. Service Centre • Anna Nagar, Chennai - 600040
      </p>
      <p style="color: #94a3b8; font-size: 11px; margin: 0;">
        📞 9845012345 | ✉️ support@msservice.in
      </p>
    </div>

  </div>
</body>
</html>
"""

    # Send email via Django SMTP
    email_sent = False
    error_msg = ""
    try:
        msg = EmailMultiAlternatives(
            subject=subject,
            body=plain_message,
            from_email=from_email,
            to=[email_clean]
        )
        msg.attach_alternative(html_message, "text/html")
        msg.send(fail_silently=False)
        email_sent = True
        logger.info(f"[OTP Service] Successfully sent OTP to {email_clean}")
    except Exception as e:
        error_msg = str(e)
        logger.warning(f"[OTP Service] SMTP send notice for {email_clean}: {e}")

    if email_sent:
        return True, f"Verification OTP successfully sent to {email_clean}. Please check your email inbox.", otp_code
    else:
        return False, f"Could not send email to {email_clean}: {error_msg}. Please verify your network or email settings.", ""


def verify_email_otp(email: str, otp_code: str, purpose: str = 'PASSWORD_RESET', allow_already_verified: bool = False) -> tuple[bool, str]:
    """
    Verifies the OTP submitted by the user.
    Enforces expiry (10 min) and max attempt limits (5 attempts).
    If allow_already_verified is True, also accepts an OTP verified in the previous wizard step.
    """
    email_clean = (email or '').strip().lower()
    code_clean = (otp_code or '').strip()

    if not email_clean or not code_clean:
        return False, "Email and OTP code are required."

    q = EmailOTP.objects.filter(
        email=email_clean,
        purpose=purpose
    )
    if not allow_already_verified:
        q = q.filter(is_verified=False)

    otp_record = q.order_by('-created_at').first()

    if not otp_record:
        return False, "No active OTP request found for this email. Please request a new OTP."

    if timezone.now() > otp_record.expires_at:
        return False, "OTP has expired. Please request a new one."

    if otp_record.attempts >= 5:
        return False, "Too many failed attempts. This OTP has been invalidated. Please request a new one."

    if otp_record.otp_code.strip() != code_clean:
        otp_record.attempts += 1
        otp_record.save(update_fields=['attempts'])
        remaining = 5 - otp_record.attempts
        return False, f"Invalid OTP code. {remaining} attempt(s) remaining."

    # Mark as verified
    if not otp_record.is_verified:
        otp_record.is_verified = True
        otp_record.save(update_fields=['is_verified'])

    return True, "OTP verified successfully."

