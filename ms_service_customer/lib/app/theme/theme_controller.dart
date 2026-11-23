import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'theme_model.dart';

final themeControllerProvider =
    StateNotifierProvider<ThemeController, CustomerThemeOption>((ref) {
  return ThemeController();
});

class ThemeController extends StateNotifier<CustomerThemeOption> {
  ThemeController() : super(CustomerThemeOption.trustBlue);

  void setTheme(CustomerThemeOption option) {
    state = option;
  }

  void setThemeById(CustomerThemeId id) {
    state = CustomerThemeOption.options.firstWhere(
      (opt) => opt.id == id,
      orElse: () => CustomerThemeOption.trustBlue,
    );
  }

  void toggleDarkMode() {
    if (state.isDark) {
      state = CustomerThemeOption.trustBlue;
    } else {
      state = CustomerThemeOption.darkCharcoal;
    }
  }
}
