# pyrefly: ignore [missing-import]
from rest_framework import serializers
from decimal import Decimal
# pyrefly: ignore[missing-import, untyped-import]
from django.utils import timezone
# pyrefly: ignore [missing-import]
from .models import (
    Role, UserLogin, AdminBasicInfo,
    CustomerBasicInfo, CustomerProfile, CustomerAddress,
    TechnicianBasicInfo, TechnicianAttendance, TechnicianSalary, TechnicianSkills, TechnicianLeave, TechnicianIncentive,
    ApplianceType, Brand, Model, Appliance,
    ComplaintCategory, ComplaintStatus, Complaint, ComplaintAssignment, TechnicianVisit,
    ServiceMaster, ServicePerformed, ServiceHistory,
    SparepartCategory, Spareparts, SparepartUsage, Stocks, StockTransaction, TechnicianStock,
    Supplier, Purchase, PurchaseDetails,
    Invoice, InvoiceDetails, Payment,
    CustomerFeedback, Warranty, WarrantyClaim, AMC, AMCService,
    Notification, NotificationLog, AuditLog, ServiceOTP
)


# ==============================================================================
# AUTH & ROLES SERIALIZERS
# ==============================================================================

class RoleSerializer(serializers.ModelSerializer):
    class Meta:
        model = Role
        fields = '__all__'


class UserLoginSerializer(serializers.ModelSerializer):
    role_name = serializers.CharField(source='role.role_name', read_only=True)

    class Meta:
        model = UserLogin
        fields = ['user_id', 'username', 'role', 'role_name', 'is_active', 'created_at']
        extra_kwargs = {'password_hash': {'write_only': True}}


class AdminBasicInfoSerializer(serializers.ModelSerializer):
    username = serializers.CharField(source='user.username', read_only=True)

    class Meta:
        model = AdminBasicInfo
        fields = '__all__'


# ==============================================================================
# CUSTOMER SERIALIZERS
# ==============================================================================

class CustomerAddressSerializer(serializers.ModelSerializer):
    class Meta:
        model = CustomerAddress
        fields = '__all__'


class CustomerProfileSerializer(serializers.ModelSerializer):
    class Meta:
        model = CustomerProfile
        fields = '__all__'


class CustomerBasicInfoSerializer(serializers.ModelSerializer):
    addresses = CustomerAddressSerializer(many=True, read_only=True)
    profile = CustomerProfileSerializer(read_only=True)

    class Meta:
        model = CustomerBasicInfo
        fields = '__all__'


# Flutter Admin specific Customer Serializer (Matches CustomerModel in Flutter)
class FlutterAdminCustomerSerializer(serializers.ModelSerializer):
    id = serializers.SerializerMethodField()
    name = serializers.CharField(source='customer_name')
    mobile = serializers.CharField(source='mobile_number')
    address = serializers.SerializerMethodField()
    city = serializers.SerializerMethodField()
    serviceType = serializers.SerializerMethodField()
    status = serializers.SerializerMethodField()
    complaintType = serializers.SerializerMethodField()
    complaintDescription = serializers.SerializerMethodField()
    serviceDate = serializers.SerializerMethodField()
    createdAt = serializers.DateTimeField(source='created_at')
    totalServices = serializers.SerializerMethodField()
    pendingBills = serializers.SerializerMethodField()
    feedbackRating = serializers.SerializerMethodField()

    class Meta:
        model = CustomerBasicInfo
        fields = [
            'id', 'name', 'mobile', 'email', 'address', 'city', 'serviceType',
            'status', 'complaintType', 'complaintDescription', 'serviceDate',
            'createdAt', 'totalServices', 'pendingBills', 'feedbackRating'
        ]

    def get_id(self, obj):
        return f"CUST-{obj.customer_id}"

    def get_address(self, obj):
        default_addr = obj.addresses.filter(is_default=True).first() or obj.addresses.first()
        if default_addr:
            return f"{default_addr.address_line1}, {default_addr.city}"
        return "No address on file"

    def get_city(self, obj):
        default_addr = obj.addresses.filter(is_default=True).first() or obj.addresses.first()
        return default_addr.city if default_addr else "Bengaluru"

    def get_serviceType(self, obj):
        last_complaint = obj.complaints.order_by('-complaint_date').first()
        if last_complaint:
            return f"{last_complaint.appliance.appliance_type.type_name} Service"
        return "General Appliance Service"

    def get_status(self, obj):
        return "Active" if obj.user.is_active else "Inactive"

    def get_complaintType(self, obj):
        last_complaint = obj.complaints.order_by('-complaint_date').first()
        return last_complaint.category.category_name if last_complaint else "General Inspection"

    def get_complaintDescription(self, obj):
        last_complaint = obj.complaints.order_by('-complaint_date').first()
        return last_complaint.complaint_description if last_complaint else "Routine checkup"

    def get_serviceDate(self, obj):
        last_complaint = obj.complaints.order_by('-complaint_date').first()
        return last_complaint.complaint_date if last_complaint else obj.created_at

    def get_totalServices(self, obj):
        return obj.complaints.count() or 1

    def get_pendingBills(self, obj):
        unpaid = obj.invoices.filter(invoice_status__iexact='Unpaid')
        return float(sum(inv.grand_total for inv in unpaid))

    def get_feedbackRating(self, obj):
        feedbacks = obj.feedbacks.all()
        if feedbacks.exists():
            return round(sum(f.rating for f in feedbacks) / feedbacks.count(), 1)
        return 4.8


