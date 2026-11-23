from decimal import Decimal
# pyrefly: ignore[missing-import, untyped-import]
from django.db import models
# pyrefly: ignore[missing-import, untyped-import]
from django.utils import timezone


# ==============================================================================
# 1. ROLES & AUTHENTICATION
# ==============================================================================

class Role(models.Model):
    role_id = models.AutoField(primary_key=True)
    role_name = models.CharField(max_length=50, unique=True)
    description = models.CharField(max_length=255, blank=True, null=True)

    class Meta:
        db_table = 'Roles'
        verbose_name = 'Role'
        verbose_name_plural = 'Roles'

    def __str__(self):
        return self.role_name


class UserLogin(models.Model):
    user_id = models.AutoField(primary_key=True)
    username = models.CharField(max_length=100, unique=True)
    password_hash = models.CharField(max_length=255)
    role = models.ForeignKey(Role, on_delete=models.RESTRICT, db_column='role_id', related_name='users')
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)

    @property
    def id(self):
        return self.user_id

    @property
    def is_authenticated(self):
        return True

    class Meta:
        db_table = 'User_Login'
        verbose_name = 'User Login'
        verbose_name_plural = 'User Logins'

    def __str__(self):
        return f"{self.username} ({self.role.role_name})"


class AdminBasicInfo(models.Model):
    admin_id = models.AutoField(primary_key=True)
    user = models.OneToOneField(UserLogin, on_delete=models.CASCADE, db_column='user_id', related_name='admin_info')
    admin_name = models.CharField(max_length=120)
    mobile_number = models.CharField(max_length=20, blank=True, null=True)
    email = models.CharField(max_length=120, blank=True, null=True)

    class Meta:
        db_table = 'Admin_BasicInfo'
        verbose_name = 'Admin Info'
        verbose_name_plural = 'Admin Info'

    def __str__(self):
        return self.admin_name


# ==============================================================================
# 2. CUSTOMERS
# ==============================================================================

class CustomerBasicInfo(models.Model):
    customer_id = models.AutoField(primary_key=True)
    user = models.OneToOneField(UserLogin, on_delete=models.CASCADE, db_column='user_id', related_name='customer_info')
    customer_name = models.CharField(max_length=120)
    mobile_number = models.CharField(max_length=20)
    email = models.CharField(max_length=120, blank=True, null=True)
    date_of_birth = models.DateField(blank=True, null=True)
    gender = models.CharField(max_length=20, blank=True, null=True)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'Customer_BasicInfo'
        verbose_name = 'Customer Basic Info'
        verbose_name_plural = 'Customer Basic Info'

    def __str__(self):
        return f"{self.customer_name} ({self.mobile_number})"


class CustomerProfile(models.Model):
    profile_id = models.AutoField(primary_key=True)
    customer = models.OneToOneField(CustomerBasicInfo, on_delete=models.CASCADE, db_column='customer_id', related_name='profile')
    alternate_mobile = models.CharField(max_length=20, blank=True, null=True)
    occupation = models.CharField(max_length=100, blank=True, null=True)
    profile_photo = models.CharField(max_length=255, blank=True, null=True)
    notes = models.TextField(blank=True, null=True)

    class Meta:
        db_table = 'Customer_Profile'
        verbose_name = 'Customer Profile'
        verbose_name_plural = 'Customer Profiles'

    def __str__(self):
        return f"Profile of {self.customer.customer_name}"


class CustomerAddress(models.Model):
    address_id = models.AutoField(primary_key=True)
    customer = models.ForeignKey(CustomerBasicInfo, on_delete=models.CASCADE, db_column='customer_id', related_name='addresses')
    address_type = models.CharField(max_length=30, default='Home')
    address_line1 = models.CharField(max_length=200)
    address_line2 = models.CharField(max_length=200, blank=True, null=True)
    city = models.CharField(max_length=100)
    state = models.CharField(max_length=100, blank=True, null=True)
    pincode = models.CharField(max_length=10, blank=True, null=True)
    is_default = models.BooleanField(default=False)

    class Meta:
        db_table = 'Customer_Address'
        verbose_name = 'Customer Address'
        verbose_name_plural = 'Customer Addresses'

    def __str__(self):
        return f"{self.address_line1}, {self.city}"


# ==============================================================================
# 3. TECHNICIANS
# ==============================================================================

