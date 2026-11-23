import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/authentication/controllers/auth_controller.dart';
import '../features/authentication/screens/technician_login_screen.dart';
import '../shared/layouts/technician_shell_layout.dart';
import 'constants/app_constants.dart';
import 'routes/app_router.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

class MSTechnicianApp extends ConsumerWidget {
  const MSTechnicianApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTheme = ref.watch(themeControllerProvider);
    final authState = ref.watch(authControllerProvider);

    return MaterialApp(
      title: AppConstants.appName,
      navigatorKey: AppRouter.navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.getTheme(currentTheme),
      onGenerateRoute: AppRouter.generateRoute,
      home: authState.isAuthenticated
          ? const TechnicianShellLayout()
          : const TechnicianLoginScreen(),
    );
  }
}
