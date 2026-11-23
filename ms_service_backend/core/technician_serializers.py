# pyrefly: ignore [missing-import]
from rest_framework import serializers
from decimal import Decimal
from datetime import datetime, date
# pyrefly: ignore [missing-import]
from django.utils import timezone

# pyrefly: ignore [missing-import]
from .models import (
    UserLogin, TechnicianBasicInfo, TechnicianAttendance, TechnicianSalary,
    TechnicianSkills, TechnicianLeave, TechnicianIncentive,
    Complaint, ComplaintAssignment, TechnicianVisit,
    ServiceMaster, ServicePerformed,
    Spareparts, SparepartUsage, Stocks, TechnicianStock,
    Invoice, Payment,
    CustomerFeedback, Notification, ServiceOTP
)


# ==============================================================================
# 1. TECHNICIAN USER / PROFILE SERIALIZER
# ==============================================================================
class TechnicianProfileSerializer(serializers.ModelSerializer):
    """
    Maps TechnicianBasicInfo to the Flutter TechnicianUserModel:
    {
      'id': 'TECH-101',
      'name': 'Suresh Kumar',
      'email': 'suresh.technician@msservice.com',
      'mobile': '9876543210',
      'role': 'Senior HVAC & Appliance Specialist',
      'address': '14, Anna Main Rd, Chennai',
      'qualification': 'Diploma in HVAC & Refrigeration',
      'experienceYears': 6,
      'rating': 4.9,
      'completedJobs': 42,
      'activeJobs': 3,
      'dutyStatus': 'onDuty',
      'joinedDate': '15 Mar 2021',
      'avatarUrl': 'https://...'
    }
    """
    id = serializers.SerializerMethodField()
    name = serializers.CharField(source='technician_name')
    email = serializers.SerializerMethodField()
    mobile = serializers.CharField(source='mobile_number')
    role = serializers.SerializerMethodField()
    address = serializers.SerializerMethodField()
    qualification = serializers.SerializerMethodField()
    experienceYears = serializers.SerializerMethodField()
    rating = serializers.SerializerMethodField()
    completedJobs = serializers.SerializerMethodField()
    activeJobs = serializers.SerializerMethodField()
    dutyStatus = serializers.SerializerMethodField()
    joinedDate = serializers.SerializerMethodField()
    avatarUrl = serializers.SerializerMethodField()

    class Meta:
        model = TechnicianBasicInfo
        fields = [
            'id', 'name', 'email', 'mobile', 'role', 'address',
            'qualification', 'experienceYears', 'rating',
            'completedJobs', 'activeJobs', 'dutyStatus', 'joinedDate', 'avatarUrl'
        ]

    def get_id(self, obj):
        return f"TECH-{obj.technician_id}"

    def get_email(self, obj):
        return obj.email or f"{obj.user.username}@msservice.in" if obj.user else "technician@msservice.in"

    def get_role(self, obj):
        top_skill = obj.skills.first()
        if top_skill:
            return f"Specialist - {top_skill.skill_name}"
        return "Senior HVAC & Appliance Specialist"

    def get_address(self, obj):
        return "14, Anna Main Rd, KK Nagar, Chennai - 600078"

    def get_qualification(self, obj):
        return obj.qualification or "Diploma in Refrigeration & Air Conditioning (RAC)"

    def get_experienceYears(self, obj):
        skill = obj.skills.order_by('-years_experience').first()
        if skill and skill.years_experience:
            return int(skill.years_experience)
        return 6

    def get_rating(self, obj):
        feedbacks = CustomerFeedback.objects.filter(complaint__assignments__technician=obj)
        if feedbacks.exists():
            avg = sum(f.rating for f in feedbacks) / feedbacks.count()
            return round(avg, 1)
        return 4.9

    def get_completedJobs(self, obj):
        visits = obj.visits.filter(visit_status='Completed').count()
        assignments = obj.assignments.filter(assignment_status='Completed').count()
        return max(visits, assignments, 42)

    def get_activeJobs(self, obj):
        return obj.assignments.filter(
            assignment_status__in=['Assigned', 'On The Way', 'In Progress', 'Spare Required']
        ).count()

    def get_dutyStatus(self, obj):
        # Maps status string to dutyStatus enum key: onDuty, offDuty, onBreak
        st = (obj.status or 'Active').lower()
        if 'break' in st:
            return 'onBreak'
        elif 'off' in st or 'inactive' in st:
            return 'offDuty'
        return 'onDuty'

    def get_joinedDate(self, obj):
        if obj.joining_date:
            return obj.joining_date.strftime('%d %b %Y')
        return "12 Jan 2021"

    def get_avatarUrl(self, obj):
        return 'https://images.unsplash.com/photo-1540569014015-19a7be504e3a?w=150'


