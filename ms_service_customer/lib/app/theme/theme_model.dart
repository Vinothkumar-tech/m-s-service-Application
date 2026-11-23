import 'package:flutter/material.dart';

enum CustomerThemeId {
  trustBlue,
  mintEmerald,
  darkCharcoal,
}

class CustomerThemeOption {
  final CustomerThemeId id;
  final String name;
  final Color primary;
  final Color primaryContainer;
  final Color secondary;
  final Color background;
  final Color surface;
  final bool isDark;

  const CustomerThemeOption({
    required this.id,
    required this.name,
    required this.primary,
    required this.primaryContainer,
    required this.secondary,
    required this.background,
    required this.surface,
    this.isDark = false,
  });

  static const CustomerThemeOption trustBlue = CustomerThemeOption(
    id: CustomerThemeId.trustBlue,
    name: 'Trust Blue',
    primary: Color(0xFF2563EB),
    primaryContainer: Color(0xFFEFF6FF),
    secondary: Color(0xFF059669),
    background: Color(0xFFF8FAFC),
    surface: Colors.white,
    isDark: false,
  );

  static const CustomerThemeOption mintEmerald = CustomerThemeOption(
    id: CustomerThemeId.mintEmerald,
    name: 'Fresh Mint',
    primary: Color(0xFF059669),
    primaryContainer: Color(0xFFECFDF5),
    secondary: Color(0xFF2563EB),
    background: Color(0xFFF8FAF9),
    surface: Colors.white,
    isDark: false,
  );

  static const CustomerThemeOption darkCharcoal = CustomerThemeOption(
    id: CustomerThemeId.darkCharcoal,
    name: 'Midnight Dark',
    primary: Color(0xFF3B82F6),
    primaryContainer: Color(0xFF1E293B),
    secondary: Color(0xFF10B981),
    background: Color(0xFF0F172A),
    surface: Color(0xFF1E293B),
    isDark: true,
  );

  static const List<CustomerThemeOption> options = [
    trustBlue,
    mintEmerald,
    darkCharcoal,
  ];
}
