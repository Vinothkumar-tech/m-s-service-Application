import 'package:flutter/material.dart';
import '../../features/attendance/screens/attendance_screen.dart';
import '../../features/authentication/screens/technician_login_screen.dart';
import '../../features/earnings/models/salary_model.dart';
import '../../features/earnings/screens/earnings_screen.dart';
import '../../features/earnings/screens/payslip_screen.dart';
import '../../features/jobs/models/job_model.dart';
import '../../features/jobs/screens/job_detail_screen.dart';
import '../../features/jobs/screens/job_list_screen.dart';
import '../../features/jobs/screens/spare_parts_selector_screen.dart';
import '../../features/notifications/screens/notification_screen.dart';
import '../../features/profile/screens/support_screen.dart';
import '../../features/profile/screens/technician_profile_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../shared/layouts/technician_shell_layout.dart';
import 'route_names.dart';

class AppRouter {
  AppRouter._();

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case RouteNames.login:
        return MaterialPageRoute(builder: (_) => const TechnicianLoginScreen());

      case RouteNames.home:
        return MaterialPageRoute(builder: (_) => const TechnicianShellLayout());

      case RouteNames.jobList:
        return MaterialPageRoute(builder: (_) => const JobListScreen(showBackButton: true));

      case RouteNames.jobDetail:
        final job = settings.arguments as JobModel;
        return MaterialPageRoute(builder: (_) => JobDetailScreen(job: job));

      case RouteNames.spareParts:
        return MaterialPageRoute(builder: (_) => const SparePartsSelectorScreen());

      case RouteNames.attendance:
        return MaterialPageRoute(builder: (_) => const AttendanceScreen(showBackButton: true));

      case RouteNames.earnings:
        return MaterialPageRoute(builder: (_) => const EarningsScreen(showBackButton: true));

      case RouteNames.payslip:
        final salary = settings.arguments as TechnicianSalaryModel;
        return MaterialPageRoute(builder: (_) => PayslipScreen(salary: salary));

      case RouteNames.notifications:
        return MaterialPageRoute(builder: (_) => const TechnicianNotificationScreen());

      case RouteNames.profile:
        return MaterialPageRoute(builder: (_) => const TechnicianProfileScreen());

      case RouteNames.support:
        return MaterialPageRoute(builder: (_) => const TechnicianSupportScreen());

      case RouteNames.settings:
        return MaterialPageRoute(builder: (_) => const TechnicianSettingsScreen());

      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('Route not found: ${settings.name}'),
            ),
          ),
        );
    }
  }
}