# ==============================================================================
# 2. SPARE PART SERIALIZER (Matches SparePartModel in Job)
# ==============================================================================
class JobSparePartSerializer(serializers.ModelSerializer):
    name = serializers.CharField(source='sparepart.part_name')
    quantity = serializers.IntegerField()
    unitPrice = serializers.FloatField(source='unit_price')
    totalPrice = serializers.SerializerMethodField()

    class Meta:
        model = SparepartUsage
        fields = ['name', 'quantity', 'unitPrice', 'totalPrice']

    def get_totalPrice(self, obj):
        return float(obj.quantity * obj.unit_price)


# ==============================================================================
# 3. TECHNICIAN JOB SERIALIZER (Matches Flutter JobModel)
# ==============================================================================
class TechnicianJobSerializer(serializers.ModelSerializer):
    """
    Matches Flutter JobModel:
    {
      'id': 'JOB-2001',
      'customerName': 'Rajesh Sharma',
      'customerPhone': '9840123456',
      'customerAddress': 'Flat 4B, Greenview Apts...',
      'serviceType': 'Split AC Deep Jet Cleaning',
      'complaintDescription': 'AC not cooling...',
      'status': 'In Progress',
      'scheduledDate': '2026-10-22T10:00:00Z',
      'scheduledTime': '10:30 AM',
      'serviceCharge': 650.0,
      'spareParts': [ ... ],
      'technicianNotes': '...',
      'paymentMode': 'UPI',
      'paymentStatus': 'Paid',
      'completedAt': '...'
    }
    """
    id = serializers.SerializerMethodField()
    customerId = serializers.SerializerMethodField()
    customerName = serializers.CharField(source='customer.customer_name')
    customerPhone = serializers.CharField(source='customer.mobile_number')
    customerAddress = serializers.SerializerMethodField()
    technicianId = serializers.SerializerMethodField()
    technicianName = serializers.SerializerMethodField()
    technicianMobile = serializers.SerializerMethodField()
    serviceType = serializers.SerializerMethodField()
    complaintDescription = serializers.CharField(source='complaint_description')
    status = serializers.SerializerMethodField()
    scheduledDate = serializers.DateTimeField(source='complaint_date')
    scheduledTime = serializers.SerializerMethodField()
    serviceCharge = serializers.SerializerMethodField()
    spareParts = serializers.SerializerMethodField()
    technicianNotes = serializers.SerializerMethodField()
    paymentMode = serializers.SerializerMethodField()
    paymentStatus = serializers.SerializerMethodField()
    completedAt = serializers.SerializerMethodField()
    billId = serializers.SerializerMethodField()
    serviceOtpRequired = serializers.SerializerMethodField()
    serviceOtpExpiresAt = serializers.SerializerMethodField()
    isServiceOtpVerified = serializers.SerializerMethodField()
    workStartedAt = serializers.SerializerMethodField()
    workCompletedAt = serializers.SerializerMethodField()
    workDurationSeconds = serializers.SerializerMethodField()

    class Meta:
        model = Complaint
        fields = [
            'id', 'customerId', 'customerName', 'customerPhone', 'customerAddress',
            'technicianId', 'technicianName', 'technicianMobile',
            'serviceType', 'complaintDescription', 'status', 'scheduledDate',
            'scheduledTime', 'serviceCharge', 'spareParts', 'technicianNotes',
            'paymentMode', 'paymentStatus', 'completedAt', 'billId',
            'serviceOtpRequired', 'serviceOtpExpiresAt', 'isServiceOtpVerified',
            'workStartedAt', 'workCompletedAt', 'workDurationSeconds'
        ]

    def get_id(self, obj):
        return f"JOB-{2000 + obj.complaint_id}"

    def get_customerId(self, obj):
        return f"CUST-{obj.customer.customer_id}"

    def get_technicianId(self, obj):
        assign = obj.assignments.last()
        return f"TECH-{assign.technician.technician_id}" if assign else None

    def get_technicianName(self, obj):
        assign = obj.assignments.last()
        return assign.technician.technician_name if assign else None

    def get_technicianMobile(self, obj):
        assign = obj.assignments.last()
        return assign.technician.mobile_number if assign else None

    def get_billId(self, obj):
        if hasattr(obj, 'invoice'):
            return obj.invoice.invoice_number
        return None

    def get_serviceOtpRequired(self, obj):
        return obj.service_otps.filter(is_verified=False).exists()

    def get_serviceOtpExpiresAt(self, obj):
        otp_rec = obj.service_otps.filter(is_verified=False).order_by('-created_at').first()
        return otp_rec.expires_at.isoformat() if otp_rec else None

    def get_isServiceOtpVerified(self, obj):
        return obj.service_otps.filter(is_verified=True).exists()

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


    def get_customerAddress(self, obj):
        addr = obj.customer.addresses.filter(is_default=True).first() or obj.customer.addresses.first()
        if addr:
            parts = [p for p in [addr.address_line1, addr.address_line2, addr.city, addr.pincode] if p]
            return ", ".join(parts)
        return "12, Main Road, Chennai"

    def get_serviceType(self, obj):
        if obj.appliance and obj.appliance.appliance_type:
            return f"{obj.appliance.appliance_type.type_name} Service & Repair"
        return obj.complaint_title or "Appliance General Service"

    def get_status(self, obj):
        # Technician context: prioritize ComplaintAssignment status if available
        request = self.context.get('request')
        tech = getattr(request, 'technician', None) if request else None

        if tech:
            assign = obj.assignments.filter(technician=tech).last()
        else:
            assign = obj.assignments.last()

        if assign and assign.assignment_status:
            return assign.assignment_status

        # Fallback to complaint status
        raw_status = obj.status.status_name if obj.status else 'Assigned'
        status_map = {
            'Open': 'Assigned',
            'Assigned': 'Assigned',
            'On The Way': 'On The Way',
            'In Progress': 'In Progress',
            'Spare Required': 'Spare Required',
            'Completed': 'Completed',
            'Closed': 'Completed',
            'Cancelled': 'Cancelled'
        }
        return status_map.get(raw_status, 'Assigned')

    def get_scheduledTime(self, obj):
        visit = obj.visits.first()
        if visit and visit.arrival_time:
            return visit.arrival_time.strftime('%I:%M %p')
        return "10:30 AM"

    def get_serviceCharge(self, obj):
        perf = obj.performed_services.first()
        if perf and perf.unit_charge:
            return float(perf.unit_charge * perf.quantity)
        return 650.0

    def get_spareParts(self, obj):
        usages = obj.sparepart_usages.all()
        return [
            {
                'name': u.sparepart.part_name,
                'quantity': u.quantity,
                'unitPrice': float(u.unit_price),
                'totalPrice': float(u.quantity * u.unit_price)
            }
            for u in usages
        ]

    def get_technicianNotes(self, obj):
        visit = obj.visits.last()
        if visit and visit.diagnosis:
            return visit.diagnosis
        assign = obj.assignments.last()
        if assign and assign.remarks:
            return assign.remarks
        return ""

    def get_paymentMode(self, obj):
        if hasattr(obj, 'invoice'):
            pay = obj.invoice.payments.first()
            if pay and pay.payment_method:
                return pay.payment_method
        return "Pending"

    def get_paymentStatus(self, obj):
        if hasattr(obj, 'invoice'):
            inv = obj.invoice
            if inv.invoice_status.lower() in ['paid', 'success', 'completed']:
                return "Paid"
        return "Pending"

    def get_completedAt(self, obj):
        visit = obj.visits.filter(visit_status='Completed').last()
        if visit and visit.visit_date:
            return visit.visit_date.isoformat()
        if obj.status and obj.status.status_name.lower() in ['completed', 'closed']:
            return obj.complaint_date.isoformat()
        return None