class TechnicianBasicInfo(models.Model):
    technician_id = models.AutoField(primary_key=True)
    user = models.OneToOneField(UserLogin, on_delete=models.CASCADE, db_column='user_id', related_name='technician_info')
    technician_name = models.CharField(max_length=120)
    mobile_number = models.CharField(max_length=20)
    email = models.CharField(max_length=120, blank=True, null=True)
    joining_date = models.DateField(blank=True, null=True)
    qualification = models.CharField(max_length=150, blank=True, null=True)
    status = models.CharField(max_length=30, default='Active')

    class Meta:
        db_table = 'Technician_BasicInfo'
        verbose_name = 'Technician Basic Info'
        verbose_name_plural = 'Technician Basic Info'

    def __str__(self):
        return f"{self.technician_name} ({self.status})"


class TechnicianAttendance(models.Model):
    attendance_id = models.AutoField(primary_key=True)
    technician = models.ForeignKey(TechnicianBasicInfo, on_delete=models.CASCADE, db_column='technician_id', related_name='attendances')
    attendance_date = models.DateField()
    check_in = models.TimeField(blank=True, null=True)
    check_out = models.TimeField(blank=True, null=True)
    status = models.CharField(max_length=30, default='Present')
    remarks = models.CharField(max_length=255, blank=True, null=True)

    class Meta:
        db_table = 'Technician_Attendance'
        unique_together = (('technician', 'attendance_date'),)
        verbose_name = 'Technician Attendance'
        verbose_name_plural = 'Technician Attendances'

    def __str__(self):
        return f"{self.technician.technician_name} - {self.attendance_date} ({self.status})"


class TechnicianSalary(models.Model):
    salary_id = models.AutoField(primary_key=True)
    technician = models.ForeignKey(TechnicianBasicInfo, on_delete=models.CASCADE, db_column='technician_id', related_name='salaries')
    salary_month = models.DateField()
    basic_salary = models.DecimalField(max_digits=12, decimal_places=2)
    allowance = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))
    deduction = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))
    net_salary = models.GeneratedField(
        expression=models.F('basic_salary') + models.F('allowance') - models.F('deduction'),
        output_field=models.DecimalField(max_digits=12, decimal_places=2),
        db_persist=True,
    )
    paid_date = models.DateField(blank=True, null=True)
    payment_status = models.CharField(max_length=30, default='Pending')

    class Meta:
        db_table = 'Technician_Salary'
        unique_together = (('technician', 'salary_month'),)
        verbose_name = 'Technician Salary'
        verbose_name_plural = 'Technician Salaries'

    def __str__(self):
        return f"{self.technician.technician_name} - {self.salary_month}: {self.net_salary}"


class TechnicianSkills(models.Model):
    skill_id = models.AutoField(primary_key=True)
    technician = models.ForeignKey(TechnicianBasicInfo, on_delete=models.CASCADE, db_column='technician_id', related_name='skills')
    skill_name = models.CharField(max_length=120)
    skill_level = models.CharField(max_length=30, default='Intermediate')
    years_experience = models.DecimalField(max_digits=4, decimal_places=1, default=Decimal('0.0'))

    class Meta:
        db_table = 'Technician_Skills'
        verbose_name = 'Technician Skill'
        verbose_name_plural = 'Technician Skills'

    def __str__(self):
        return f"{self.technician.technician_name} - {self.skill_name}"


class TechnicianLeave(models.Model):
    leave_id = models.AutoField(primary_key=True)
    technician = models.ForeignKey(TechnicianBasicInfo, on_delete=models.CASCADE, db_column='technician_id', related_name='leaves')
    from_date = models.DateField()
    to_date = models.DateField()
    leave_type = models.CharField(max_length=50)
    reason = models.CharField(max_length=255, blank=True, null=True)
    status = models.CharField(max_length=30, default='Pending')
    approved_by = models.ForeignKey(UserLogin, on_delete=models.SET_NULL, db_column='approved_by', blank=True, null=True, related_name='approved_leaves')

    class Meta:
        db_table = 'Technician_Leave'
        verbose_name = 'Technician Leave'
        verbose_name_plural = 'Technician Leaves'

    def __str__(self):
        return f"{self.technician.technician_name} ({self.from_date} to {self.to_date})"


# ==============================================================================
# 4. APPLIANCES & MASTER DATA
# ==============================================================================

class ApplianceType(models.Model):
    appliance_type_id = models.AutoField(primary_key=True)
    type_name = models.CharField(max_length=100, unique=True)
    description = models.CharField(max_length=255, blank=True, null=True)

    class Meta:
        db_table = 'Appliance_Type'
        verbose_name = 'Appliance Type'
        verbose_name_plural = 'Appliance Types'

    def __str__(self):
        return self.type_name


class Brand(models.Model):
    brand_id = models.AutoField(primary_key=True)
    brand_name = models.CharField(max_length=100, unique=True)

    class Meta:
        db_table = 'Brand'
        verbose_name = 'Brand'
        verbose_name_plural = 'Brands'

    def __str__(self):
        return self.brand_name