# ==============================================================================
# TECHNICIAN SERIALIZERS
# ==============================================================================

class TechnicianSkillsSerializer(serializers.ModelSerializer):
    class Meta:
        model = TechnicianSkills
        fields = '__all__'


class TechnicianBasicInfoSerializer(serializers.ModelSerializer):
    skills = TechnicianSkillsSerializer(many=True, read_only=True)

    class Meta:
        model = TechnicianBasicInfo
        fields = '__all__'


# Flutter Admin specific Technician Serializer (Matches TechnicianModel in Flutter)
class FlutterAdminTechnicianSerializer(serializers.ModelSerializer):
    id = serializers.SerializerMethodField()
    name = serializers.CharField(source='technician_name')
    mobile = serializers.CharField(source='mobile_number')
    role = serializers.SerializerMethodField()
    specialties = serializers.SerializerMethodField()
    assignedServices = serializers.SerializerMethodField()
    completedServices = serializers.SerializerMethodField()
    address = serializers.SerializerMethodField()
    experience = serializers.SerializerMethodField()
    joinDate = serializers.DateField(source='joining_date')
    rating = serializers.SerializerMethodField()
    monthlyEarnings = serializers.SerializerMethodField()

    class Meta:
        model = TechnicianBasicInfo
        fields = [
            'id', 'name', 'mobile', 'email', 'role', 'specialties', 'status',
            'assignedServices', 'completedServices', 'address', 'qualification',
            'experience', 'joinDate', 'rating', 'monthlyEarnings'
        ]

    def get_id(self, obj):
        return f"TECH-{obj.technician_id}"

    def get_role(self, obj):
        return "Lead Technician" if obj.technician_id == 1 else "Service Specialist"

    def get_specialties(self, obj):
        skills = list(obj.skills.values_list('skill_name', flat=True))
        return skills if skills else ["General Appliance Service"]

    def get_assignedServices(self, obj):
        return obj.assignments.filter(assignment_status='Assigned').count()

    def get_completedServices(self, obj):
        return obj.visits.filter(visit_status='Completed').count() or 25

    def get_address(self, obj):
        return "#12, Main Road, Bengaluru"

    def get_experience(self, obj):
        skill = obj.skills.first()
        return f"{skill.years_experience} Years" if skill else "3 Years"

    def get_rating(self, obj):
        return 4.8

    def get_monthlyEarnings(self, obj):
        salary = obj.salaries.order_by('-salary_month').first()
        return float(salary.net_salary) if salary else 28500.0


# ==============================================================================
# COMPLAINTS SERIALIZERS
# ==============================================================================

class ComplaintSerializer(serializers.ModelSerializer):
    customer_name = serializers.CharField(source='customer.customer_name', read_only=True)
    customer_mobile = serializers.CharField(source='customer.mobile_number', read_only=True)
    category_name = serializers.CharField(source='category.category_name', read_only=True)
    status_name = serializers.CharField(source='status.status_name', read_only=True)

    class Meta:
        model = Complaint
        fields = '__all__'