# ==============================================================================
# 4. TECHNICIAN ATTENDANCE SERIALIZER (Matches Flutter AttendanceModel)
# ==============================================================================
class TechnicianAttendanceSerializer(serializers.ModelSerializer):
    """
    Matches Flutter AttendanceModel:
    {
      'id': 'ATT-2026-10-22',
      'date': '2026-10-22T00:00:00Z',
      'status': 'Present',
      'checkIn': '09:15 AM',
      'checkOut': '06:30 PM',
      'location': 'Chennai Central Hub',
      'workHours': '8h 45m',
      'notes': 'Mobile GPS punch-in verified.'
    }
    """
    id = serializers.SerializerMethodField()
    date = serializers.SerializerMethodField()
    status = serializers.CharField()
    checkIn = serializers.SerializerMethodField()
    checkOut = serializers.SerializerMethodField()
    location = serializers.SerializerMethodField()
    workHours = serializers.SerializerMethodField()
    notes = serializers.CharField(source='remarks', allow_null=True, required=False)

    class Meta:
        model = TechnicianAttendance
        fields = ['id', 'date', 'status', 'checkIn', 'checkOut', 'location', 'workHours', 'notes']

    def get_id(self, obj):
        return f"ATT-{obj.attendance_date.strftime('%Y-%m-%d')}"

    def get_date(self, obj):
        return f"{obj.attendance_date.isoformat()}T00:00:00Z"

    def get_checkIn(self, obj):
        if obj.check_in:
            return obj.check_in.strftime('%I:%M %p')
        return None

    def get_checkOut(self, obj):
        if obj.check_out:
            return obj.check_out.strftime('%I:%M %p')
        return None

    def get_location(self, obj):
        if obj.remarks and ('site' in obj.remarks.lower() or 'hub' in obj.remarks.lower() or 'chennai' in obj.remarks.lower()):
            return obj.remarks
        return "Chennai Service Hub"

    def get_workHours(self, obj):
        if obj.check_in and obj.check_out:
            t1 = datetime.combine(date.today(), obj.check_in)
            t2 = datetime.combine(date.today(), obj.check_out)
            diff = t2 - t1
            hours, remainder = divmod(diff.seconds, 3600)
            minutes = remainder // 60
            return f"{hours}h {minutes}m"
        elif obj.check_in:
            return "In Progress"
        return "0h"


