import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Core Brand Colors for Field Technician
  static const Color primary = Color(0xFF1E3A8A); // Deep Royal Blue
  static const Color primaryDark = Color(0xFF0F172A);
  static const Color primaryLight = Color(0xFF3B82F6);
  static const Color primaryContainer = Color(0xFFDBEAFE);

  // Safety & High Contrast Accents
  static const Color accent = Color(0xFFF59E0B); // Amber Warning / Duty
  static const Color secondary = Color(0xFF0D9488); // Field Teal

  // Neutral Colors
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Colors.white;
  static const Color surfaceVariant = Color(0xFFF1F5F9);
  static const Color border = Color(0xFFE2E8F0);
  static const Color divider = Color(0xFFCBD5E1);

  // Typography Colors
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textWhite = Colors.white;

  // Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF0EA5E9);
  static const Color infoLight = Color(0xFFE0F2FE);

  // Duty Status Colors
  static const Color onDuty = Color(0xFF10B981);
  static const Color offDuty = Color(0xFF94A3B8);
  static const Color onBreak = Color(0xFFF59E0B);

  // Status mapping
  static Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'paid':
      case 'present':
      case 'on duty':
      case 'active':
        return success;
      case 'on the way':
      case 'in progress':
      case 'half day':
      case 'on break':
        return warning;
      case 'spare required':
      case 'late':
        return const Color(0xFFEA580C);
      case 'assigned':
      case 'approved':
      case 'leave':
        return info;
      case 'cancelled':
      case 'absent':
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
      case 'present':
      case 'on duty':
      case 'active':
        return successLight;
      case 'on the way':
      case 'in progress':
      case 'half day':
      case 'on break':
        return warningLight;
      case 'spare required':
      case 'late':
        return const Color(0xFFFFEDD5);
      case 'assigned':
      case 'approved':
      case 'leave':
        return infoLight;
      case 'cancelled':
      case 'absent':
      case 'rejected':
        return errorLight;
      default:
        return surfaceVariant;
    }
  }
}