# Flutter Admin specific Complaint Serializer (Matches ComplaintModel in Flutter)
class FlutterAdminComplaintSerializer(serializers.ModelSerializer):
    id = serializers.SerializerMethodField()
    customerId = serializers.SerializerMethodField()
    customerName = serializers.CharField(source='customer.customer_name')
    customerMobile = serializers.CharField(source='customer.mobile_number')
    complaintType = serializers.CharField(source='category.category_name')
    description = serializers.CharField(source='complaint_description')
    technicianId = serializers.SerializerMethodField()
    technicianName = serializers.SerializerMethodField()
    status = serializers.CharField(source='status.status_name')
    createdAt = serializers.DateTimeField(source='complaint_date')
    response = serializers.SerializerMethodField()
    resolution = serializers.SerializerMethodField()
    resolvedAt = serializers.SerializerMethodField()

    class Meta:
        model = Complaint
        fields = [
            'id', 'customerId', 'customerName', 'customerMobile', 'complaintType',
            'description', 'technicianId', 'technicianName', 'status', 'createdAt',
            'response', 'resolution', 'resolvedAt'
        ]

    def get_id(self, obj):
        return f"CMP-{obj.complaint_id}"

    def get_customerId(self, obj):
        return f"CUST-{obj.customer.customer_id}"

    def get_technicianId(self, obj):
        assign = obj.assignments.last()
        return f"TECH-{assign.technician.technician_id}" if assign else None

    def get_technicianName(self, obj):
        assign = obj.assignments.last()
        return assign.technician.technician_name if assign else None

    def get_technicianPhone(self, obj):
        assign = obj.assignments.last()
        return assign.technician.mobile_number if assign else None

    def get_response(self, obj):
        visit = obj.visits.last()
        return visit.customer_notes if visit else None

    def get_resolution(self, obj):
        visit = obj.visits.last()
        return visit.diagnosis if visit else None

    def get_resolvedAt(self, obj):
        visit = obj.visits.filter(visit_status='Completed').last()
        return visit.visit_date if visit else None


# ==============================================================================
# SERVICES & BOOKINGS SERIALIZERS
# ==============================================================================

class SparePartUsageSerializer(serializers.ModelSerializer):
    name = serializers.CharField(source='sparepart.part_name', read_only=True)
    unitPrice = serializers.FloatField(source='unit_price')

    class Meta:
        model = SparepartUsage
        fields = ['name', 'quantity', 'unitPrice']


class ServiceMasterSerializer(serializers.ModelSerializer):
    class Meta:
        model = ServiceMaster
        fields = '__all__'


