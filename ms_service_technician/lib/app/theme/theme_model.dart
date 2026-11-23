import 'package:flutter/material.dart';

class TechnicianThemeOption {
  final String id;
  final String name;
  final Color primary;
  final Color primaryContainer;
  final Color secondary;
  final Color background;
  final Color surface;

  const TechnicianThemeOption({
    required this.id,
    required this.name,
    required this.primary,
    required this.primaryContainer,
    required this.secondary,
    required this.background,
    required this.surface,
  });

  static const List<TechnicianThemeOption> presets = [
    TechnicianThemeOption(
      id: 'field_blue',
      name: 'Field Engineer Blue',
      primary: Color(0xFF1E3A8A),
      primaryContainer: Color(0xFFDBEAFE),
      secondary: Color(0xFF0D9488),
      background: Color(0xFFF8FAFC),
      surface: Colors.white,
    ),
    TechnicianThemeOption(
      id: 'amber_pro',
      name: 'Safety Amber & Steel',
      primary: Color(0xFFD97706),
      primaryContainer: Color(0xFFFEF3C7),
      secondary: Color(0xFF3B82F6),
      background: Color(0xFFFAFAFA),
      surface: Colors.white,
    ),
    TechnicianThemeOption(
      id: 'emerald_service',
      name: 'Eco Tech Emerald',
      primary: Color(0xFF047857),
      primaryContainer: Color(0xFFD1FAE5),
      secondary: Color(0xFFF59E0B),
      background: Color(0xFFF0FDF4),
      surface: Colors.white,
    ),
  ];
}
