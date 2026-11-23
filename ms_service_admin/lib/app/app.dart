import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'constants/app_constants.dart';
import 'routes/app_router.dart';
import 'routes/route_names.dart';
import 'theme/app_theme.dart';
import 'theme/theme_controller.dart';

class MSAdminApp extends ConsumerWidget {
  const MSAdminApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTheme = ref.watch(themeControllerProvider);

    return MaterialApp(
      navigatorKey: AppRouter.navigatorKey,
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.getTheme(currentTheme),
      initialRoute: RouteNames.login,
      onGenerateRoute: AppRouter.onGenerateRoute,
    );
  }
}