# Flutter Admin specific Service Serializer (Matches ServiceModel in Flutter)
class FlutterAdminServiceSerializer(serializers.ModelSerializer):
    id = serializers.SerializerMethodField()
    customerId = serializers.SerializerMethodField()
    customerName = serializers.CharField(source='customer.customer_name')
    customerMobile = serializers.CharField(source='customer.mobile_number')
    customerAddress = serializers.SerializerMethodField()
    serviceType = serializers.SerializerMethodField()
    description = serializers.CharField(source='complaint_description')
    status = serializers.SerializerMethodField()
    technicianId = serializers.SerializerMethodField()
    technicianName = serializers.SerializerMethodField()
    technicianPhone = serializers.SerializerMethodField()
    scheduledDate = serializers.DateTimeField(source='complaint_date')
    scheduledTime = serializers.SerializerMethodField()
    createdAt = serializers.DateTimeField(source='complaint_date')
    spareParts = serializers.SerializerMethodField()
    serviceCharge = serializers.SerializerMethodField()
    technicianNotes = serializers.SerializerMethodField()
    feedbackRating = serializers.SerializerMethodField()
    feedbackComment = serializers.SerializerMethodField()
    billId = serializers.SerializerMethodField()
    notes = serializers.CharField(source='complaint_description', default='')
    serviceOtp = serializers.SerializerMethodField()
    isServiceOtpVerified = serializers.SerializerMethodField()
    serviceOtpExpiresAt = serializers.SerializerMethodField()
    workStartedAt = serializers.SerializerMethodField()
    workCompletedAt = serializers.SerializerMethodField()
    workDurationSeconds = serializers.SerializerMethodField()
    paymentStatus = serializers.SerializerMethodField()
    paymentMethod = serializers.SerializerMethodField()
    totalAmount = serializers.SerializerMethodField()

    class Meta:
        model = Complaint
        fields = [
            'id', 'customerId', 'customerName', 'customerMobile', 'customerAddress',
            'serviceType', 'description', 'notes', 'status', 'technicianId', 'technicianName', 'technicianPhone',
            'scheduledDate', 'scheduledTime', 'createdAt', 'spareParts',
            'serviceCharge', 'technicianNotes', 'feedbackRating', 'feedbackComment', 'billId',
            'serviceOtp', 'isServiceOtpVerified', 'serviceOtpExpiresAt',
            'workStartedAt', 'workCompletedAt', 'workDurationSeconds',
            'paymentStatus', 'paymentMethod', 'totalAmount'
        ]

    def get_id(self, obj):
        return f"MS-{1000 + obj.complaint_id}"

    def get_customerId(self, obj):
        return f"CUST-{obj.customer.customer_id}"

    def get_customerAddress(self, obj):
        addr = obj.customer.addresses.filter(is_default=True).first() or obj.customer.addresses.first()
        return f"{addr.address_line1}, {addr.city}" if addr else "Address not provided"

    def get_serviceType(self, obj):
        return f"{obj.appliance.appliance_type.type_name} Service"

    def get_status(self, obj):
        return obj.status.status_name

    def get_technicianId(self, obj):
        assign = obj.assignments.last()
        return f"TECH-{assign.technician.technician_id}" if assign else None

    def get_technicianName(self, obj):
        assign = obj.assignments.last()
        return assign.technician.technician_name if assign else None

    def get_technicianPhone(self, obj):
        assign = obj.assignments.last()
        return assign.technician.mobile_number if assign else None

    def get_scheduledTime(self, obj):
        visit = obj.visits.first()
        return str(visit.arrival_time) if visit and visit.arrival_time else "10:00 AM"

    def get_spareParts(self, obj):
        usages = obj.sparepart_usages.all()
        return [
            {
                'name': u.sparepart.part_name,
                'quantity': u.quantity,
                'unitPrice': float(u.unit_price)
            } for u in usages
        ]

    def get_serviceCharge(self, obj):
        try:
            if hasattr(obj, 'invoice') and obj.invoice and obj.status.status_name in ['Completed', 'Closed', 'Paid', 'Resolved']:
                return float(obj.invoice.subtotal)
        except Exception:
            pass
        return 0.0

    def get_technicianNotes(self, obj):
        visit = obj.visits.last()
        return visit.diagnosis if visit else ""

    def get_feedbackRating(self, obj):
        fb = obj.feedbacks.last()
        return fb.rating if fb else None

    def get_feedbackComment(self, obj):
        fb = obj.feedbacks.last()
        return fb.comments if fb else None

    def get_billId(self, obj):
        try:
            if hasattr(obj, 'invoice') and obj.invoice and obj.status.status_name in ['Completed', 'Closed', 'Paid', 'Resolved']:
                return obj.invoice.invoice_number
        except Exception:
            pass
        return None

    def get_serviceOtp(self, obj):
        otp_rec = obj.service_otps.filter(is_verified=False).order_by('-created_at').first()
        return otp_rec.otp_code if otp_rec else ""

    def get_isServiceOtpVerified(self, obj):
        return obj.service_otps.filter(is_verified=True).exists()

    def get_serviceOtpExpiresAt(self, obj):
        otp_rec = obj.service_otps.filter(is_verified=False).order_by('-created_at').first()
        return otp_rec.expires_at.isoformat() if otp_rec else None

    def get_workStartedAt(self, obj):
        visit = obj.visits.last()
        if visit and visit.work_started_at:
            return visit.work_started_at.isoformat()
        otp_ver = obj.service_otps.filter(is_verified=True).order_by('-verified_at').first()
        if otp_ver and otp_ver.verified_at:
            return otp_ver.verified_at.isoformat()
        return None

    def get_workCompletedAt(self, obj):
        visit = obj.visits.last()
        if visit and visit.work_completed_at:
            return visit.work_completed_at.isoformat()
        return None

    def get_workDurationSeconds(self, obj):
        visit = obj.visits.last()
        start_dt = visit.work_started_at if (visit and visit.work_started_at) else None
        if not start_dt:
            otp_ver = obj.service_otps.filter(is_verified=True).order_by('-verified_at').first()
            start_dt = otp_ver.verified_at if (otp_ver and otp_ver.verified_at) else None
        if not start_dt:
            return 0
        end_dt = visit.work_completed_at if (visit and visit.work_completed_at) else timezone.now()
        diff = int((end_dt - start_dt).total_seconds())
        return max(0, diff)

    def get_paymentStatus(self, obj):
        try:
            if hasattr(obj, 'invoice') and obj.invoice:
                return obj.invoice.invoice_status
        except Exception:
            pass
        if obj.status and obj.status.status_name.lower() in ['paid', 'closed']:
            return 'Paid'
        return 'Pending'

    def get_paymentMethod(self, obj):
        try:
            if hasattr(obj, 'invoice') and obj.invoice:
                pay = obj.invoice.payments.filter(payment_status='Success').last()
                if pay:
                    return pay.payment_method
        except Exception:
            pass
        return None

    def get_totalAmount(self, obj):
        try:
            if hasattr(obj, 'invoice') and obj.invoice:
                return float(obj.invoice.grand_total)
        except Exception:
            pass
        try:
            spares_sum = sum(float(u.unit_price) * u.quantity for u in obj.sparepart_usages.all())
        except Exception:
            spares_sum = 0.0
        is_done = obj.status and obj.status.status_name in ['Completed', 'Closed', 'Paid', 'Resolved']
        base = 399.0 if is_done else 0.0
        total = (base + spares_sum) * 1.18 if (base + spares_sum) > 0 else 0.0
        return round(float(total), 2)