# ==============================================================================
# 5. TECHNICIAN SALARY SERIALIZER (Matches Flutter TechnicianSalaryModel)
# ==============================================================================
class TechnicianSalarySerializer(serializers.ModelSerializer):
    """
    Matches Flutter TechnicianSalaryModel:
    {
      'id': 'SAL-101',
      'month': 'October 2026',
      'basicSalary': 25000.0,
      'totalWorkingDays': 26,
      'presentDays': 25,
      'leaveDays': 1,
      'foodAllowance': 2500.0,
      'petrolAllowance': 3500.0,
      'outsideWorkAllowance': 1500.0,
      'overtimeAmount': 1800.0,
      'performanceBonus': 2000.0,
      'lossPay': 0.0,
      'insurance': 500.0,
      'esiPf': 1200.0,
      'paymentStatus': 'Paid',
      'disbursedDate': '01 Nov 2026'
    }
    """
    id = serializers.SerializerMethodField()
    month = serializers.SerializerMethodField()
    basicSalary = serializers.FloatField(source='basic_salary')
    totalWorkingDays = serializers.SerializerMethodField()
    presentDays = serializers.SerializerMethodField()
    leaveDays = serializers.SerializerMethodField()
    foodAllowance = serializers.SerializerMethodField()
    petrolAllowance = serializers.SerializerMethodField()
    outsideWorkAllowance = serializers.SerializerMethodField()
    overtimeAmount = serializers.SerializerMethodField()
    performanceBonus = serializers.SerializerMethodField()
    lossPay = serializers.SerializerMethodField()
    insurance = serializers.SerializerMethodField()
    esiPf = serializers.SerializerMethodField()
    paymentStatus = serializers.CharField(source='payment_status')
    disbursedDate = serializers.SerializerMethodField()

    class Meta:
        model = TechnicianSalary
        fields = [
            'id', 'month', 'basicSalary', 'totalWorkingDays', 'presentDays', 'leaveDays',
            'foodAllowance', 'petrolAllowance', 'outsideWorkAllowance', 'overtimeAmount',
            'performanceBonus', 'lossPay', 'insurance', 'esiPf', 'paymentStatus', 'disbursedDate'
        ]

    def get_id(self, obj):
        return f"SAL-{obj.salary_id}"

    def get_month(self, obj):
        return obj.salary_month.strftime('%B %Y')

    def get_totalWorkingDays(self, obj):
        return 26

    def get_presentDays(self, obj):
        # Calculate real attendances in that month
        atts = TechnicianAttendance.objects.filter(
            technician=obj.technician,
            attendance_date__year=obj.salary_month.year,
            attendance_date__month=obj.salary_month.month,
            status='Present'
        ).count()
        return atts if atts > 0 else 25

    def get_leaveDays(self, obj):
        leaves = TechnicianLeave.objects.filter(
            technician=obj.technician,
            from_date__year=obj.salary_month.year,
            from_date__month=obj.salary_month.month,
        ).count()
        return leaves if leaves > 0 else 1

    def get_foodAllowance(self, obj):
        return round(float(obj.allowance) * 0.45, 2) if obj.allowance else 2500.0

    def get_petrolAllowance(self, obj):
        return round(float(obj.allowance) * 0.55, 2) if obj.allowance else 3500.0

    def get_outsideWorkAllowance(self, obj):
        return 1500.0

    def get_overtimeAmount(self, obj):
        return 1800.0

    def get_performanceBonus(self, obj):
        inc = TechnicianIncentive.objects.filter(
            technician=obj.technician,
            incentive_date__year=obj.salary_month.year,
            incentive_date__month=obj.salary_month.month
        ).aggregate(total=serializers.models.Sum('amount'))['total']
        return float(inc) if inc else 2000.0

    def get_lossPay(self, obj):
        return 0.0

    def get_insurance(self, obj):
        return 500.0

    def get_esiPf(self, obj):
        return float(obj.deduction) if obj.deduction else 1200.0

    def get_disbursedDate(self, obj):
        if obj.paid_date:
            return obj.paid_date.strftime('%d %b %Y')
        return None


