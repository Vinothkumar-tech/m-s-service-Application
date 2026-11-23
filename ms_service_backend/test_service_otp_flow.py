import os
import sys
# pyrefly: ignore [missing-import]
import django
from datetime import timedelta

# Setup Django environment
sys.path.insert(0, os.path.abspath('.'))
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'ms_service_backend.settings')
django.setup()

# pyrefly: ignore [missing-import]
from django.utils import timezone
# pyrefly: ignore [missing-import]
from rest_framework.test import APIRequestFactory
from core.models import (
    Complaint, ComplaintStatus, CustomerBasicInfo, TechnicianBasicInfo,
    ComplaintAssignment, TechnicianVisit, Notification, ServiceOTP,
    Appliance, ComplaintCategory, Invoice
)
from core.serializers import FlutterAdminServiceSerializer
from core.technician_serializers import TechnicianJobSerializer
from core.notifications import (
    notify_admin_on_service_request,
    notify_parties_on_assignment,
)
from core.technician_views import TechnicianJobViewSet, share_technician_bill
from core.views import customer_resend_service_otp, download_invoice_pdf

def run_tests():
    print("=" * 65)
    print("FULL END-TO-END WORKFLOW TEST (BOOK -> ASSIGN -> ACCEPT ->")
    print("REACHED PLACE [10-MIN OTP & RESEND] -> VERIFY + TIMER ->")
    print("COMPLETE + AUTO BILL + PDF + GMAIL/WHATSAPP + ADMIN SYNC)")
    print("=" * 65)

    customer = CustomerBasicInfo.objects.first()
    technician = TechnicianBasicInfo.objects.first()
    appliance = Appliance.objects.first()
    category = ComplaintCategory.objects.first()
    open_status, _ = ComplaintStatus.objects.get_or_create(status_name='Open')

    assert customer is not None, "Customer required"
    assert technician is not None, "Technician required"

    # STEP 1: Customer books complaint -> Admin gets notification
    complaint = Complaint.objects.create(
        customer=customer,
        appliance=appliance,
        category=category,
        status=open_status,
        complaint_title="Split AC Not Cooling",
        complaint_description="AC blowing warm air, needs doorstep inspection."
    )
    notify_admin_on_service_request(
        complaint, "AC Repair", customer, "Anna Nagar, Chennai", complaint.complaint_description
    )
    assert Notification.objects.filter(title__icontains=f"#{complaint.complaint_id}").exists()
    print(f"[STEP 1 OK] Complaint #{complaint.complaint_id} created -> Admin notified!")

    # STEP 2: Admin clicks notification & assigns FREE technician -> Tech notified (NO OTP yet!)
    ComplaintAssignment.objects.create(
        complaint=complaint, technician=technician, assignment_status='Assigned'
    )
    notify_parties_on_assignment(complaint, technician, remarks="Assigned to free technician")
    assert not ServiceOTP.objects.filter(complaint=complaint).exists(), "OTP must NOT be generated before technician reaches customer place!"
    print(f"[STEP 2 OK] Admin assigned {technician.technician_name} -> Tech notified (OTP pending doorstep arrival)!")

    # STEP 3: Technician clicks notification & clicks OK (Accept & Start Travel) -> Customer & Admin notified
    factory = APIRequestFactory()
    travel_view = TechnicianJobViewSet.as_view({'post': 'travel'})
    t_req = factory.post(f'/api/technician/jobs/{complaint.complaint_id}/travel/', {})
    t_req.user = technician.user
    t_resp = travel_view(t_req, pk=complaint.complaint_id)
    assert t_resp.status_code == 200
    assert t_resp.data['status'] == 'On The Way'
    print("[STEP 3 OK] Technician clicked OK (Accept) -> Status 'On The Way', Customer & Admin notified!")

    # STEP 4: Technician clicks 'Reached Customer Place' -> 10-Min OTP generated in Customer App!
    arr_view = TechnicianJobViewSet.as_view({'post': 'request_arrival_otp'})
    a_req = factory.post(f'/api/technician/jobs/{complaint.complaint_id}/request-arrival-otp/', {})
    a_req.user = technician.user
    a_resp = arr_view(a_req, pk=complaint.complaint_id)
    assert a_resp.status_code == 200, f"Arrival failed: {a_resp.data}"

    otp_rec = ServiceOTP.objects.filter(complaint=complaint, is_verified=False).first()
    assert otp_rec is not None, "10-min Service OTP must be generated when technician reaches customer place!"
    validity_secs = (otp_rec.expires_at - otp_rec.created_at).total_seconds()
    assert 590 <= validity_secs <= 610, f"Expected 10-minute (600s) validity, got {validity_secs}s"
    print(f"[STEP 4 OK] Technician clicked 'Reached Customer Place' -> OTP={otp_rec.otp_code}, Validity={int(validity_secs)}s (10 min)!")

    # Verify Customer App serializer exposes OTP & expiry
    cust_data = FlutterAdminServiceSerializer(complaint).data
    assert cust_data['serviceOtp'] == otp_rec.otp_code
    assert cust_data['serviceOtpExpiresAt'] is not None
    print(f"[STEP 4B OK] Customer App sees OTP={cust_data['serviceOtp']} with 10-min expiry timer!")

    # STEP 5: Simulate 10 minutes expired -> Reject expired OTP -> Click Resend OTP -> Fresh 10-min OTP!
    otp_rec.expires_at = timezone.now() - timedelta(seconds=5)
    otp_rec.save(update_fields=['expires_at'])

    verify_view = TechnicianJobViewSet.as_view({'post': 'verify_service_otp'})
    exp_req = factory.post(f'/api/technician/jobs/{complaint.complaint_id}/verify-service-otp/', {'otp': otp_rec.otp_code})
    exp_req.user = technician.user
    exp_resp = verify_view(exp_req, pk=complaint.complaint_id)
    assert exp_resp.status_code == 400, "Expired 10-min OTP must be rejected!"
    assert "10-minute" in exp_resp.data['error']
    print(f"[STEP 5A OK] Expired 10-min OTP rejected cleanly: {exp_resp.data['error']}")

    # Resend OTP via Customer endpoint
    rs_req = factory.post(f'/api/customer/services/MS-{1000 + complaint.complaint_id}/resend-otp/', {})
    rs_resp = customer_resend_service_otp(rs_req, service_id=f"MS-{1000 + complaint.complaint_id}")
    assert rs_resp.status_code == 200
    new_otp = rs_resp.data['serviceOtp']
    assert new_otp and len(new_otp) == 4
    print(f"[STEP 5B OK] Resend OTP generated fresh 10-min OTP={new_otp}!")

    # STEP 6: Customer tells OTP -> Technician enters OTP -> Mutual Correct Tech/Cust Notifications + Live Work Timer Starts!
    ok_req = factory.post(f'/api/technician/jobs/{complaint.complaint_id}/verify-service-otp/', {'otp': new_otp})
    ok_req.user = technician.user
    ok_resp = verify_view(ok_req, pk=complaint.complaint_id)
    assert ok_resp.status_code == 200, f"Valid OTP verify failed: {ok_resp.data}"
    assert ok_resp.data.get('workStartedAt') is not None, "Live work timer (workStartedAt) must start!"

    complaint.refresh_from_db()
    assert complaint.status.status_name == 'In Progress'
    if customer.user:
        c_ver = Notification.objects.filter(user=customer.user, title__icontains="Correct Technician Verified").latest('created_at')
        print(f"[STEP 6A OK] Customer Notif: '{c_ver.title}'")
    if technician.user:
        t_ver = Notification.objects.filter(user=technician.user, title__icontains="Correct Customer Verified").latest('created_at')
        print(f"[STEP 6B OK] Technician Notif: '{t_ver.title}'")
    print(f"[STEP 6C OK] Work Timer started at: {ok_resp.data['workStartedAt']} (Status: In Progress)")

    # STEP 7: Technician Completes Work -> Stops Timer -> Auto Bill Generated in Customer App + PDF + WhatsApp/Gmail + Admin Auto-Update!
    comp_view = TechnicianJobViewSet.as_view({'post': 'complete'})
    c_req = factory.post(f'/api/technician/jobs/{complaint.complaint_id}/complete/', {
        'paymentMode': 'UPI / QR',
        'isPaid': True,
        'finalNotes': 'Gas topped up and filter cleaned.'
    }, format='json')
    c_req.user = technician.user
    c_resp = comp_view(c_req, pk=complaint.complaint_id)
    assert c_resp.status_code == 200, f"Complete failed: {c_resp.data}"

    complaint.refresh_from_db()
    assert complaint.status.status_name == 'Completed'
    visit = complaint.visits.last()
    assert visit.work_started_at is not None and visit.work_completed_at is not None
    assert hasattr(complaint, 'invoice') and complaint.invoice is not None
    inv = complaint.invoice
    assert inv.items.exists(), "Invoice must have itemized InvoiceDetails!"
    print(f"[STEP 7A OK] Work Completed -> Auto Bill #{inv.invoice_number} (Rs.{inv.grand_total}) created for Customer App!")

    # Verify PDF Tax Invoice conversion
    pdf_req = factory.get(f'/api/bills/{inv.invoice_number}/pdf/')
    pdf_resp = download_invoice_pdf(pdf_req, pk=inv.invoice_number)
    assert pdf_resp.status_code == 200
    assert pdf_resp.content.startswith(b'%PDF-')
    print(f"[STEP 7B OK] Official PDF Invoice generated ({len(pdf_resp.content)} bytes, valid %PDF header)!")

    # Verify WhatsApp & Gmail share URLs + Admin Auto-Update notification
    sh_req = factory.get(f'/api/technician/jobs/JOB-{2000 + complaint.complaint_id}/share-bill/')
    sh_resp = share_technician_bill(sh_req, job_id=f"JOB-{2000 + complaint.complaint_id}")
    assert sh_resp.status_code == 200
    assert 'wa.me' in sh_resp.data['whatsappUrl']
    assert 'mailto:' in sh_resp.data['customerEmailUrl']
    assert Notification.objects.filter(title__icontains=f"Bill Auto-Generated: #{inv.invoice_number}").exists()
    print(f"[STEP 7C OK] WhatsApp & Gmail Share Ready + Admin Auto-Update Notification confirmed!")

    print("=" * 65)
    print("ALL 7 END-TO-END LIFECYCLE STEPS PASSED 100%!")
    print("=" * 65)

if __name__ == '__main__':
    run_tests()