class Model(models.Model):
    model_id = models.AutoField(primary_key=True)
    brand = models.ForeignKey(Brand, on_delete=models.CASCADE, db_column='brand_id', related_name='models')
    model_name = models.CharField(max_length=100)
    model_number = models.CharField(max_length=100, blank=True, null=True)

    class Meta:
        db_table = 'Model'
        unique_together = (('brand', 'model_name'),)
        verbose_name = 'Model'
        verbose_name_plural = 'Models'

    def __str__(self):
        return f"{self.brand.brand_name} {self.model_name}"


class Appliance(models.Model):
    appliance_id = models.AutoField(primary_key=True)
    customer = models.ForeignKey(CustomerBasicInfo, on_delete=models.CASCADE, db_column='customer_id', related_name='appliances')
    appliance_type = models.ForeignKey(ApplianceType, on_delete=models.RESTRICT, db_column='appliance_type_id', related_name='appliances')
    brand = models.ForeignKey(Brand, on_delete=models.RESTRICT, db_column='brand_id', related_name='appliances')
    model = models.ForeignKey(Model, on_delete=models.SET_NULL, db_column='model_id', blank=True, null=True, related_name='appliances')
    serial_number = models.CharField(max_length=100, unique=True, blank=True, null=True)
    purchase_date = models.DateField(blank=True, null=True)
    warranty_expiry = models.DateField(blank=True, null=True)
    appliance_status = models.CharField(max_length=30, default='Active')

    class Meta:
        db_table = 'Appliance'
        verbose_name = 'Appliance'
        verbose_name_plural = 'Appliances'

    def __str__(self):
        return f"{self.customer.customer_name}'s {self.brand.brand_name} {self.appliance_type.type_name}"


# ==============================================================================
# 5. COMPLAINTS & SERVICES
# ==============================================================================

class ComplaintCategory(models.Model):
    category_id = models.AutoField(primary_key=True)
    category_name = models.CharField(max_length=100, unique=True)
    description = models.CharField(max_length=255, blank=True, null=True)

    class Meta:
        db_table = 'Complaint_Category'
        verbose_name = 'Complaint Category'
        verbose_name_plural = 'Complaint Categories'

    def __str__(self):
        return self.category_name


class ComplaintStatus(models.Model):
    status_id = models.AutoField(primary_key=True)
    status_name = models.CharField(max_length=50, unique=True)
    description = models.CharField(max_length=255, blank=True, null=True)

    class Meta:
        db_table = 'Complaint_Status'
        verbose_name = 'Complaint Status'
        verbose_name_plural = 'Complaint Statuses'

    def __str__(self):
        return self.status_name


class Complaint(models.Model):
    complaint_id = models.AutoField(primary_key=True)
    customer = models.ForeignKey(CustomerBasicInfo, on_delete=models.CASCADE, db_column='customer_id', related_name='complaints')
    appliance = models.ForeignKey(Appliance, on_delete=models.CASCADE, db_column='appliance_id', related_name='complaints')
    category = models.ForeignKey(ComplaintCategory, on_delete=models.RESTRICT, db_column='category_id', related_name='complaints')
    status = models.ForeignKey(ComplaintStatus, on_delete=models.RESTRICT, db_column='status_id', related_name='complaints')
    complaint_title = models.CharField(max_length=200)
    complaint_description = models.TextField(blank=True, null=True)
    complaint_date = models.DateTimeField(auto_now_add=True)
    priority = models.CharField(max_length=20, default='Normal')

    class Meta:
        db_table = 'Complaints'
        verbose_name = 'Complaint'
        verbose_name_plural = 'Complaints'

    def __str__(self):
        return f"CMP-{self.complaint_id}: {self.complaint_title} ({self.status.status_name})"


class ComplaintAssignment(models.Model):
    assignment_id = models.AutoField(primary_key=True)
    complaint = models.ForeignKey(Complaint, on_delete=models.CASCADE, db_column='complaint_id', related_name='assignments')
    technician = models.ForeignKey(TechnicianBasicInfo, on_delete=models.CASCADE, db_column='technician_id', related_name='assignments')
    assigned_at = models.DateTimeField(auto_now_add=True)
    assignment_status = models.CharField(max_length=30, default='Assigned')
    remarks = models.CharField(max_length=255, blank=True, null=True)

    class Meta:
        db_table = 'Complaint_Assignment'
        verbose_name = 'Complaint Assignment'
        verbose_name_plural = 'Complaint Assignments'

    def __str__(self):
        return f"CMP-{self.complaint_id} -> {self.technician.technician_name}"


