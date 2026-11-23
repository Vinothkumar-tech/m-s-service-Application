import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'theme_model.dart';

class ThemeController extends StateNotifier<AppThemeOption> {
  ThemeController() : super(AppThemeOptions.classicNavy);

  void selectTheme(AppThemeOption theme) {
    state = theme;
  }

  void selectThemeById(String id) {
    final match = AppThemeOptions.all.firstWhere(
      (t) => t.id == id,
      orElse: () => AppThemeOptions.classicNavy,
    );
    state = match;
  }
}

final themeControllerProvider =
    StateNotifierProvider<ThemeController, AppThemeOption>((ref) {
  return ThemeController();
});
