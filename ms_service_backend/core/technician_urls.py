# pyrefly: ignore [missing-import]
from django.urls import path, include
# pyrefly: ignore [missing-import]
from rest_framework.routers import DefaultRouter

# pyrefly: ignore [missing-import]
from .views import send_otp, verify_otp, reset_password_with_otp
from .technician_views import (
    technician_login,
    technician_register,
    technician_set_password,
    technician_profile,
    technician_duty_status,
    technician_dashboard_stats,
    TechnicianJobViewSet,
    TechnicianSparePartsViewSet,
    TechnicianAttendanceViewSet,
    TechnicianSalaryViewSet,
    TechnicianNotificationViewSet,
    TechnicianBillViewSet,
    get_technician_job_bill,
    generate_or_edit_technician_bill,
    share_technician_bill,
    notify_admin_technician_bill,
    send_bill_email_pdf,
)

router = DefaultRouter()
router.register(r'jobs', TechnicianJobViewSet, basename='technician-jobs')
router.register(r'bills', TechnicianBillViewSet, basename='technician-bills')
router.register(r'spareparts', TechnicianSparePartsViewSet, basename='technician-spareparts')
router.register(r'attendance', TechnicianAttendanceViewSet, basename='technician-attendance')
router.register(r'salary', TechnicianSalaryViewSet, basename='technician-salary')
router.register(r'notifications', TechnicianNotificationViewSet, basename='technician-notifications')

urlpatterns = [
    # Technician Auth & Profile
    path('auth/login/', technician_login, name='technician-login'),
    path('auth/register/', technician_register, name='technician-register'),
    path('auth/set-password/', technician_set_password, name='technician-set-password'),
    path('auth/send-otp/', send_otp, name='technician-send-otp'),
    path('auth/verify-otp/', verify_otp, name='technician-verify-otp'),
    path('auth/reset-password-otp/', reset_password_with_otp, name='technician-reset-password-otp'),
    path('auth/profile/', technician_profile, name='technician-profile'),
    path('duty-status/', technician_duty_status, name='technician-duty-status'),

    # Dashboard Statistics
    path('dashboard/stats/', technician_dashboard_stats, name='technician-dashboard-stats'),

    # Direct Job Billing Endpoints
    path('jobs/<str:job_id>/bill/', get_technician_job_bill, name='technician-job-bill'),
    path('jobs/<str:job_id>/generate-bill/', generate_or_edit_technician_bill, name='technician-job-generate-bill'),
    path('jobs/<str:job_id>/edit-bill/', generate_or_edit_technician_bill, name='technician-job-edit-bill'),
    path('jobs/<str:job_id>/share-bill/', share_technician_bill, name='technician-job-share-bill'),
    path('jobs/<str:job_id>/send-bill-email/', send_bill_email_pdf, name='technician-job-send-bill-email'),
    path('jobs/<str:job_id>/notify-admin/', notify_admin_technician_bill, name='technician-job-notify-admin'),

    # ViewSet Router endpoints
    path('', include(router.urls)),
]