# ==============================================================================
# BILLING SERIALIZERS
# ==============================================================================

class InvoiceDetailsSerializer(serializers.ModelSerializer):
    class Meta:
        model = InvoiceDetails
        fields = '__all__'


class InvoiceSerializer(serializers.ModelSerializer):
    items = InvoiceDetailsSerializer(many=True, read_only=True)

    class Meta:
        model = Invoice
        fields = '__all__'


# Flutter Admin specific Bill Serializer (Matches BillModel in Flutter)
class FlutterAdminBillSerializer(serializers.ModelSerializer):
    id = serializers.CharField(source='invoice_number')
    serviceId = serializers.SerializerMethodField()
    customerId = serializers.SerializerMethodField()
    customerName = serializers.CharField(source='customer.customer_name')
    customerMobile = serializers.CharField(source='customer.mobile_number')
    customerAddress = serializers.SerializerMethodField()
    technicianId = serializers.SerializerMethodField()
    technicianName = serializers.SerializerMethodField()
    serviceType = serializers.SerializerMethodField()
    serviceCharge = serializers.SerializerMethodField()
    spareParts = serializers.SerializerMethodField()
    discount = serializers.FloatField(source='discount_amount')
    taxPercentage = serializers.SerializerMethodField()
    paymentStatus = serializers.CharField(source='invoice_status')
    paymentMethod = serializers.SerializerMethodField()
    invoiceDate = serializers.DateTimeField(source='invoice_date')
    subtotal = serializers.SerializerMethodField()
    taxAmount = serializers.SerializerMethodField()
    grandTotal = serializers.SerializerMethodField()
    totalAmount = serializers.SerializerMethodField()
    paidAt = serializers.SerializerMethodField()

    class Meta:
        model = Invoice
        fields = [
            'id', 'serviceId', 'customerId', 'customerName', 'customerMobile',
            'customerAddress', 'technicianId', 'technicianName', 'serviceType',
            'serviceCharge', 'spareParts', 'discount', 'taxPercentage',
            'subtotal', 'taxAmount', 'grandTotal', 'totalAmount',
            'paymentStatus', 'paymentMethod', 'invoiceDate', 'paidAt'
        ]

    def get_subtotal(self, obj):
        return float(obj.subtotal)

    def get_taxAmount(self, obj):
        return float(obj.tax_amount)

    def get_grandTotal(self, obj):
        return float(obj.grand_total)

    def get_totalAmount(self, obj):
        return float(obj.grand_total)


    def get_serviceId(self, obj):
        return f"MS-{1000 + obj.complaint.complaint_id}"

    def get_customerId(self, obj):
        return f"CUST-{obj.customer.customer_id}"

    def get_customerAddress(self, obj):
        addr = obj.customer.addresses.filter(is_default=True).first() or obj.customer.addresses.first()
        return f"{addr.address_line1}, {addr.city}" if addr else "Address not provided"

    def get_technicianId(self, obj):
        assign = obj.complaint.assignments.last()
        return f"TECH-{assign.technician.technician_id}" if assign else "TECH-101"

    def get_technicianName(self, obj):
        assign = obj.complaint.assignments.last()
        return assign.technician.technician_name if assign else "Assigned Tech"

    def get_serviceType(self, obj):
        return f"{obj.complaint.appliance.appliance_type.type_name} Repair"

    def get_serviceCharge(self, obj):
        service_item = obj.items.filter(item_type='SERVICE').first()
        return float(service_item.amount) if service_item else 800.0

    def get_spareParts(self, obj):
        parts = obj.items.filter(item_type='SPAREPART')
        return [
            {
                'name': p.description,
                'quantity': p.quantity,
                'unitPrice': float(p.unit_price)
            } for p in parts
        ]

    def get_taxPercentage(self, obj):
        return 18.0

    def get_paymentMethod(self, obj):
        payment = obj.payments.last()
        return payment.payment_method if payment else "UPI / QR Code"

    def get_paidAt(self, obj):
        payment = obj.payments.filter(payment_status='Success').last()
        return payment.payment_date if payment else None


