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

  // Authentication
  static const String login = '/auth/login/';
  static const String register = '/auth/register/';
  static const String profile = '/auth/profile/';
  static const String changePassword = '/auth/change-password/';
  static const String sendOtp = '/auth/send-otp/';
  static const String verifyOtp = '/auth/verify-otp/';
  static const String resetPasswordOtp = '/auth/reset-password-otp/';

  // Dashboard Statistics
  static const String dashboardStats = '/dashboard/stats/';

  // Core Resources
  static const String customers = '/customers/';
  static const String technicians = '/technicians/';
  static const String attendance = '/attendance/';
  static const String attendanceSummary = '/attendance/summary/';
  static const String complaints = '/complaints/';
  static const String services = '/services/';
  static const String bookings = '/bookings/';
  static const String bills = '/bills/';
  static const String invoices = '/invoices/';
  static const String salary = '/salary/';
  static const String notifications = '/notifications/';
  static const String stocks = '/stocks/';
  static const String spareparts = '/spareparts/';
  static const String technicianStocks = '/technician-stocks/';
  static const String allocateTechnicianStock = '/technician-stocks/allocate/';
  static const String returnTechnicianStock = '/technician-stocks/return-stock/';
  static const String purchases = '/purchases/';
  static const String suppliers = '/suppliers/';

  // FCM Push Notifications
  static const String fcmRegister = '/fcm/register/';
  static const String fcmTokens = '/fcm/tokens/';
}
