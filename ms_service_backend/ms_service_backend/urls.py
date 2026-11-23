# pyrefly: ignore [missing-import]
from django.contrib import admin
# pyrefly: ignore [missing-import]
from django.urls import path, include
# pyrefly: ignore [missing-import]
from django.http import JsonResponse

def api_root_view(request):
    return JsonResponse({
        'status': 'online',
        'service': 'MS Service Admin Backend API',
        'version': '1.0.0',
        'endpoints': {
            'admin_login': '/api/auth/login/',
            'dashboard_stats': '/api/dashboard/stats/',
            'customers': '/api/customers/',
            'technicians': '/api/technicians/',
            'complaints': '/api/complaints/',
            'services': '/api/services/',
            'bookings': '/api/bookings/',
            'bills': '/api/bills/',
            'invoices': '/api/invoices/',
            'attendance': '/api/attendance/',
            'salary': '/api/salary/',
            'notifications': '/api/notifications/',
            'stocks': '/api/stocks/',
            'spareparts': '/api/spareparts/',
            'technician_auth_login': '/api/technician/auth/login/',
            'technician_profile': '/api/technician/auth/profile/',
            'technician_duty_status': '/api/technician/duty-status/',
            'technician_dashboard': '/api/technician/dashboard/stats/',
            'technician_jobs': '/api/technician/jobs/',
            'technician_attendance': '/api/technician/attendance/',
            'technician_salary': '/api/technician/salary/',
            'technician_notifications': '/api/technician/notifications/',
            'technician_spareparts': '/api/technician/spareparts/',
            'django_admin': '/admin/',
        }
    })

urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/', include('core.urls')),
    path('', api_root_view, name='api-root'),
]
