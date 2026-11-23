import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'constants/app_constants.dart';
import 'routes/app_router.dart';
import 'routes/route_names.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';
import '../features/authentication/controllers/auth_controller.dart';

class CustomerApp extends ConsumerWidget {
  const CustomerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeOption = ref.watch(themeControllerProvider);
    final authState = ref.watch(authControllerProvider);

    return MaterialApp(
      title: '${AppConstants.appName} Customer',
      navigatorKey: AppRouter.navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.getTheme(themeOption),
      initialRoute: authState.isAuthenticated ? RouteNames.shell : RouteNames.login,
      onGenerateInitialRoutes: (initialRoute) => [
        AppRouter.generateRoute(RouteSettings(name: initialRoute)),
      ],
      onGenerateRoute: AppRouter.generateRoute,
    );
  }
}
