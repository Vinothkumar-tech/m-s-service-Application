# pyrefly: ignore [missing-import]
from rest_framework.test import APITestCase
# pyrefly: ignore [missing-import]
from rest_framework import status
# pyrefly: ignore[missing-import, untyped-import]
from django.contrib.auth.hashers import make_password
from core.models import (
    Role, UserLogin, AdminBasicInfo, TechnicianBasicInfo,
    CustomerBasicInfo, ApplianceType, Brand, Appliance,
    ComplaintCategory, ComplaintStatus, Complaint, Invoice
)


class MSBackendApiTests(APITestCase):
    @classmethod
    def setUpTestData(cls):
        admin_role = Role.objects.create(role_name='Admin', description='System Admin')
        tech_role = Role.objects.create(role_name='Technician', description='Technician Role')

        admin_user = UserLogin.objects.create(
            username='admin01',
            password_hash=make_password('admin123'),
            role=admin_role,
            is_active=True
        )
        AdminBasicInfo.objects.create(
            user=admin_user,
            admin_name='M. S. Vijayaraghavan',
            email='admin@msservice.in',
            mobile_number='9845012345'
        )

        tech_user = UserLogin.objects.create(
            username='tech01',
            password_hash=make_password('password123'),
            role=tech_role,
            is_active=True
        )
        TechnicianBasicInfo.objects.create(
            technician_id=101,
            user=tech_user,
            technician_name='Suresh Kumar',
            email='suresh@msservice.in',
            mobile_number='9876543210'
        )
        cust_role = Role.objects.create(role_name='Customer', description='Customer Role')
        cust_user = UserLogin.objects.create(
            username='cust01',
            password_hash=make_password('password123'),
            role=cust_role,
            is_active=True
        )
        customer = CustomerBasicInfo.objects.create(
            user=cust_user,
            customer_name='Ramesh Sharma',
            email='ramesh@gmail.com',
            mobile_number='9840112233'
        )
        app_type = ApplianceType.objects.create(type_name='Washing Machine')
        brand = Brand.objects.create(brand_name='LG')
        appliance = Appliance.objects.create(customer=customer, appliance_type=app_type, brand=brand)
        category = ComplaintCategory.objects.create(category_name='Motor Issue')
        open_status = ComplaintStatus.objects.create(status_name='Open')
        ComplaintStatus.objects.create(status_name='Completed')
        ComplaintStatus.objects.create(status_name='Paid')

        cls.complaint = Complaint.objects.create(
            customer=customer,
            appliance=appliance,
            category=category,
            status=open_status,
            complaint_title='LG Washing Machine Motor Issue',
            complaint_description='Drum not rotating properly'
        )

    def test_health_check(self):
        res = self.client.get('/api/health/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data.get('status'), 'online')

    def test_admin_login(self):
        res = self.client.post('/api/auth/login/', {
            'mobileOrEmail': 'admin@msservice.in',
            'password': 'admin123'
        }, format='json')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertIn('token', res.data)

    def test_dashboard_stats(self):
        res = self.client.get('/api/dashboard/stats/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertIn('totalCustomers', res.data)

    def test_customers_endpoint(self):
        res = self.client.get('/api/customers/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)

    def test_technicians_endpoint(self):
        res = self.client.get('/api/technicians/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)

    def test_complaints_endpoint(self):
        res = self.client.get('/api/complaints/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)

    def test_services_endpoint(self):
        res = self.client.get('/api/services/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)

    def test_bills_endpoint(self):
        res = self.client.get('/api/bills/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)

    def test_salary_endpoint(self):
        res = self.client.get('/api/salary/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)

    def test_notifications_endpoint(self):
        res = self.client.get('/api/notifications/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)

    def test_attendance_summary(self):
        res = self.client.get('/api/attendance/summary/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)

    def test_technician_login(self):
        res = self.client.post('/api/technician/auth/login/', {
            'technicianIdOrPhone': 'TECH-101',
            'password': 'password123'
        }, format='json')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertIn('token', res.data)
        self.assertIn('technician', res.data)

    def test_technician_dashboard(self):
        res = self.client.get('/api/technician/dashboard/stats/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertIn('assignedCount', res.data)

    def test_technician_jobs(self):
        res = self.client.get('/api/technician/jobs/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)

    def test_technician_spareparts(self):
        res = self.client.get('/api/technician/spareparts/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)

    def test_technician_attendance(self):
        res = self.client.get('/api/technician/attendance/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)

    def test_technician_salary(self):
        res = self.client.get('/api/technician/salary/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)

    def test_customer_services(self):
        res = self.client.get('/api/customer/services/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertGreaterEqual(len(res.data), 1)

    def test_customer_bills(self):
        res = self.client.get('/api/customer/bills/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)

    def test_customer_resend_otp(self):
        service_id = f"MS-{1000 + self.complaint.complaint_id}"
        res = self.client.post(f'/api/customer/orders/{service_id}/resend-otp/')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertIn('serviceOtp', res.data)

    def test_customer_record_payment(self):
        service_id = f"MS-{1000 + self.complaint.complaint_id}"
        res = self.client.post(f'/api/customer/orders/{service_id}/pay/', {
            'paymentMethod': 'UPI',
            'amount': 499.0
        }, format='json')
        self.assertEqual(res.status_code, status.HTTP_200_OK)
        self.assertEqual(res.data.get('paymentStatus'), 'Paid')

