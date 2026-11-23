# pyrefly: ignore [missing-import]
from django.contrib import admin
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
    Notification, NotificationLog, AuditLog, FCMDeviceToken
)

@admin.register(Role)
class RoleAdmin(admin.ModelAdmin):
    list_display = ('role_id', 'role_name', 'description')
    search_fields = ('role_name',)

@admin.register(UserLogin)
class UserLoginAdmin(admin.ModelAdmin):
    list_display = ('user_id', 'username', 'role', 'is_active', 'created_at')
    list_filter = ('role', 'is_active')
    search_fields = ('username',)

@admin.register(AdminBasicInfo)
class AdminBasicInfoAdmin(admin.ModelAdmin):
    list_display = ('admin_id', 'admin_name', 'mobile_number', 'email', 'user')
    search_fields = ('admin_name', 'mobile_number', 'email')

@admin.register(CustomerBasicInfo)
class CustomerBasicInfoAdmin(admin.ModelAdmin):
    list_display = ('customer_id', 'customer_name', 'mobile_number', 'email', 'created_at')
    search_fields = ('customer_name', 'mobile_number', 'email')

@admin.register(CustomerProfile)
class CustomerProfileAdmin(admin.ModelAdmin):
    list_display = ('profile_id', 'customer', 'alternate_mobile', 'occupation')

@admin.register(CustomerAddress)
class CustomerAddressAdmin(admin.ModelAdmin):
    list_display = ('address_id', 'customer', 'address_type', 'city', 'state', 'pincode', 'is_default')
    list_filter = ('city', 'address_type', 'is_default')

@admin.register(TechnicianBasicInfo)
class TechnicianBasicInfoAdmin(admin.ModelAdmin):
    list_display = ('technician_id', 'technician_name', 'mobile_number', 'email', 'status', 'joining_date')
    list_filter = ('status',)
    search_fields = ('technician_name', 'mobile_number')

@admin.register(TechnicianAttendance)
class TechnicianAttendanceAdmin(admin.ModelAdmin):
    list_display = ('attendance_id', 'technician', 'attendance_date', 'check_in', 'check_out', 'status')
    list_filter = ('status', 'attendance_date')

@admin.register(TechnicianSalary)
class TechnicianSalaryAdmin(admin.ModelAdmin):
    list_display = ('salary_id', 'technician', 'salary_month', 'basic_salary', 'net_salary', 'payment_status')
    list_filter = ('payment_status', 'salary_month')

@admin.register(TechnicianSkills)
class TechnicianSkillsAdmin(admin.ModelAdmin):
    list_display = ('skill_id', 'technician', 'skill_name', 'skill_level', 'years_experience')

@admin.register(TechnicianLeave)
class TechnicianLeaveAdmin(admin.ModelAdmin):
    list_display = ('leave_id', 'technician', 'from_date', 'to_date', 'leave_type', 'status')
    list_filter = ('status', 'leave_type')

@admin.register(ApplianceType)
class ApplianceTypeAdmin(admin.ModelAdmin):
    list_display = ('appliance_type_id', 'type_name', 'description')

@admin.register(Brand)
class BrandAdmin(admin.ModelAdmin):
    list_display = ('brand_id', 'brand_name')
    search_fields = ('brand_name',)

@admin.register(Model)
class ModelAdmin(admin.ModelAdmin):
    list_display = ('model_id', 'brand', 'model_name', 'model_number')
    list_filter = ('brand',)
    search_fields = ('model_name', 'model_number')

@admin.register(Appliance)
class ApplianceAdmin(admin.ModelAdmin):
    list_display = ('appliance_id', 'customer', 'appliance_type', 'brand', 'model', 'serial_number', 'appliance_status')
    list_filter = ('appliance_type', 'brand', 'appliance_status')
    search_fields = ('serial_number', 'customer__customer_name')

@admin.register(ComplaintCategory)
class ComplaintCategoryAdmin(admin.ModelAdmin):
    list_display = ('category_id', 'category_name', 'description')

@admin.register(ComplaintStatus)
class ComplaintStatusAdmin(admin.ModelAdmin):
    list_display = ('status_id', 'status_name', 'description')

@admin.register(Complaint)
class ComplaintAdmin(admin.ModelAdmin):
    list_display = ('complaint_id', 'complaint_title', 'customer', 'appliance', 'category', 'status', 'priority', 'complaint_date')
    list_filter = ('status', 'priority', 'category')
    search_fields = ('complaint_title', 'customer__customer_name', 'complaint_description')

@admin.register(ComplaintAssignment)
class ComplaintAssignmentAdmin(admin.ModelAdmin):
    list_display = ('assignment_id', 'complaint', 'technician', 'assigned_at', 'assignment_status')
    list_filter = ('assignment_status',)

@admin.register(TechnicianVisit)
class TechnicianVisitAdmin(admin.ModelAdmin):
    list_display = ('visit_id', 'complaint', 'technician', 'visit_date', 'visit_status')
    list_filter = ('visit_status',)

@admin.register(ServiceMaster)
class ServiceMasterAdmin(admin.ModelAdmin):
    list_display = ('service_id', 'service_name', 'base_charge', 'estimated_minutes', 'is_active')
    list_filter = ('is_active',)