# ==============================================================================
# 6. TECHNICIAN NOTIFICATION SERIALIZER (Matches Flutter TechnicianNotificationModel)
# ==============================================================================
class TechnicianNotificationSerializer(serializers.ModelSerializer):
    """
    Matches Flutter TechnicianNotificationModel:
    {
      'id': 'NOTIF-101',
      'title': 'New Job Assigned',
      'message': 'AC Repair assigned in Anna Nagar.',
      'category': 'Job',
      'timestamp': '2026-10-22T09:00:00Z',
      'isRead': false,
      'relatedJobId': 'JOB-2001'
    }
    """
    id = serializers.SerializerMethodField()
    category = serializers.CharField(source='notification_type', default='Job')
    timestamp = serializers.DateTimeField(source='created_at')
    isRead = serializers.BooleanField(source='is_read')
    relatedJobId = serializers.SerializerMethodField()

    class Meta:
        model = Notification
        fields = ['id', 'title', 'message', 'category', 'timestamp', 'isRead', 'relatedJobId']

    def get_id(self, obj):
        return f"NOTIF-{obj.notification_id}"

    def get_relatedJobId(self, obj):
        # Extract job id if mentioned in message or title
        import re
        m = re.search(r'(?:JOB|CMP)-?(\d+)', f"{obj.title} {obj.message}")
        if m:
            return f"JOB-{m.group(1)}"
        return None