class TechnicianVisit(models.Model):
    visit_id = models.AutoField(primary_key=True)
    complaint = models.ForeignKey(Complaint, on_delete=models.CASCADE, db_column='complaint_id', related_name='visits')
    technician = models.ForeignKey(TechnicianBasicInfo, on_delete=models.CASCADE, db_column='technician_id', related_name='visits')
    visit_date = models.DateTimeField(auto_now_add=True)
    arrival_time = models.TimeField(blank=True, null=True)
    departure_time = models.TimeField(blank=True, null=True)
    work_started_at = models.DateTimeField(blank=True, null=True)
    work_completed_at = models.DateTimeField(blank=True, null=True)
    visit_status = models.CharField(max_length=30, default='Completed')
    diagnosis = models.TextField(blank=True, null=True)
    customer_notes = models.TextField(blank=True, null=True)

    class Meta:
        db_table = 'Technician_Visit'
        verbose_name = 'Technician Visit'
        verbose_name_plural = 'Technician Visits'

    def __str__(self):
        return f"Visit #{self.visit_id} for CMP-{self.complaint_id}"


class ServiceMaster(models.Model):
    service_id = models.AutoField(primary_key=True)
    service_name = models.CharField(max_length=150, unique=True)
    description = models.CharField(max_length=255, blank=True, null=True)
    base_charge = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))
    estimated_minutes = models.IntegerField(default=60)
    is_active = models.BooleanField(default=True)

    class Meta:
        db_table = 'Service_Master'
        verbose_name = 'Service Master'
        verbose_name_plural = 'Service Masters'

    def __str__(self):
        return f"{self.service_name} (Rs.{self.base_charge})"


class ServicePerformed(models.Model):
    service_performed_id = models.AutoField(primary_key=True)
    complaint = models.ForeignKey(Complaint, on_delete=models.CASCADE, db_column='complaint_id', related_name='performed_services')
    visit = models.ForeignKey(TechnicianVisit, on_delete=models.SET_NULL, db_column='visit_id', blank=True, null=True, related_name='performed_services')
    service = models.ForeignKey(ServiceMaster, on_delete=models.RESTRICT, db_column='service_id', related_name='performed_services')
    quantity = models.IntegerField(default=1)
    unit_charge = models.DecimalField(max_digits=12, decimal_places=2)
    service_date = models.DateTimeField(auto_now_add=True)
    remarks = models.CharField(max_length=255, blank=True, null=True)

    class Meta:
        db_table = 'Service_Performed'
        verbose_name = 'Service Performed'
        verbose_name_plural = 'Services Performed'

    def __str__(self):
        return f"{self.service.service_name} x {self.quantity} for CMP-{self.complaint_id}"


class ServiceHistory(models.Model):
    history_id = models.AutoField(primary_key=True)
    appliance = models.ForeignKey(Appliance, on_delete=models.CASCADE, db_column='appliance_id', related_name='service_histories')
    complaint = models.ForeignKey(Complaint, on_delete=models.SET_NULL, db_column='complaint_id', blank=True, null=True, related_name='service_histories')
    service_date = models.DateField()
    service_summary = models.TextField(blank=True, null=True)
    total_amount = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))

    class Meta:
        db_table = 'Service_History'
        verbose_name = 'Service History'
        verbose_name_plural = 'Service Histories'

    def __str__(self):
        return f"History #{self.history_id} - Appliance #{self.appliance_id}"


class TechnicianIncentive(models.Model):
    incentive_id = models.AutoField(primary_key=True)
    technician = models.ForeignKey(TechnicianBasicInfo, on_delete=models.CASCADE, db_column='technician_id', related_name='incentives')
    complaint = models.ForeignKey(Complaint, on_delete=models.CASCADE, db_column='complaint_id', blank=True, null=True, related_name='incentives')
    incentive_date = models.DateField()
    amount = models.DecimalField(max_digits=12, decimal_places=2)
    reason = models.CharField(max_length=255, blank=True, null=True)
    payment_status = models.CharField(max_length=30, default='Pending')

    class Meta:
        db_table = 'Technician_Incentive'
        verbose_name = 'Technician Incentive'
        verbose_name_plural = 'Technician Incentives'

    def __str__(self):
        return f"{self.technician.technician_name} - Rs.{self.amount} ({self.reason})"


# ==============================================================================
# 6. SPARE PARTS & INVENTORY
# ==============================================================================