@admin.register(ServicePerformed)
class ServicePerformedAdmin(admin.ModelAdmin):
    list_display = ('service_performed_id', 'complaint', 'service', 'quantity', 'unit_charge', 'service_date')

@admin.register(ServiceHistory)
class ServiceHistoryAdmin(admin.ModelAdmin):
    list_display = ('history_id', 'appliance', 'complaint', 'service_date', 'total_amount')

@admin.register(SparepartCategory)
class SparepartCategoryAdmin(admin.ModelAdmin):
    list_display = ('sparepart_category_id', 'category_name', 'description')

@admin.register(Spareparts)
class SparepartsAdmin(admin.ModelAdmin):
    list_display = ('sparepart_id', 'part_name', 'part_number', 'sparepart_category', 'unit_price', 'reorder_level', 'is_active')
    list_filter = ('sparepart_category', 'is_active')
    search_fields = ('part_name', 'part_number')

@admin.register(SparepartUsage)
class SparepartUsageAdmin(admin.ModelAdmin):
    list_display = ('usage_id', 'complaint', 'technician', 'sparepart', 'quantity', 'unit_price', 'used_at')

@admin.register(Stocks)
class StocksAdmin(admin.ModelAdmin):
    list_display = ('stock_id', 'sparepart', 'quantity', 'minimum_quantity', 'last_updated')

@admin.register(StockTransaction)
class StockTransactionAdmin(admin.ModelAdmin):
    list_display = ('transaction_id', 'stock', 'transaction_type', 'quantity', 'transaction_date')
    list_filter = ('transaction_type',)

@admin.register(TechnicianStock)
class TechnicianStockAdmin(admin.ModelAdmin):
    list_display = ('technician_stock_id', 'technician', 'sparepart', 'quantity', 'last_updated')

@admin.register(Supplier)
class SupplierAdmin(admin.ModelAdmin):
    list_display = ('supplier_id', 'supplier_name', 'contact_person', 'mobile_number', 'email')

@admin.register(Purchase)
class PurchaseAdmin(admin.ModelAdmin):
    list_display = ('purchase_id', 'supplier', 'purchase_date', 'invoice_number', 'total_amount', 'purchase_status')

@admin.register(PurchaseDetails)
class PurchaseDetailsAdmin(admin.ModelAdmin):
    list_display = ('purchase_detail_id', 'purchase', 'sparepart', 'quantity', 'unit_price')

@admin.register(Invoice)
class InvoiceAdmin(admin.ModelAdmin):
    list_display = ('invoice_id', 'invoice_number', 'complaint', 'customer', 'grand_total', 'invoice_status', 'invoice_date')
    list_filter = ('invoice_status',)
    search_fields = ('invoice_number', 'customer__customer_name')

@admin.register(InvoiceDetails)
class InvoiceDetailsAdmin(admin.ModelAdmin):
    list_display = ('invoice_detail_id', 'invoice', 'item_type', 'description', 'quantity', 'amount')

@admin.register(Payment)
class PaymentAdmin(admin.ModelAdmin):
    list_display = ('payment_id', 'invoice', 'amount', 'payment_method', 'payment_status', 'payment_date')
    list_filter = ('payment_method', 'payment_status')

@admin.register(CustomerFeedback)
class CustomerFeedbackAdmin(admin.ModelAdmin):
    list_display = ('feedback_id', 'customer', 'complaint', 'rating', 'feedback_date')
    list_filter = ('rating',)

@admin.register(Warranty)
class WarrantyAdmin(admin.ModelAdmin):
    list_display = ('warranty_id', 'appliance', 'warranty_start', 'warranty_end', 'warranty_provider')

@admin.register(WarrantyClaim)
class WarrantyClaimAdmin(admin.ModelAdmin):
    list_display = ('claim_id', 'warranty', 'complaint', 'claim_date', 'claim_status')

@admin.register(AMC)
class AMCAdmin(admin.ModelAdmin):
    list_display = ('amc_id', 'customer', 'appliance', 'plan_name', 'amount', 'start_date', 'end_date', 'status')

@admin.register(AMCService)
class AMCServiceAdmin(admin.ModelAdmin):
    list_display = ('amc_service_id', 'amc', 'service_date', 'technician', 'status')

@admin.register(Notification)
class NotificationAdmin(admin.ModelAdmin):
    list_display = ('notification_id', 'user', 'title', 'notification_type', 'is_read', 'created_at')

@admin.register(NotificationLog)
class NotificationLogAdmin(admin.ModelAdmin):
    list_display = ('notification_log_id', 'notification', 'delivery_method', 'delivery_status', 'sent_at')

@admin.register(AuditLog)
class AuditLogAdmin(admin.ModelAdmin):
    list_display = ('audit_id', 'user', 'table_name', 'record_id', 'action_type', 'action_time')
    list_filter = ('action_type', 'table_name')

@admin.register(FCMDeviceToken)
class FCMDeviceTokenAdmin(admin.ModelAdmin):
    list_display = ('token_id', 'app_role', 'device_type', 'user', 'is_active', 'updated_at')
    list_filter = ('app_role', 'device_type', 'is_active')
    search_fields = ('fcm_token', 'user__username')