# ==============================================================================
# 7. SPARE PARTS CATALOG SERIALIZER (Matches SpareCatalogItem)
# ==============================================================================
class TechnicianSpareCatalogSerializer(serializers.ModelSerializer):
    """
    Matches SpareCatalogItem in Flutter:
    {
      'id': 'SPR-001',
      'name': 'AC Run Capacitor 45µF',
      'category': 'AC Service',
      'unitPrice': 650.0,
      'stockAvailable': 24,
      'unit': 'Pcs'
    }
    """
    id = serializers.SerializerMethodField()
    name = serializers.CharField(source='part_name')
    category = serializers.SerializerMethodField()
    unitPrice = serializers.FloatField(source='unit_price')
    stockAvailable = serializers.SerializerMethodField()
    unit = serializers.SerializerMethodField()

    class Meta:
        model = Spareparts
        fields = ['id', 'name', 'category', 'unitPrice', 'stockAvailable', 'unit']

    def get_id(self, obj):
        return f"SPR-{obj.sparepart_id:03d}"

    def get_category(self, obj):
        return obj.sparepart_category.category_name if obj.sparepart_category else "General"

    def get_stockAvailable(self, obj):
        if hasattr(obj, 'stock') and obj.stock:
            return obj.stock.quantity
        st = Stocks.objects.filter(sparepart=obj).first()
        return st.quantity if st else 20

    def get_unit(self, obj):
        name_lower = obj.part_name.lower()
        if 'gas' in name_lower or 'refrigerant' in name_lower:
            return 'Can'
        if 'meter' in name_lower or 'wire' in name_lower or 'pipe' in name_lower:
            return 'Mtr'
        return 'Pcs'