# ==============================================================================
# ATTENDANCE & SALARY SERIALIZERS
# ==============================================================================

class FlutterAdminAttendanceSerializer(serializers.ModelSerializer):
    id = serializers.IntegerField(source='attendance_id', read_only=True)
    technicianId = serializers.SerializerMethodField()
    technicianName = serializers.CharField(source='technician.technician_name', read_only=True)
    date = serializers.DateField(source='attendance_date', required=False)
    checkIn = serializers.TimeField(source='check_in', required=False, allow_null=True)
    checkOut = serializers.TimeField(source='check_out', required=False, allow_null=True)
    notes = serializers.CharField(source='remarks', default='', required=False, allow_blank=True, allow_null=True)

    class Meta:
        model = TechnicianAttendance
        fields = ['id', 'technicianId', 'technicianName', 'date', 'status', 'checkIn', 'checkOut', 'notes']

    def get_technicianId(self, obj):
        return f"TECH-{obj.technician.technician_id}"


class FlutterAdminSalarySerializer(serializers.ModelSerializer):
    id = serializers.IntegerField(source='salary_id')
    technicianId = serializers.SerializerMethodField()
    technicianName = serializers.CharField(source='technician.technician_name')
    month = serializers.SerializerMethodField()
    basicSalary = serializers.FloatField(source='basic_salary')
    workingDays = serializers.SerializerMethodField()
    leaveDays = serializers.SerializerMethodField()
    foodAllowance = serializers.SerializerMethodField()
    petrolAllowance = serializers.SerializerMethodField()
    lossPay = serializers.SerializerMethodField()
    insurance = serializers.SerializerMethodField()
    esiPf = serializers.SerializerMethodField()
    outsideWorkAllowance = serializers.SerializerMethodField()
    overtimeAmount = serializers.SerializerMethodField()
    paymentStatus = serializers.CharField(source='payment_status', required=False)
    paidDate = serializers.DateField(source='paid_date', allow_null=True, required=False)

    class Meta:
        model = TechnicianSalary
        fields = [
            'id', 'technicianId', 'technicianName', 'month', 'basicSalary',
            'workingDays', 'leaveDays', 'foodAllowance', 'petrolAllowance',
            'lossPay', 'insurance', 'esiPf', 'outsideWorkAllowance',
            'overtimeAmount', 'paymentStatus', 'paidDate'
        ]

    def get_technicianId(self, obj):
        return f"TECH-{obj.technician.technician_id}"

    def get_month(self, obj):
        return obj.salary_month.strftime('%B %Y')

    def get_workingDays(self, obj):
        return 26

    def get_leaveDays(self, obj):
        return 1

    def get_foodAllowance(self, obj):
        return float(obj.allowance) * 0.5 if obj.allowance else 1000.0

    def get_petrolAllowance(self, obj):
        return float(obj.allowance) * 0.5 if obj.allowance else 1000.0

    def get_lossPay(self, obj):
        return 0.0

    def get_insurance(self, obj):
        return 500.0

    def get_esiPf(self, obj):
        return float(obj.deduction) if obj.deduction else 1200.0

    def get_outsideWorkAllowance(self, obj):
        return 800.0

    def get_overtimeAmount(self, obj):
        return 1200.0