class SparepartCategory(models.Model):
    sparepart_category_id = models.AutoField(primary_key=True)
    category_name = models.CharField(max_length=100, unique=True)
    description = models.CharField(max_length=255, blank=True, null=True)

    class Meta:
        db_table = 'Sparepart_Category'
        verbose_name = 'Sparepart Category'
        verbose_name_plural = 'Sparepart Categories'

    def __str__(self):
        return self.category_name


class Spareparts(models.Model):
    sparepart_id = models.AutoField(primary_key=True)
    sparepart_category = models.ForeignKey(SparepartCategory, on_delete=models.RESTRICT, db_column='sparepart_category_id', related_name='spareparts')
    part_name = models.CharField(max_length=150)
    part_number = models.CharField(max_length=100, unique=True, blank=True, null=True)
    unit_price = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))
    reorder_level = models.IntegerField(default=5)
    is_active = models.BooleanField(default=True)

    class Meta:
        db_table = 'Spareparts'
        verbose_name = 'Sparepart'
        verbose_name_plural = 'Spareparts'

    def __str__(self):
        return f"{self.part_name} ({self.part_number})"


class SparepartUsage(models.Model):
    usage_id = models.AutoField(primary_key=True)
    complaint = models.ForeignKey(Complaint, on_delete=models.CASCADE, db_column='complaint_id', related_name='sparepart_usages')
    technician = models.ForeignKey(TechnicianBasicInfo, on_delete=models.CASCADE, db_column='technician_id', related_name='sparepart_usages')
    sparepart = models.ForeignKey(Spareparts, on_delete=models.RESTRICT, db_column='sparepart_id', related_name='usages')
    quantity = models.IntegerField()
    unit_price = models.DecimalField(max_digits=12, decimal_places=2)
    used_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'Sparepart_Usage'
        verbose_name = 'Sparepart Usage'
        verbose_name_plural = 'Sparepart Usages'

    def __str__(self):
        return f"{self.sparepart.part_name} x {self.quantity} on CMP-{self.complaint_id}"


class Stocks(models.Model):
    stock_id = models.AutoField(primary_key=True)
    sparepart = models.OneToOneField(Spareparts, on_delete=models.CASCADE, db_column='sparepart_id', related_name='stock')
    quantity = models.IntegerField(default=0)
    minimum_quantity = models.IntegerField(default=5)
    last_updated = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'Stocks'
        verbose_name = 'Stock'
        verbose_name_plural = 'Stocks'

    def __str__(self):
        return f"{self.sparepart.part_name}: {self.quantity} in stock"


class StockTransaction(models.Model):
    transaction_id = models.AutoField(primary_key=True)
    stock = models.ForeignKey(Stocks, on_delete=models.CASCADE, db_column='stock_id', related_name='transactions')
    transaction_type = models.CharField(max_length=30)  # 'IN', 'OUT', 'ADJUSTMENT'
    quantity = models.IntegerField()
    reference_type = models.CharField(max_length=50, blank=True, null=True)
    reference_id = models.IntegerField(blank=True, null=True)
    transaction_date = models.DateTimeField(auto_now_add=True)
    remarks = models.CharField(max_length=255, blank=True, null=True)

    class Meta:
        db_table = 'Stock_Transaction'
        verbose_name = 'Stock Transaction'
        verbose_name_plural = 'Stock Transactions'

    def __str__(self):
        return f"{self.transaction_type} {self.quantity} for {self.stock.sparepart.part_name}"


class TechnicianStock(models.Model):
    technician_stock_id = models.AutoField(primary_key=True)
    technician = models.ForeignKey(TechnicianBasicInfo, on_delete=models.CASCADE, db_column='technician_id', related_name='stocks')
    sparepart = models.ForeignKey(Spareparts, on_delete=models.RESTRICT, db_column='sparepart_id', related_name='technician_stocks')
    quantity = models.IntegerField(default=0)
    last_updated = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'Technician_Stock'
        unique_together = (('technician', 'sparepart'),)
        verbose_name = 'Technician Stock'
        verbose_name_plural = 'Technician Stocks'

    def __str__(self):
        return f"{self.technician.technician_name} holds {self.sparepart.part_name} x {self.quantity}"


# ==============================================================================
# 7. PURCHASES & SUPPLIERS
# ==============================================================================

class Supplier(models.Model):
    supplier_id = models.AutoField(primary_key=True)
    supplier_name = models.CharField(max_length=150)
    contact_person = models.CharField(max_length=120, blank=True, null=True)
    mobile_number = models.CharField(max_length=20, blank=True, null=True)
    email = models.CharField(max_length=120, blank=True, null=True)
    address = models.CharField(max_length=255, blank=True, null=True)

    class Meta:
        db_table = 'Supplier'
        verbose_name = 'Supplier'
        verbose_name_plural = 'Suppliers'

    def __str__(self):
        return self.supplier_name


