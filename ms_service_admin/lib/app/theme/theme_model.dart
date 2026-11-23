import 'package:flutter/material.dart';

class AppThemeOption {
  final String id;
  final String name;
  final String description;
  final Color primary;
  final Color primaryDark;
  final Color primaryContainer;
  final Color secondary;
  final Color accent;
  final Color background;
  final Color surface;

  const AppThemeOption({
    required this.id,
    required this.name,
    required this.description,
    required this.primary,
    required this.primaryDark,
    required this.primaryContainer,
    required this.secondary,
    required this.accent,
    this.background = const Color(0xFFF8FAFC),
    this.surface = Colors.white,
  });
}

class AppThemeOptions {
  AppThemeOptions._();

  static const classicNavy = AppThemeOption(
    id: 'navy',
    name: 'MS Classic Navy',
    description: 'Corporate Deep Navy with Warm Amber',
    primary: Color(0xFF1E3A8A),
    primaryDark: Color(0xFF172554),
    primaryContainer: Color(0xFFDBEAFE),
    secondary: Color(0xFF0F766E),
    accent: Color(0xFFD97706),
  );

  static const emeraldPro = AppThemeOption(
    id: 'emerald',
    name: 'MS Emerald Enterprise',
    description: 'Fresh Forest Emerald with Gold',
    primary: Color(0xFF065F46),
    primaryDark: Color(0xFF064E3B),
    primaryContainer: Color(0xFFD1FAE5),
    secondary: Color(0xFF0284C7),
    accent: Color(0xFFF59E0B),
  );

  static const burgundyExecutive = AppThemeOption(
    id: 'burgundy',
    name: 'MS Burgundy Elite',
    description: 'Executive Wine Red with Bronze',
    primary: Color(0xFF881337),
    primaryDark: Color(0xFF4C0519),
    primaryContainer: Color(0xFFFFE4E6),
    secondary: Color(0xFF475569),
    accent: Color(0xFFD97706),
  );

  static const slateModern = AppThemeOption(
    id: 'slate',
    name: 'MS Slate Minimal',
    description: 'Industrial Charcoal with Cyan',
    primary: Color(0xFF1E293B),
    primaryDark: Color(0xFF0F172A),
    primaryContainer: Color(0xFFE2E8F0),
    secondary: Color(0xFF0891B2),
    accent: Color(0xFFEA580C),
  );

  static const royalIndigo = AppThemeOption(
    id: 'indigo',
    name: 'MS Royal Indigo',
    description: 'Vibrant Royal Indigo with Coral',
    primary: Color(0xFF3730A3),
    primaryDark: Color(0xFF1E1B4B),
    primaryContainer: Color(0xFFE0E7FF),
    secondary: Color(0xFF059669),
    accent: Color(0xFFE11D48),
  );

  static const List<AppThemeOption> all = [
    classicNavy,
    emeraldPro,
    burgundyExecutive,
    slateModern,
    royalIndigo,
  ];
}
