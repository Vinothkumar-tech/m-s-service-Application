import os
# pyrefly: ignore [missing-import]
import django
os.environ.setdefault('DJANGO_SETTINGS_MODULE', 'ms_service_backend.settings')
django.setup()

from core.models import Complaint, TechnicianBasicInfo, CustomerBasicInfo, Notification, Invoice
from core.notifications import (
    notify_parties_on_assignment,
    notify_customer_on_technician_accept,
    notify_parties_on_job_completed,
    notify_customer_and_send_invoice,
    notify_parties_on_complaint_closed,
)

print("--- Starting Notification & Lifecycle Test ---")
complaint = Complaint.objects.first()
tech = TechnicianBasicInfo.objects.filter(mobile_number='9789290690').first() or TechnicianBasicInfo.objects.first()

initial_count = Notification.objects.count()

# Step 1: Assignment
notify_parties_on_assignment(complaint, tech, remarks='Test Assignment')
print("[Step 1] Assignment notification triggered")

# Step 2: Tech travel / accept
notify_customer_on_technician_accept(complaint, tech, action_type='On The Way')
print("[Step 2] Technician On The Way notification triggered")

# Step 3: Tech completes
notify_parties_on_job_completed(complaint, tech)
print("[Step 3] Job Completed notification triggered")

# Step 4: Invoice shared
invoice = Invoice.objects.filter(complaint=complaint).first() or Invoice.objects.first()
if invoice:
    res = notify_customer_and_send_invoice(invoice)
    print(f"[Step 4] Invoice Customer notification & email triggered. WhatsApp link generated: {bool(res.get('whatsapp_url'))}")

# Step 5: Complaint closed
notify_parties_on_complaint_closed(complaint)
print("[Step 5] Complaint Closed notification triggered")

final_count = Notification.objects.count()
print(f"\nSUCCESS! Total new Notifications created in DB: {final_count - initial_count}")
recent = Notification.objects.order_by('-created_at')[:7]
for n in recent:
    print(f"  - [User: {n.user.username}] {n.title}: {n.message[:70]}...")

