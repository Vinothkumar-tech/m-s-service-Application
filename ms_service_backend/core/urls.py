# pyrefly: ignore[missing-import, untyped-import]
from django.urls import path, include
# pyrefly: ignore [missing-import]
from rest_framework.routers import DefaultRouter
# pyrefly: ignore [missing-import]
from rest_framework_simplejwt.views import TokenRefreshView

# pyrefly: ignore [missing-import]
from .views import (
    admin_login,
    admin_register,
    admin_profile,
    admin_change_password,
    send_otp,
    verify_otp,
    reset_password_with_otp,
    customer_login,
    customer_register,
    customer_bills,
    customer_services,
    customer_resend_service_otp,
    customer_record_payment,
    download_invoice_pdf,
    clear_demo_data,
    dashboard_stats,
    health_check,
    register_fcm_token,
    list_fcm_tokens,
    send_fcm_notification,
    FlutterAdminCustomerViewSet,
    FlutterAdminTechnicianViewSet,
    FlutterAdminComplaintViewSet,
    FlutterAdminServiceViewSet,
    FlutterAdminBillViewSet,
    FlutterAdminAttendanceViewSet,
    FlutterAdminSalaryViewSet,
    FlutterAdminNotificationViewSet,
    StocksViewSet,
    SparepartsViewSet,
    ServiceMasterViewSet,
    SupplierViewSet,
    PurchaseViewSet,
    TechnicianStockViewSet,
)

router = DefaultRouter()
router.register(r'customers', FlutterAdminCustomerViewSet, basename='admin-customers')
router.register(r'technicians', FlutterAdminTechnicianViewSet, basename='admin-technicians')
router.register(r'complaints', FlutterAdminComplaintViewSet, basename='admin-complaints')
router.register(r'services', FlutterAdminServiceViewSet, basename='admin-services')
router.register(r'bookings', FlutterAdminServiceViewSet, basename='admin-bookings')
router.register(r'bills', FlutterAdminBillViewSet, basename='admin-bills')
router.register(r'invoices', FlutterAdminBillViewSet, basename='admin-invoices')
router.register(r'attendance', FlutterAdminAttendanceViewSet, basename='admin-attendance')
router.register(r'salary', FlutterAdminSalaryViewSet, basename='admin-salary')
router.register(r'notifications', FlutterAdminNotificationViewSet, basename='admin-notifications')
router.register(r'stocks', StocksViewSet, basename='stocks')
router.register(r'spareparts', SparepartsViewSet, basename='spareparts')
router.register(r'technician-stocks', TechnicianStockViewSet, basename='technician-stocks')
router.register(r'service-masters', ServiceMasterViewSet, basename='service-masters')
router.register(r'suppliers', SupplierViewSet, basename='suppliers')
router.register(r'purchases', PurchaseViewSet, basename='purchases')

urlpatterns = [
    # Health and Database Check
    path('health/', health_check, name='health-check'),

    # Admin Authentication
    path('auth/login/', admin_login, name='admin-login'),
    path('auth/register/', admin_register, name='admin-register'),
    path('auth/profile/', admin_profile, name='admin-profile'),
    path('auth/change-password/', admin_change_password, name='admin-change-password'),
    path('auth/send-otp/', send_otp, name='send-otp'),
    path('auth/verify-otp/', verify_otp, name='verify-otp'),
    path('auth/reset-password-otp/', reset_password_with_otp, name='reset-password-otp'),
    path('auth/token/refresh/', TokenRefreshView.as_view(), name='token-refresh'),

    # Customer Authentication & Portal
    path('customer/auth/login/', customer_login, name='customer-login'),
    path('customer/login/', customer_login, name='customer-login-direct'),
    path('customer/auth/register/', customer_register, name='customer-register'),
    path('customer/register/', customer_register, name='customer-register-direct'),
    path('customer/bills/', customer_bills, name='customer-bills'),
    path('customer/bills/<str:bill_id>/pay/', customer_record_payment, name='customer-bill-pay'),
    path('customer/services/', customer_services, name='customer-services'),
    path('customer/services/<str:service_id>/pay/', customer_record_payment, name='customer-service-pay'),
    path('customer/services/<str:service_id>/resend-otp/', customer_resend_service_otp, name='customer-service-resend-otp'),
    path('customer/orders/', customer_services, name='customer-orders'),
    path('customer/orders/<str:service_id>/pay/', customer_record_payment, name='customer-order-pay'),
    path('customer/orders/<str:service_id>/resend-otp/', customer_resend_service_otp, name='customer-order-resend-otp'),

    # Official PDF Tax Invoice Generation & Download
    path('bills/<str:pk>/pdf/', download_invoice_pdf, name='bill-pdf'),
    path('invoices/<str:pk>/pdf/', download_invoice_pdf, name='invoice-pdf'),

    # Admin Management
    path('admin/clear-demo-data/', clear_demo_data, name='clear-demo-data'),

    # Dashboard Statistics
    path('dashboard/stats/', dashboard_stats, name='dashboard-stats'),

    # FCM Push Notification Token Management & Dispatch
    path('fcm/register/', register_fcm_token, name='fcm-register'),
    path('fcm/tokens/', list_fcm_tokens, name='fcm-tokens'),
    path('fcm/send/', send_fcm_notification, name='fcm-send'),

    # Technician Portal Endpoints (ms_service_technician Flutter app)
    path('technician/', include('core.technician_urls')),

    # Router endpoints
    path('', include(router.urls)),
]
