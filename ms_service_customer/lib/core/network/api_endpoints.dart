import 'package:flutter/foundation.dart';
import 'dart:io' show Platform;

class ApiEndpoints {
  ApiEndpoints._();

  static String _activeBaseUrl = '';

  static void setBaseUrl(String url) {
    _activeBaseUrl = url;
  }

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

  // Customer Auth & Registration
  static const String customerLogin = '/customer/login/';
  static const String customerRegister = '/customer/register/';
  static const String customerProfile = '/customer/profile/';
  static const String sendOtp = '/auth/send-otp/';
  static const String verifyOtp = '/auth/verify-otp/';
  static const String resetPasswordOtp = '/auth/reset-password-otp/';

  // Customer Bills & Services
  static const String customerBills = '/customer/bills/';
  static const String customerServices = '/customer/services/';
  static const String customerBookings = '/customer/bookings/';
  static const String complaints = '/complaints/';
  static String customerOrderPay(String orderId) => '$customerServices$orderId/pay/';
  static String customerBillPay(String billId) => '$customerBills$billId/pay/';
  static String billPdf(String billId) => '/bills/$billId/pdf/';

  // In-app Notifications
  static const String notifications = '/notifications/';

  // FCM Push Notifications
  static const String fcmRegister = '/fcm/register/';
  static const String fcmTokens = '/fcm/tokens/';
}
