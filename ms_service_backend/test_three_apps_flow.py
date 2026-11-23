import os
import time
# pyrefly: ignore[missing-import]
import django

os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'ms_service_backend.settings')
django.setup()

# pyrefly: ignore[missing-import]
from rest_framework.test import APIRequestFactory
from core.views import (
    customer_login,
    customer_services,
    customer_bills,
    download_invoice_pdf,
    FlutterAdminCustomerViewSet,
    FlutterAdminComplaintViewSet,
    FlutterAdminBillViewSet,
)
from core.technician_views import (
    TechnicianJobViewSet,
    generate_or_edit_technician_bill,
    share_technician_bill,
)
from core.models import CustomerBasicInfo, Complaint, ComplaintAssignment, TechnicianVisit, Invoice, TechnicianBasicInfo

def test_full_three_apps_flow():
    factory = APIRequestFactory()

    print("=================================================================")
    print("STEP 1: CUSTOMER LOGIN -> ADMIN RECEIVES NAME, MOBILE, ADDRESS")
    print("=================================================================")

    # Customer logs in / signs up from ms_service_customer
    test_mobile = f"9840{int(time.time()) % 1000000:06d}"
    test_name = "Vijay Anand"
    test_address = "No. 24, Gandhi Road, T. Nagar, Chennai - 600017"

    login_req = factory.post('/api/customer/login/', {
        'mobile': test_mobile,
        'password': 'password123',
        'name': test_name,
        'address': test_address,
    }, format='json')

    login_res = customer_login(login_req)
    assert login_res.status_code == 200, f"Customer login failed: {login_res.data}"
    cust_data = login_res.data['customer']
    print(f"✓ Customer logged in: ID={cust_data['id']}, Name={cust_data['name']}, Mobile={cust_data['mobile']}")
    print(f"  Address={cust_data['address']}")

    def get_list(res_data):
        if isinstance(res_data, dict) and 'results' in res_data:
            return res_data['results']
        return res_data

    # Verify Admin Customer Directory immediately has this customer in DB
    admin_cust_view = FlutterAdminCustomerViewSet.as_view({'get': 'list'})
    admin_list_req = factory.get('/api/customers/')
    admin_list_res = admin_cust_view(admin_list_req)
    assert admin_list_res.status_code == 200

    admin_customers = get_list(admin_list_res.data)
    matching_cust = next((c for c in admin_customers if c.get('mobile') == test_mobile), None)
    assert matching_cust is not None, f"Admin customer list did not contain customer with mobile {test_mobile}: {admin_customers}"
    assert matching_cust['name'] == test_name
    assert "Gandhi Road" in matching_cust['address']
    print(f"✓ Admin verified customer in directory: Name={matching_cust['name']}, Mobile={matching_cust['mobile']}, Address={matching_cust['address']}")

    print("\n=================================================================")
    print("STEP 2: CUSTOMER COMPLAINT BOOKING -> NO BILL GENERATED AT THIS STAGE")
    print("=================================================================")

    # Customer submits a service complaint from ms_service_customer
    complaint_req = factory.post('/api/customer/services/', {
        'customerId': cust_data['id'],
        'customerName': test_name,
        'customerMobile': test_mobile,
        'customerAddress': test_address,
        'serviceType': 'Air Conditioner',
        'title': 'AC Not Cooling and Water Leakage',
        'description': 'Water leaking from indoor unit and weak airflow',
        'scheduledDate': '2026-10-27T10:00:00Z',
        'scheduledTime': '10:00 AM - 01:00 PM',
        'serviceCharge': 499.0,
    }, format='json')

    complaint_res = customer_services(complaint_req)
    assert complaint_res.status_code == 201, f"Complaint creation failed: {complaint_res.data}"
    created_order = complaint_res.data
    complaint_id_raw = created_order['id']
    raw_num = int(''.join(c for c in complaint_id_raw if c.isdigit()))
    real_cmp_id = raw_num - 1000 if raw_num > 1000 else raw_num
    clean_cmp_id = str(real_cmp_id)
    print(f"✓ Customer raised complaint: Order={complaint_id_raw} (DB Complaint #{real_cmp_id}), Status={created_order['status']}")

    # REQUIREMENT ASSERTION: When complaint is submitted, bill should NOT be generated!
    assert created_order.get('billId') is None, f"Bill was prematurely generated in order response! billId={created_order.get('billId')}"
    cust_bills_before_req = factory.get(f'/api/customer/bills/?mobile={test_mobile}')
    cust_bills_before_res = customer_bills(cust_bills_before_req)
    assert cust_bills_before_res.status_code == 200
    bills_before = get_list(cust_bills_before_res.data)
    assert len(bills_before) == 0, f"Customer should have 0 bills upon complaint creation! Got {len(bills_before)} bills: {bills_before}"
    print("✓ VERIFIED: No bill generated upon complaint booking! Customer bill count is 0.")

    # Admin checks open complaints
    admin_cmp_view = FlutterAdminComplaintViewSet.as_view({'get': 'list'})
    admin_cmp_req = factory.get('/api/complaints/')
    admin_cmp_res = admin_cmp_view(admin_cmp_req)
    assert admin_cmp_res.status_code == 200
    admin_complaints = get_list(admin_cmp_res.data)
    matching_cmp = next((c for c in admin_complaints if c['id'] in [f"CMP-{real_cmp_id}", f"MS-{raw_num}", str(real_cmp_id)]), None)
    assert matching_cmp is not None, f"Admin did not receive complaint {complaint_id_raw}: {admin_complaints}"
    print(f"✓ Admin received complaint: ID={matching_cmp['id']}, Customer={matching_cmp['customerName']}, Status={matching_cmp['status']}")

    print("\n=================================================================")
    print("STEP 3: ADMIN ASSIGNS TECHNICIAN -> STORED IN DATABASE")
    print("=================================================================")

    tech = TechnicianBasicInfo.objects.first()
    assert tech is not None
    assign_view = FlutterAdminComplaintViewSet.as_view({'post': 'assign_technician'})
    assign_req = factory.post(f'/api/complaints/{clean_cmp_id}/assign/', {
        'technicianId': f"TECH-{tech.technician_id}",
        'technicianName': tech.technician_name,
        'remarks': 'Assigned to senior HVAC specialist',
    }, format='json')
    assign_res = assign_view(assign_req, pk=clean_cmp_id)
    assert assign_res.status_code == 200
    print(f"✓ Admin assigned technician: Tech={assign_res.data['technicianName']} (TECH-{tech.technician_id}), Status={assign_res.data['status']}")

    # Verify DB state
    db_cmp = Complaint.objects.get(complaint_id=real_cmp_id)
    assert db_cmp.status.status_name == 'Assigned'
    db_assign = ComplaintAssignment.objects.filter(complaint=db_cmp).last()
    assert db_assign is not None and db_assign.technician == tech
    print("✓ DB VERIFIED: Complaint.status='Assigned' and ComplaintAssignment recorded.")

    # Technician views job list in ms_service_technician
    tech_job_view = TechnicianJobViewSet.as_view({'get': 'list'})
    tech_list_req = factory.get('/api/technician/jobs/')
    tech_list_res = tech_job_view(tech_list_req)
    assert tech_list_res.status_code == 200
    tech_jobs = get_list(tech_list_res.data)
    tech_job = next((j for j in tech_jobs if str(real_cmp_id) in j['id'] or str(raw_num) in j.get('serviceId', '')), None)
    assert tech_job is not None, f"Technician did not receive assigned job {clean_cmp_id}: {tech_jobs}"
    print(f"✓ Technician received job: ID={tech_job['id']}, Customer={tech_job['customerName']}, Status={tech_job['status']}")

    print("\n=================================================================")
    print("STEP 4: LIVE TRACKING UPDATES ACROSS 3 APPS & STORED IN DATABASE")
    print("=================================================================")

    # 4a. Technician starts travel ("On The Way")
    tech_travel_view = TechnicianJobViewSet.as_view({'post': 'travel'})
    travel_req = factory.post(f'/api/technician/jobs/{clean_cmp_id}/travel/', format='json')
    travel_res = tech_travel_view(travel_req, pk=clean_cmp_id)
    assert travel_res.status_code == 200
    print(f"✓ Technician dispatched: Status={travel_res.data['status']}")

    # Verify in DB
    db_cmp.refresh_from_db()
    assert db_cmp.status.status_name == 'On The Way', f"DB status was {db_cmp.status.status_name}"
    db_assign.refresh_from_db()
    assert db_assign.assignment_status == 'On The Way'
    print("✓ DB VERIFIED: Complaint status is 'On The Way' and assignment is 'On The Way'.")

    # Customer checks live status
    cust_poll_req = factory.get(f'/api/customer/services/?mobile={test_mobile}')
    cust_poll_res = customer_services(cust_poll_req)
    assert cust_poll_res.status_code == 200
    current_order = next((o for o in get_list(cust_poll_res.data) if str(raw_num) in o['id'] or str(clean_cmp_id) in o['id']), None)
    assert current_order is not None
    assert current_order['status'] == 'On The Way'
    assert current_order.get('billId') is None
    print(f"✓ Customer app live tracking reflects: Status='{current_order['status']}', billId=None")

    # 4b. Technician arrives and starts work ("In Progress")
    tech_start_view = TechnicianJobViewSet.as_view({'post': 'start_work'})
    start_req = factory.post(f'/api/technician/jobs/{clean_cmp_id}/start-work/', format='json')
    start_res = tech_start_view(start_req, pk=clean_cmp_id)
    assert start_res.status_code == 200
    print(f"✓ Technician on site: Status={start_res.data['status']}")

    # Verify in DB
    db_cmp.refresh_from_db()
    assert db_cmp.status.status_name == 'In Progress'
    db_visit = TechnicianVisit.objects.filter(complaint=db_cmp).last()
    assert db_visit is not None and db_visit.visit_status == 'In Progress'
    print("✓ DB VERIFIED: Complaint status is 'In Progress' and visit is 'In Progress'.")

    # Customer checks live status again
    cust_poll_res = customer_services(cust_poll_req)
    current_order = next((o for o in get_list(cust_poll_res.data) if str(raw_num) in o['id'] or str(clean_cmp_id) in o['id']), None)
    assert current_order is not None
    assert current_order['status'] == 'In Progress'
    assert current_order.get('billId') is None
    print(f"✓ Customer app live tracking reflects: Status='{current_order['status']}', billId=None")

    print("\n=================================================================")
    print("STEP 5: TECHNICIAN APP SHARING TEST (NO CRASH, VALID SHARE DATA)")
    print("=================================================================")

    # Test technician share endpoint (before completion / draft preview)
    share_preview_req = factory.get(f'/api/technician/jobs/{clean_cmp_id}/share-bill/')
    share_preview_res = share_technician_bill(share_preview_req, clean_cmp_id)
    assert share_preview_res.status_code == 200, f"Share bill preview returned {share_preview_res.status_code}"
    preview_data = share_preview_res.data
    assert 'whatsappUrl' in preview_data and preview_data['whatsappUrl'].startswith('https://wa.me/')
    assert 'customerEmailUrl' in preview_data and preview_data['customerEmailUrl'].startswith('mailto:')
    assert 'shareText' in preview_data and len(preview_data['shareText']) > 20
    print("✓ VERIFIED: Technician share preview works seamlessly without crash or 404!")
    print(f"  WhatsApp URL: {preview_data['whatsappUrl'][:60]}...")
    print(f"  Share text lines: {len(preview_data['shareText'].splitlines())}")

    print("\n=================================================================")
    print("STEP 6: SERVICE COMPLETED -> BILL GENERATED & SAVED IN DB")
    print("=================================================================")

    # Technician completes service and saves bill with spare parts
    bill_payload = {
        'serviceType': 'Air Conditioner Service & Repair',
        'serviceCharge': 599.0,
        'spareParts': [
            {'name': 'Drain Pipe 2 Meter', 'quantity': 1, 'unitPrice': 250.0},
            {'name': 'Copper Pipe Flare Nut', 'quantity': 2, 'unitPrice': 120.0},
        ],
        'discount': 50.0,
        'taxPercentage': 18.0,
        'paymentStatus': 'Paid',
        'paymentMethod': 'UPI / QR Code',
    }

    gen_bill_req = factory.post(f'/api/technician/jobs/{clean_cmp_id}/generate-bill/', bill_payload, format='json')
    gen_bill_res = generate_or_edit_technician_bill(gen_bill_req, clean_cmp_id)
    assert gen_bill_res.status_code in [200, 201], f"Bill generation failed: {gen_bill_res.data}"
    generated_inv = gen_bill_res.data
    inv_number = generated_inv['id']
    print(f"✓ Technician completed job and generated official bill #{inv_number}:")
    print(f"  Subtotal: Rs.{generated_inv['subtotal']}, Tax: Rs.{generated_inv['taxAmount']}, Grand Total: Rs.{generated_inv['grandTotal']}")
    print(f"  Payment Status: {generated_inv['paymentStatus']}")

    # Verify Complaint in DB is now Completed
    db_cmp.refresh_from_db()
    assert db_cmp.status.status_name == 'Completed', f"Expected status 'Completed', got {db_cmp.status.status_name}"
    print("✓ DB VERIFIED: Complaint status is updated to 'Completed' in database!")

    # Verify Invoice is stored in DB
    db_inv = Invoice.objects.filter(invoice_number=inv_number).first()
    assert db_inv is not None, f"Invoice {inv_number} not found in database!"
    assert float(db_inv.grand_total) > 0
    print(f"✓ DB VERIFIED: Invoice #{db_inv.invoice_number} saved with grand_total=Rs.{db_inv.grand_total}")

    # NOW customer checks Bills tab in ms_service_customer
    cust_bills_req = factory.get(f'/api/customer/bills/?mobile={test_mobile}')
    cust_bills_res = customer_bills(cust_bills_req)
    assert cust_bills_res.status_code == 200
    customer_bills_list = get_list(cust_bills_res.data)
    assert len(customer_bills_list) > 0, "Bill should now be visible to customer!"
    matching_bill = next((b for b in customer_bills_list if b['id'] == inv_number), customer_bills_list[0])
    print(f"✓ VERIFIED: Bill now available in Customer App on completion! ID={matching_bill['id']}, Amount=Rs.{matching_bill['grandTotal']}")

    # Customer service tracking now exposes the billId!
    cust_poll_res = customer_services(cust_poll_req)
    current_order = next((o for o in get_list(cust_poll_res.data) if str(raw_num) in o['id'] or str(clean_cmp_id) in o['id']), None)
    assert current_order['billId'] == inv_number, f"Expected billId {inv_number}, got {current_order.get('billId')}"
    print(f"✓ Customer order tracking links directly to generated bill: billId='{current_order['billId']}'")

    print("\n=================================================================")
    print("STEP 7: CUSTOMER DOWNLOADS OFFICIAL TAX INVOICE PDF")
    print("=================================================================")

    pdf_req = factory.get(f'/api/bills/{inv_number}/pdf/')
    pdf_res = download_invoice_pdf(pdf_req, inv_number)
    assert pdf_res.status_code == 200, f"PDF generation failed: {pdf_res.status_code}"
    assert pdf_res['Content-Type'] == 'application/pdf', f"Expected application/pdf, got {pdf_res['Content-Type']}"
    pdf_content = pdf_res.content
    assert pdf_content.startswith(b'%PDF'), "PDF content did not start with %PDF header!"
    print(f"✓ Customer downloaded official PDF Tax Invoice: size={len(pdf_content)} bytes, header={pdf_content[:8].decode('latin-1')}")

    # Test final share with official invoice
    share_final_req = factory.get(f'/api/technician/jobs/{clean_cmp_id}/share-bill/')
    share_final_res = share_technician_bill(share_final_req, clean_cmp_id)
    assert share_final_res.status_code == 200
    assert share_final_res.data['invoiceId'] == inv_number
    assert inv_number in share_final_res.data['pdfUrl']
    print(f"✓ Technician official bill sharing verified: PDF={share_final_res.data['pdfUrl']}")

    print("\n=================================================================")
    print("ALL THREE REQUIREMENTS FULLY VERIFIED & WORKING:")
    print("  1. ms_service_technician sharing crash fixed & verified safe.")
    print("  2. Tracking synced live across all 3 applications and stored in DB.")
    print("  3. Bill is NOT generated when complaint is submitted; ONLY generated upon completion.")
    print("=================================================================")

if __name__ == '__main__':
    test_full_three_apps_flow()
