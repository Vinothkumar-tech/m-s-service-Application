import os
# pyrefly: ignore[missing-import]
import django

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'ms_service_backend.settings')
django.setup()

# pyrefly: ignore[missing-import]
from rest_framework.test import APIRequestFactory
from core.views import admin_login, FlutterAdminBillViewSet, FlutterAdminServiceViewSet
from core.technician_views import (
    technician_login,
    get_technician_job_bill,
    generate_or_edit_technician_bill,
    share_technician_bill,
)
from core.models import Complaint, TechnicianBasicInfo

def run_tests():
    factory = APIRequestFactory()

    print("--- 1. Testing Admin Strict Login ---")
    # 1. Wrong admin password -> 401
    req = factory.post('/api/auth/login/', {'username': 'admin@msservice.in', 'password': 'wrongpassword'}, format='json')
    res = admin_login(req)
    assert res.status_code == 401, f'Expected 401 on wrong admin password, got {res.status_code}'
    print("✓ Admin wrong password correctly rejected with 401")

    # 2. Correct admin password -> 200
    req = factory.post('/api/auth/login/', {'username': 'admin@msservice.in', 'password': 'admin123'}, format='json')
    res = admin_login(req)
    assert res.status_code == 200, f'Expected 200 on correct admin password, got {res.status_code}'
    print(f"✓ Admin correct password authenticated successfully (200), user: {res.data['user']['name']}")

    print("\n--- 2. Testing Technician Strict Login ---")
    # 3. Wrong technician password -> 401
    req = factory.post('/api/technician/auth/login/', {'technicianIdOrPhone': '9845012399', 'password': 'wrongpassword'}, format='json')
    res = technician_login(req)
    assert res.status_code == 401, f'Expected 401 on wrong technician password, got {res.status_code}'
    print("✓ Technician wrong password correctly rejected with 401")

    # 4. Correct technician password -> 200
    req = factory.post('/api/technician/auth/login/', {'technicianIdOrPhone': '9845012399', 'password': 'password123'}, format='json')
    res = technician_login(req)
    assert res.status_code == 200, f'Expected 200 on correct technician password, got {res.status_code}'
    print(f"✓ Technician correct password authenticated successfully (200), name: {res.data['user']['name']}, id: {res.data['user']['id']}")

    print("\n--- 3. Testing Technician Bill Generation ---")
    complaint = Complaint.objects.first()
    bill_payload = {
        'serviceCharge': 650.0,
        'spareParts': [{'name': 'Compressor Capacitor 45uF', 'quantity': 1, 'unitPrice': 450.0}],
        'discount': 50.0,
        'taxPercentage': 18.0,
        'paymentStatus': 'Paid',
        'paymentMethod': 'UPI / QR Code'
    }
    bill_req = factory.post(f'/api/technician/jobs/{complaint.complaint_id}/generate-bill/', bill_payload, format='json')
    bill_res = generate_or_edit_technician_bill(bill_req, complaint.complaint_id)
    assert bill_res.status_code in [200, 201], f"Bill generation failed: {bill_res.status_code} {bill_res.data}"
    inv_no = bill_res.data['id']
    print(f"✓ Technician successfully generated bill #{inv_no}: Grand Total = Rs.{bill_res.data['grandTotal']}")
    print(f"  Customer ID: {bill_res.data['customerId']}, Tech ID: {bill_res.data['technicianId']}")

    print("\n--- 4. Testing Admin Visibility & Editing of the Generated Bill ---")
    admin_bill_view = FlutterAdminBillViewSet.as_view({'get': 'retrieve', 'patch': 'partial_update'})
    # Admin gets the bill
    adm_get_req = factory.get(f'/api/bills/{inv_no}/')
    adm_get_res = admin_bill_view(adm_get_req, pk=inv_no)
    assert adm_get_res.status_code == 200, f"Admin retrieve bill failed: {adm_get_res.status_code}"
    print(f"✓ Admin retrieved the technician-generated bill #{inv_no} from MySQL")

    # Admin edits the bill (adjusting service charge & discount)
    adm_edit_req = factory.patch(f'/api/bills/{inv_no}/', {'discount': 100.0, 'serviceCharge': 700.0}, format='json')
    adm_edit_res = admin_bill_view(adm_edit_req, pk=inv_no)
    assert adm_edit_res.status_code == 200, f"Admin edit bill failed: {adm_edit_res.status_code}"
    print(f"✓ Admin successfully edited bill #{inv_no}: New Discount = Rs.{adm_edit_res.data['discount']}, Total = Rs.{adm_edit_res.data['totalAmount']}")

    print("\n--- 5. Testing Technician Bill Sharing (WhatsApp & SMS) ---")
    share_req = factory.get(f'/api/technician/jobs/{complaint.complaint_id}/share-bill/')
    share_res = share_technician_bill(share_req, complaint.complaint_id)
    assert share_res.status_code == 200, f"Share bill failed: {share_res.status_code}"
    assert 'wa.me' in share_res.data['whatsappUrl']
    print(f"✓ WhatsApp Click-to-chat URL: {share_res.data['whatsappUrl'][:60]}...")
    print(f"✓ SMS text: {share_res.data['smsText']}")

    print("\n--- 6. Testing Admin Technician Reassignment ---")
    admin_service_view = FlutterAdminServiceViewSet.as_view({'post': 'assign_technician', 'patch': 'partial_update'})
    techs = list(TechnicianBasicInfo.objects.all())
    if len(techs) >= 2:
        target_tech = techs[1]
        reassign_req = factory.post(f'/api/services/{complaint.complaint_id}/assign/', {'technicianId': f"TECH-{target_tech.technician_id}"}, format='json')
        reassign_res = admin_service_view(reassign_req, pk=complaint.complaint_id)
        assert reassign_res.status_code == 200, f"Reassignment failed: {reassign_res.status_code}"
        print(f"✓ Admin reallocated service #{complaint.complaint_id} to {reassign_res.data['technicianName']} ({reassign_res.data['technicianId']})")

    print("\n=======================================================")
    print("ALL BACKEND INTEGRATION & VALIDATION CHECKS PASSED 100%!")
    print("=======================================================")

if __name__ == '__main__':
    run_tests()