class Purchase(models.Model):
    purchase_id = models.AutoField(primary_key=True)
    supplier = models.ForeignKey(Supplier, on_delete=models.RESTRICT, db_column='supplier_id', related_name='purchases')
    purchase_date = models.DateField()
    invoice_number = models.CharField(max_length=100, blank=True, null=True)
    total_amount = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))
    purchase_status = models.CharField(max_length=30, default='Received')

    class Meta:
        db_table = 'Purchase'
        verbose_name = 'Purchase'
        verbose_name_plural = 'Purchases'

    def __str__(self):
        return f"PO #{self.purchase_id} ({self.supplier.supplier_name})"


class PurchaseDetails(models.Model):
    purchase_detail_id = models.AutoField(primary_key=True)
    purchase = models.ForeignKey(Purchase, on_delete=models.CASCADE, db_column='purchase_id', related_name='details')
    sparepart = models.ForeignKey(Spareparts, on_delete=models.RESTRICT, db_column='sparepart_id', related_name='purchase_details')
    quantity = models.IntegerField()
    unit_price = models.DecimalField(max_digits=12, decimal_places=2)

    class Meta:
        db_table = 'Purchase_Details'
        verbose_name = 'Purchase Detail'
        verbose_name_plural = 'Purchase Details'

    def __str__(self):
        return f"{self.sparepart.part_name} x {self.quantity} in PO #{self.purchase_id}"


# ==============================================================================
# 8. INVOICE, BILLING & PAYMENT
# ==============================================================================

class Invoice(models.Model):
    invoice_id = models.AutoField(primary_key=True)
    complaint = models.OneToOneField(Complaint, on_delete=models.CASCADE, db_column='complaint_id', related_name='invoice')
    customer = models.ForeignKey(CustomerBasicInfo, on_delete=models.CASCADE, db_column='customer_id', related_name='invoices')
    invoice_number = models.CharField(max_length=50, unique=True)
    invoice_date = models.DateTimeField(auto_now_add=True)
    subtotal = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))
    tax_amount = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))
    discount_amount = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))
    grand_total = models.DecimalField(max_digits=12, decimal_places=2, default=Decimal('0.00'))
    invoice_status = models.CharField(max_length=30, default='Unpaid')

    class Meta:
        db_table = 'Invoice'
        verbose_name = 'Invoice'
        verbose_name_plural = 'Invoices'

    def __str__(self):
        return f"{self.invoice_number} - Rs.{self.grand_total} ({self.invoice_status})"


class InvoiceDetails(models.Model):
    invoice_detail_id = models.AutoField(primary_key=True)
    invoice = models.ForeignKey(Invoice, on_delete=models.CASCADE, db_column='invoice_id', related_name='items')
    item_type = models.CharField(max_length=30)  # 'SERVICE' or 'SPAREPART'
    service = models.ForeignKey(ServiceMaster, on_delete=models.SET_NULL, db_column='service_id', blank=True, null=True, related_name='invoice_items')
    sparepart = models.ForeignKey(Spareparts, on_delete=models.SET_NULL, db_column='sparepart_id', blank=True, null=True, related_name='invoice_items')
    description = models.CharField(max_length=255)
    quantity = models.IntegerField(default=1)
    unit_price = models.DecimalField(max_digits=12, decimal_places=2)
    amount = models.DecimalField(max_digits=12, decimal_places=2)

    class Meta:
        db_table = 'Invoice_Details'
        verbose_name = 'Invoice Detail'
        verbose_name_plural = 'Invoice Details'

    def __str__(self):
        return f"{self.description} - Rs.{self.amount}"


class Payment(models.Model):
    payment_id = models.AutoField(primary_key=True)
    invoice = models.ForeignKey(Invoice, on_delete=models.CASCADE, db_column='invoice_id', related_name='payments')
    payment_date = models.DateTimeField(auto_now_add=True)
    amount = models.DecimalField(max_digits=12, decimal_places=2)
    payment_method = models.CharField(max_length=30)  # 'UPI', 'Cash', 'Card', etc.
    transaction_reference = models.CharField(max_length=100, blank=True, null=True)
    payment_status = models.CharField(max_length=30, default='Success')

    class Meta:
        db_table = 'Payment'
        verbose_name = 'Payment'
        verbose_name_plural = 'Payments'

    def __str__(self):
        return f"Pay #{self.payment_id} for {self.invoice.invoice_number}: Rs.{self.amount}"


# ==============================================================================
# 9. FEEDBACK, WARRANTY & AMC
# ==============================================================================