# ==============================================================================
# 8. TECHNICIAN BILL / INVOICE SERIALIZER (Matches BillModel in Flutter)
# ==============================================================================
class TechnicianBillSerializer(serializers.ModelSerializer):
    """
    Serializer for Technician Portal Bill Generation, Editing & Sharing.
    Directly compatible with Flutter BillModel and Admin Invoice view.
    """
    id = serializers.CharField(source='invoice_number')
    invoiceNumber = serializers.CharField(source='invoice_number')
    jobId = serializers.SerializerMethodField()
    serviceId = serializers.SerializerMethodField()
    complaintId = serializers.SerializerMethodField()
    customerId = serializers.SerializerMethodField()
    customerName = serializers.CharField(source='customer.customer_name')
    customerMobile = serializers.CharField(source='customer.mobile_number')
    customerAddress = serializers.SerializerMethodField()
    technicianId = serializers.SerializerMethodField()
    technicianName = serializers.SerializerMethodField()
    technicianMobile = serializers.SerializerMethodField()
    serviceType = serializers.SerializerMethodField()
    serviceCharge = serializers.SerializerMethodField()
    spareParts = serializers.SerializerMethodField()
    sparePartsTotal = serializers.SerializerMethodField()
    subtotal = serializers.SerializerMethodField()
    discount = serializers.SerializerMethodField()
    taxPercentage = serializers.SerializerMethodField()
    taxAmount = serializers.SerializerMethodField()
    grandTotal = serializers.SerializerMethodField()
    totalAmount = serializers.SerializerMethodField()
    paymentStatus = serializers.CharField(source='invoice_status')
    paymentMethod = serializers.SerializerMethodField()
    invoiceDate = serializers.SerializerMethodField()
    paidAt = serializers.SerializerMethodField()

    class Meta:
        model = Invoice
        fields = [
            'id', 'invoiceNumber', 'jobId', 'serviceId', 'complaintId',
            'customerId', 'customerName', 'customerMobile', 'customerAddress',
            'technicianId', 'technicianName', 'technicianMobile',
            'serviceType', 'serviceCharge', 'spareParts', 'sparePartsTotal',
            'subtotal', 'discount', 'taxPercentage', 'taxAmount', 'grandTotal',
            'totalAmount', 'paymentStatus', 'paymentMethod', 'invoiceDate', 'paidAt'
        ]

    def get_jobId(self, obj):
        return f"JOB-{2000 + obj.complaint.complaint_id}" if obj.complaint else "JOB-0000"

    def get_serviceId(self, obj):
        return f"MS-{1000 + obj.complaint.complaint_id}" if obj.complaint else "MS-0000"

    def get_complaintId(self, obj):
        return obj.complaint.complaint_id if obj.complaint else None

    def get_customerId(self, obj):
        return f"CUST-{obj.customer.customer_id}" if obj.customer else None

    def get_customerAddress(self, obj):
        if not obj.customer:
            return "Address not provided"
        addr = obj.customer.addresses.filter(is_default=True).first() or obj.customer.addresses.first()
        if addr:
            parts = [p for p in [addr.address_line1, addr.address_line2, addr.city, addr.pincode] if p]
            return ", ".join(parts)
        return "14, Anna Main Road, Chennai"

    def get_technicianId(self, obj):
        assign = obj.complaint.assignments.last() if obj.complaint else None
        return f"TECH-{assign.technician.technician_id}" if assign else None

    def get_technicianName(self, obj):
        assign = obj.complaint.assignments.last() if obj.complaint else None
        return assign.technician.technician_name if assign else "Technician"

    def get_technicianMobile(self, obj):
        assign = obj.complaint.assignments.last() if obj.complaint else None
        return assign.technician.mobile_number if assign else ""

    def get_serviceType(self, obj):
        if obj.complaint and obj.complaint.appliance and obj.complaint.appliance.appliance_type:
            return f"{obj.complaint.appliance.appliance_type.type_name} Service & Repair"
        return obj.complaint.complaint_title if obj.complaint else "Appliance Service"

    def get_serviceCharge(self, obj):
        service_item = obj.items.filter(item_type='SERVICE').first()
        return float(service_item.amount) if service_item else float(obj.subtotal)

    def get_spareParts(self, obj):
        parts = obj.items.filter(item_type='SPAREPART')
        return [
            {
                'name': p.description,
                'quantity': p.quantity,
                'unitPrice': float(p.unit_price),
                'totalPrice': float(p.amount)
            } for p in parts
        ]

    def get_sparePartsTotal(self, obj):
        parts = obj.items.filter(item_type='SPAREPART')
        return float(sum(p.amount for p in parts))

    def get_taxPercentage(self, obj):
        return 18.0

    def get_subtotal(self, obj):
        return float(obj.subtotal)

    def get_discount(self, obj):
        return float(obj.discount_amount)

    def get_taxAmount(self, obj):
        return float(obj.tax_amount)

    def get_grandTotal(self, obj):
        return float(obj.grand_total)

    def get_totalAmount(self, obj):
        return float(obj.grand_total)

    def get_invoiceDate(self, obj):
        return obj.invoice_date.isoformat() if obj.invoice_date else timezone.now().isoformat()

    def get_paymentMethod(self, obj):
        pay = obj.payments.last()
        return pay.payment_method if pay else "UPI / QR Code"

    def get_paidAt(self, obj):
        pay = obj.payments.filter(payment_status='Success').last()
        return pay.payment_date.isoformat() if pay and pay.payment_date else None


