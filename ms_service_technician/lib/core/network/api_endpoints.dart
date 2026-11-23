import 'package:flutter/foundation.dart';
import 'dart:io' show Platform;

class ApiEndpoints {
  ApiEndpoints._();

  static String _activeBaseUrl = '';

  /// Allows dynamically updating base URL once a valid backend host responds
  static void setBaseUrl(String url) {
    _activeBaseUrl = url;
  }

  /// Default initial base URL:
  /// With adb reverse tcp:8000 tcp:8000, 127.0.0.1:8000 connects directly to PC from Android.
  static String get defaultBaseUrl {
    if (kIsWeb) {
      return 'http://127.0.0.1:8000/api';
    }
    try {
      if (Platform.isAndroid) {
        return 'http://192.168.31.247:8000/api';
      }
    } catch (_) {}
    return 'http://127.0.0.1:8000/api';
  }

  static String get baseUrl {
    if (_activeBaseUrl.isNotEmpty) {
      return _activeBaseUrl;
    }
    return defaultBaseUrl;
  }

  /// Ordered candidates probed automatically on startup or reconnect
  static List<String> get candidateUrls {
    return [
      'http://127.0.0.1:8000/api',
      'http://localhost:8000/api',
      'http://192.168.31.247:8000/api',
      'http://10.0.2.2:8000/api',
    ];
  }

  // Health and Diagnostics
  static const String health = '/health/';

  // Technician Authentication & Profile
  static const String login = '/technician/auth/login/';
  static const String register = '/technician/auth/register/';
  static const String setPassword = '/technician/auth/set-password/';
  static const String sendOtp = '/technician/auth/send-otp/';
  static const String verifyOtp = '/technician/auth/verify-otp/';
  static const String resetPasswordOtp = '/technician/auth/reset-password-otp/';
  static const String profile = '/technician/auth/profile/';
  static const String dutyStatus = '/technician/duty-status/';

  // Dashboard Statistics
  static const String dashboardStats = '/technician/dashboard/stats/';

  // Jobs
  static const String jobs = '/technician/jobs/';

  // Spare Parts Catalog
  static const String spareparts = '/technician/spareparts/';

  // Attendance
  static const String attendance = '/technician/attendance/';
  static const String punchIn = '/technician/attendance/punch-in/';
  static const String punchOut = '/technician/attendance/punch-out/';
  static const String applyLeave = '/technician/attendance/apply-leave/';

  // Earnings & Salary
  static const String salary = '/technician/salary/';

  // Notifications
  static const String notifications = '/technician/notifications/';

  // Billing & Invoices
  static const String bills = '/technician/bills/';
  static String jobBill(String jobId) => '/technician/jobs/$jobId/bill/';
  static String generateBill(String jobId) => '/technician/jobs/$jobId/generate-bill/';
  static String editBill(String jobId) => '/technician/jobs/$jobId/edit-bill/';
  static String shareBill(String jobId) => '/technician/jobs/$jobId/share-bill/';
  static String sendBillEmail(String jobId) => '/technician/jobs/$jobId/send-bill-email/';
  static String notifyAdmin(String jobId) => '/technician/jobs/$jobId/notify-admin/';

  // FCM Push Notifications
  static const String fcmRegister = '/fcm/register/';
  static const String fcmTokens = '/fcm/tokens/';
}