class CustomerFeedback(models.Model):
    feedback_id = models.AutoField(primary_key=True)
    customer = models.ForeignKey(CustomerBasicInfo, on_delete=models.CASCADE, db_column='customer_id', related_name='feedbacks')
    complaint = models.ForeignKey(Complaint, on_delete=models.CASCADE, db_column='complaint_id', related_name='feedbacks')
    rating = models.IntegerField()  # 1 to 5
    comments = models.TextField(blank=True, null=True)
    feedback_date = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'Customer_Feedback'
        verbose_name = 'Customer Feedback'
        verbose_name_plural = 'Customer Feedbacks'

    def __str__(self):
        return f"{self.rating}★ from {self.customer.customer_name}"


class Warranty(models.Model):
    warranty_id = models.AutoField(primary_key=True)
    appliance = models.ForeignKey(Appliance, on_delete=models.CASCADE, db_column='appliance_id', related_name='warranties')
    warranty_start = models.DateField()
    warranty_end = models.DateField()
    warranty_provider = models.CharField(max_length=150, blank=True, null=True)
    terms = models.TextField(blank=True, null=True)

    class Meta:
        db_table = 'Warranty'
        verbose_name = 'Warranty'
        verbose_name_plural = 'Warranties'

    def __str__(self):
        return f"Warranty #{self.warranty_id} ({self.warranty_start} to {self.warranty_end})"


class WarrantyClaim(models.Model):
    claim_id = models.AutoField(primary_key=True)
    warranty = models.ForeignKey(Warranty, on_delete=models.CASCADE, db_column='warranty_id', related_name='claims')
    complaint = models.ForeignKey(Complaint, on_delete=models.CASCADE, db_column='complaint_id', related_name='warranty_claims')
    claim_date = models.DateField()
    claim_status = models.CharField(max_length=30, default='Submitted')
    approval_date = models.DateField(blank=True, null=True)
    remarks = models.TextField(blank=True, null=True)

    class Meta:
        db_table = 'Warranty_Claim'
        verbose_name = 'Warranty Claim'
        verbose_name_plural = 'Warranty Claims'

    def __str__(self):
        return f"Claim #{self.claim_id} ({self.claim_status})"


class AMC(models.Model):
    amc_id = models.AutoField(primary_key=True)
    customer = models.ForeignKey(CustomerBasicInfo, on_delete=models.CASCADE, db_column='customer_id', related_name='amcs')
    appliance = models.ForeignKey(Appliance, on_delete=models.CASCADE, db_column='appliance_id', related_name='amcs')
    start_date = models.DateField()
    end_date = models.DateField()
    plan_name = models.CharField(max_length=100)
    amount = models.DecimalField(max_digits=12, decimal_places=2)
    status = models.CharField(max_length=30, default='Active')

    class Meta:
        db_table = 'AMC'
        verbose_name = 'AMC Contract'
        verbose_name_plural = 'AMC Contracts'

    def __str__(self):
        return f"{self.plan_name} - {self.customer.customer_name}"


class AMCService(models.Model):
    amc_service_id = models.AutoField(primary_key=True)
    amc = models.ForeignKey(AMC, on_delete=models.CASCADE, db_column='amc_id', related_name='services')
    service_date = models.DateField()
    technician = models.ForeignKey(TechnicianBasicInfo, on_delete=models.SET_NULL, db_column='technician_id', blank=True, null=True, related_name='amc_services')
    service_notes = models.TextField(blank=True, null=True)
    status = models.CharField(max_length=30, default='Completed')

    class Meta:
        db_table = 'AMC_Service'
        verbose_name = 'AMC Service'
        verbose_name_plural = 'AMC Services'

    def __str__(self):
        return f"AMC Service #{self.amc_service_id} ({self.service_date})"


# ==============================================================================
# 10. NOTIFICATIONS & AUDIT LOGS
# ==============================================================================

class Notification(models.Model):
    notification_id = models.AutoField(primary_key=True)
    user = models.ForeignKey(UserLogin, on_delete=models.CASCADE, db_column='user_id', related_name='notifications')
    title = models.CharField(max_length=200)
    message = models.TextField()
    notification_type = models.CharField(max_length=50, blank=True, null=True)  # 'Service', 'Booking', 'Complaint', etc.
    is_read = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        db_table = 'Notification'
        verbose_name = 'Notification'
        verbose_name_plural = 'Notifications'

    def __str__(self):
        return f"{self.title} to User #{self.user_id}"


