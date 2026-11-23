import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Primary Palette
  static const Color primary = Color(0xFF1E3A8A); // Deep Navy
  static const Color primaryLight = Color(0xFF3B82F6);
  static const Color primaryDark = Color(0xFF172554);
  static const Color primaryContainer = Color(0xFFDBEAFE);

  // Secondary & Accent
  static const Color secondary = Color(0xFF0F766E); // Deep Teal
  static const Color secondaryLight = Color(0xFF14B8A6);
  static const Color accent = Color(0xFF2563EB);
  static const Color accentLight = Color(0xFFDBEAFE);

  // Neutrals & Backgrounds
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Colors.white;
  static const Color surfaceVariant = Color(0xFFF1F5F9);
  static const Color card = Colors.white;
  static const Color cardShadow = Color(0x0A0F172A);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderSubtle = Color(0xFFF1F5F9);
  static const Color divider = Color(0xFFE2E8F0);

  // Text Colors
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF94A3B8);
  static const Color textOnPrimary = Colors.white;

  // Semantic Status Colors
  static const Color success = Color(0xFF10B981);
  static const Color successLight = Color(0xFFD1FAE5);
  static const Color warning = Color(0xFFF59E0B);
  static const Color warningLight = Color(0xFFFEF3C7);
  static const Color error = Color(0xFFEF4444);
  static const Color errorLight = Color(0xFFFEE2E2);
  static const Color info = Color(0xFF3B82F6);
  static const Color infoLight = Color(0xFFDBEAFE);
  static const Color purple = Color(0xFF8B5CF6);
  static const Color purpleLight = Color(0xFFEDE9FE);

  // Status Chip Colors helper
  static Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'paid':
      case 'resolved':
      case 'active':
      case 'present':
        return success;
      case 'in progress':
      case 'assigned':
      case 'on the way':
      case 'approved':
      case 'half day':
        return accent;
      case 'pending':
      case 'spare required':
      case 'bill pending':
      case 'late':
      case 'permission':
      case 'rescheduled':
        return warning;
      case 'cancelled':
      case 'closed':
      case 'inactive':
      case 'leave':
      case 'loss pay':
        return error;
      default:
        return textSecondary;
    }
  }

  static Color getStatusBgColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
      case 'paid':
      case 'resolved':
      case 'active':
      case 'present':
        return successLight;
      case 'in progress':
      case 'assigned':
      case 'on the way':
      case 'approved':
      case 'half day':
        return accentLight;
      case 'pending':
      case 'spare required':
      case 'bill pending':
      case 'late':
      case 'permission':
      case 'rescheduled':
        return warningLight;
      case 'cancelled':
      case 'closed':
      case 'inactive':
      case 'leave':
      case 'loss pay':
        return errorLight;
      default:
        return surfaceVariant;
    }
  }
}