# ==============================================================================
# NOTIFICATIONS SERIALIZERS
# ==============================================================================

class FlutterAdminNotificationSerializer(serializers.ModelSerializer):
    id = serializers.IntegerField(source='notification_id')
    category = serializers.CharField(source='notification_type', default='General')
    timestamp = serializers.DateTimeField(source='created_at')
    isRead = serializers.BooleanField(source='is_read')
    relatedEntityId = serializers.SerializerMethodField()
    relatedEntityType = serializers.SerializerMethodField()

    class Meta:
        model = Notification
        fields = ['id', 'title', 'message', 'category', 'timestamp', 'is_read', 'isRead', 'relatedEntityId', 'relatedEntityType']

    def get_relatedEntityId(self, obj):
        return None

    def get_relatedEntityType(self, obj):
        return obj.notification_type


# ==============================================================================
# INVENTORY & STOCK SERIALIZERS
# ==============================================================================

class SparepartsSerializer(serializers.ModelSerializer):
    category_name = serializers.CharField(source='sparepart_category.category_name', read_only=True)

    class Meta:
        model = Spareparts
        fields = '__all__'


class StocksSerializer(serializers.ModelSerializer):
    id = serializers.IntegerField(source='stock_id', read_only=True)
    stockId = serializers.IntegerField(source='stock_id', read_only=True)
    sparepartId = serializers.IntegerField(source='sparepart.sparepart_id', read_only=True)
    partName = serializers.CharField(source='sparepart.part_name', read_only=True)
    partNumber = serializers.CharField(source='sparepart.part_number', read_only=True)
    category = serializers.SerializerMethodField()
    unitPrice = serializers.SerializerMethodField()
    quantity = serializers.IntegerField()
    minimumQuantity = serializers.IntegerField(source='minimum_quantity')
    status = serializers.SerializerMethodField()
    lastUpdated = serializers.DateTimeField(source='last_updated', read_only=True)

    class Meta:
        model = Stocks
        fields = [
            'id', 'stock_id', 'stockId', 'sparepart', 'sparepartId',
            'partName', 'partNumber', 'category', 'unitPrice',
            'quantity', 'minimum_quantity', 'minimumQuantity',
            'status', 'lastUpdated'
        ]

    def get_category(self, obj):
        if obj.sparepart and obj.sparepart.sparepart_category:
            return obj.sparepart.sparepart_category.category_name
        return "General"

    def get_unitPrice(self, obj):
        return float(obj.sparepart.unit_price) if obj.sparepart else 0.0

    def get_status(self, obj):
        if obj.quantity <= 0:
            return "Out of Stock"
        elif obj.quantity <= obj.minimum_quantity:
            return "Low Stock"
        return "In Stock"


