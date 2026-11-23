import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Core Brand Colors for Customer App
  static const Color primary = Color(0xFF2563EB); // Vibrant Trust Blue
  static const Color primaryDark = Color(0xFF1D4ED8);
  static const Color primaryLight = Color(0xFF60A5FA);
  static const Color primaryContainer = Color(0xFFEFF6FF);

  static const Color secondary = Color(0xFF059669); // Fresh Mint / Emerald
  static const Color secondaryContainer = Color(0xFFD1FAE5);
  static const Color accent = Color(0xFFF59E0B); // Amber / Star Rating

  // Neutrals
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Colors.white;
  static const Color surfaceVariant = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFE2E8F0);

  // Typography
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);

  // Status
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFECFDF5);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFFFBEB);
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFEF2F2);
  static const Color info = Color(0xFF0EA5E9);
  static const Color infoLight = Color(0xFFF0F9FF);

  static Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'paid':
      case 'closed':
        return success;
      case 'in progress':
      case 'on the way':
        return warning;
      case 'spare required':
        return const Color(0xFFEA580C);
      case 'assigned':
      case 'approved':
      case 'pending':
        return info;
      case 'cancelled':
      case 'rejected':
        return error;
      default:
        return textSecondary;
    }
  }

  static Color getStatusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'paid':
      case 'closed':
        return successLight;
      case 'in progress':
      case 'on the way':
        return warningLight;
      case 'spare required':
        return const Color(0xFFFFEDD5);
      case 'assigned':
      case 'approved':
      case 'pending':
        return infoLight;
      case 'cancelled':
      case 'rejected':
        return errorLight;
      default:
        return surfaceVariant;
    }
  }
}
