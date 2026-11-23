import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'theme_model.dart';

final themeControllerProvider =
    StateNotifierProvider<ThemeController, TechnicianThemeOption>((ref) {
  return ThemeController();
});

class ThemeController extends StateNotifier<TechnicianThemeOption> {
  ThemeController() : super(TechnicianThemeOption.presets[0]);

  void setTheme(TechnicianThemeOption option) {
    state = option;
  }
}