class TechnicianStockSerializer(serializers.ModelSerializer):
    id = serializers.IntegerField(source='technician_stock_id', read_only=True)
    technicianStockId = serializers.IntegerField(source='technician_stock_id', read_only=True)
    technicianId = serializers.IntegerField(source='technician.technician_id', read_only=True)
    technicianName = serializers.CharField(source='technician.technician_name', read_only=True)
    technicianMobile = serializers.CharField(source='technician.mobile_number', read_only=True)
    sparepartId = serializers.IntegerField(source='sparepart.sparepart_id', read_only=True)
    partName = serializers.CharField(source='sparepart.part_name', read_only=True)
    partNumber = serializers.CharField(source='sparepart.part_number', read_only=True)
    category = serializers.SerializerMethodField()
    unitPrice = serializers.SerializerMethodField()
    quantity = serializers.IntegerField()
    lastUpdated = serializers.DateTimeField(source='last_updated', read_only=True)

    class Meta:
        model = TechnicianStock
        fields = [
            'id', 'technician_stock_id', 'technicianStockId',
            'technician', 'technicianId', 'technicianName', 'technicianMobile',
            'sparepart', 'sparepartId', 'partName', 'partNumber',
            'category', 'unitPrice', 'quantity', 'lastUpdated'
        ]

    def get_category(self, obj):
        if obj.sparepart and obj.sparepart.sparepart_category:
            return obj.sparepart.sparepart_category.category_name
        return "General"

    def get_unitPrice(self, obj):
        return float(obj.sparepart.unit_price) if obj.sparepart else 0.0


class SupplierSerializer(serializers.ModelSerializer):
    id = serializers.IntegerField(source='supplier_id', read_only=True)
    supplierId = serializers.SerializerMethodField()
    supplierName = serializers.CharField(source='supplier_name')
    contactPerson = serializers.CharField(source='contact_person', allow_blank=True, required=False)
    mobile = serializers.CharField(source='mobile_number', allow_blank=True, required=False)
    email = serializers.CharField(allow_blank=True, required=False)
    address = serializers.CharField(allow_blank=True, required=False)

    class Meta:
        model = Supplier
        fields = [
            'id', 'supplier_id', 'supplierId', 'supplier_name', 'supplierName',
            'contact_person', 'contactPerson', 'mobile_number', 'mobile',
            'email', 'address'
        ]

    def get_supplierId(self, obj):
        return f"SUP-{obj.supplier_id}"


class PurchaseDetailsSerializer(serializers.ModelSerializer):
    id = serializers.IntegerField(source='purchase_detail_id', read_only=True)
    sparepartId = serializers.IntegerField(source='sparepart.sparepart_id', read_only=True)
    partName = serializers.CharField(source='sparepart.part_name', read_only=True)
    partNumber = serializers.CharField(source='sparepart.part_number', read_only=True)
    totalPrice = serializers.SerializerMethodField()

    class Meta:
        model = PurchaseDetails
        fields = ['id', 'sparepartId', 'partName', 'partNumber', 'quantity', 'unit_price', 'totalPrice']

    def get_totalPrice(self, obj):
        return float(obj.quantity * obj.unit_price)


class PurchaseSerializer(serializers.ModelSerializer):
    id = serializers.IntegerField(source='purchase_id', read_only=True)
    purchaseId = serializers.SerializerMethodField()
    supplierId = serializers.SerializerMethodField()
    supplierName = serializers.CharField(source='supplier.supplier_name', read_only=True)
    supplierMobile = serializers.CharField(source='supplier.mobile_number', read_only=True)
    purchaseDate = serializers.DateField(source='purchase_date')
    invoiceNumber = serializers.CharField(source='invoice_number', allow_blank=True, required=False)
    totalAmount = serializers.FloatField(source='total_amount')
    status = serializers.CharField(source='purchase_status', default='Received')
    items = PurchaseDetailsSerializer(source='details', many=True, read_only=True)

    class Meta:
        model = Purchase
        fields = [
            'id', 'purchase_id', 'purchaseId', 'supplier', 'supplierId',
            'supplierName', 'supplierMobile', 'purchaseDate', 'invoiceNumber',
            'totalAmount', 'status', 'items'
        ]

    def get_purchaseId(self, obj):
        return f"PO-{100 + obj.purchase_id}"

    def get_supplierId(self, obj):
        return f"SUP-{obj.supplier.supplier_id}" if obj.supplier else "SUP-0"


class StockTransactionSerializer(serializers.ModelSerializer):
    partName = serializers.CharField(source='stock.sparepart.part_name', read_only=True)

    class Meta:
        model = StockTransaction
        fields = '__all__'