class NotificationLog(models.Model):
    notification_log_id = models.AutoField(primary_key=True)
    notification = models.ForeignKey(Notification, on_delete=models.CASCADE, db_column='notification_id', related_name='logs')
    sent_at = models.DateTimeField(auto_now_add=True)
    delivery_method = models.CharField(max_length=30)  # 'APP', 'SMS', 'EMAIL'
    delivery_status = models.CharField(max_length=30, default='Sent')

    class Meta:
        db_table = 'Notification_Log'
        verbose_name = 'Notification Log'
        verbose_name_plural = 'Notification Logs'

    def __str__(self):
        return f"Log #{self.notification_log_id} - {self.delivery_method}: {self.delivery_status}"


class AuditLog(models.Model):
    audit_id = models.BigAutoField(primary_key=True)
    user = models.ForeignKey(UserLogin, on_delete=models.SET_NULL, db_column='user_id', blank=True, null=True, related_name='audit_logs')
    table_name = models.CharField(max_length=100)
    record_id = models.IntegerField(blank=True, null=True)
    action_type = models.CharField(max_length=30)  # 'INSERT', 'UPDATE', 'DELETE'
    old_data = models.JSONField(blank=True, null=True)
    new_data = models.JSONField(blank=True, null=True)
    action_time = models.DateTimeField(auto_now_add=True)
    ip_address = models.CharField(max_length=45, blank=True, null=True)

    class Meta:
        db_table = 'Audit_Log'
        verbose_name = 'Audit Log'
        verbose_name_plural = 'Audit Logs'

    def __str__(self):
        return f"{self.action_type} on {self.table_name} #{self.record_id}"


class FCMDeviceToken(models.Model):
    token_id = models.AutoField(primary_key=True)
    user = models.ForeignKey(UserLogin, on_delete=models.CASCADE, db_column='user_id', null=True, blank=True, related_name='fcm_tokens')
    fcm_token = models.CharField(max_length=255, unique=True)
    device_type = models.CharField(max_length=50, default='Android')  # 'Android', 'iOS', 'Web', 'Windows'
    app_role = models.CharField(max_length=50, default='Admin')      # 'Admin', 'Technician', 'Customer'
    is_active = models.BooleanField(default=True)
    created_at = models.DateTimeField(auto_now_add=True)
    updated_at = models.DateTimeField(auto_now=True)

    class Meta:
        db_table = 'FCM_DeviceToken'
        verbose_name = 'FCM Device Token'
        verbose_name_plural = 'FCM Device Tokens'

    def __str__(self):
        user_str = self.user.username if self.user else "Anonymous"
        # pyrefly: ignore[bad-index]
        return f"{self.app_role} Token ({self.device_type}) - {user_str}: {self.fcm_token[:25]}..."


class EmailOTP(models.Model):
    otp_id = models.AutoField(primary_key=True)
    email = models.EmailField(max_length=150, db_index=True)
    otp_code = models.CharField(max_length=8)
    purpose = models.CharField(max_length=50, default='PASSWORD_RESET')  # 'PASSWORD_RESET', 'LOGIN_OTP', 'VERIFY_EMAIL'
    is_verified = models.BooleanField(default=False)
    attempts = models.PositiveIntegerField(default=0)
    created_at = models.DateTimeField(auto_now_add=True)
    expires_at = models.DateTimeField()

    class Meta:
        db_table = 'Email_OTP'
        verbose_name = 'Email OTP'
        verbose_name_plural = 'Email OTPs'
        ordering = ['-created_at']

    def is_valid(self):
        return not self.is_verified and timezone.now() <= self.expires_at and self.attempts < 5

    def __str__(self):
        return f"OTP for {self.email} ({self.purpose}) - Verified: {self.is_verified}"


class ServiceOTP(models.Model):
    otp_id = models.AutoField(primary_key=True)
    complaint = models.ForeignKey(Complaint, on_delete=models.CASCADE, db_column='complaint_id', related_name='service_otps')
    technician = models.ForeignKey(TechnicianBasicInfo, on_delete=models.CASCADE, db_column='technician_id', null=True, blank=True, related_name='service_otps')
    customer = models.ForeignKey(CustomerBasicInfo, on_delete=models.CASCADE, db_column='customer_id', null=True, blank=True, related_name='service_otps')
    otp_code = models.CharField(max_length=8)
    is_verified = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)
    expires_at = models.DateTimeField()
    verified_at = models.DateTimeField(null=True, blank=True)

    class Meta:
        db_table = 'Service_OTP'
        verbose_name = 'Service OTP'
        verbose_name_plural = 'Service OTPs'
        ordering = ['-created_at']

    def is_valid(self):
        return not self.is_verified and timezone.now() <= self.expires_at

    def __str__(self):
        return f"OTP {self.otp_code} for CMP-{self.complaint_id} (Verified: {self.is_verified})"


