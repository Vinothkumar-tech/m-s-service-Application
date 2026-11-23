import 'package:flutter/material.dart';
import 'route_names.dart';
import '../../features/authentication/screens/customer_login_screen.dart';
import '../../features/booking/screens/book_service_screen.dart';
import '../../features/orders/screens/my_orders_screen.dart';
import '../../features/orders/screens/order_tracking_screen.dart';
import '../../features/orders/models/order_model.dart';
import '../../features/billing/screens/bills_screen.dart';
import '../../features/billing/screens/invoice_receipt_screen.dart';
import '../../features/billing/models/bill_model.dart';
import '../../features/notifications/screens/notification_screen.dart';
import '../../features/profile/screens/saved_addresses_screen.dart';
import '../../features/profile/screens/support_faq_screen.dart';
import '../../features/profile/screens/settings_screen.dart';
import '../../shared/layouts/customer_shell_layout.dart';

class AppRouter {
  AppRouter._();

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static Route<dynamic> generateRoute(RouteSettings settings) {
    switch (settings.name) {
      case RouteNames.initial:
      case RouteNames.login:
        return MaterialPageRoute(
          builder: (_) => const CustomerLoginScreen(),
          settings: settings,
        );

      case RouteNames.shell:
        return MaterialPageRoute(
          builder: (_) => const CustomerShellLayout(),
          settings: settings,
        );

      case RouteNames.bookService:
        final cat = settings.arguments as String?;
        return MaterialPageRoute(
          builder: (_) => BookServiceScreen(initialCategory: cat),
          settings: settings,
        );

      case RouteNames.myOrders:
        return MaterialPageRoute(
          builder: (_) => const MyOrdersScreen(),
          settings: settings,
        );

      case RouteNames.orderTracking:
        final order = settings.arguments as OrderModel;
        return MaterialPageRoute(
          builder: (_) => OrderTrackingScreen(order: order),
          settings: settings,
        );

      case RouteNames.bills:
        return MaterialPageRoute(
          builder: (_) => const BillsScreen(),
          settings: settings,
        );

      case RouteNames.invoiceReceipt:
        final bill = settings.arguments as BillModel;
        return MaterialPageRoute(
          builder: (_) => InvoiceReceiptScreen(bill: bill),
          settings: settings,
        );

      case RouteNames.notifications:
        return MaterialPageRoute(
          builder: (_) => const NotificationScreen(),
          settings: settings,
        );

      case RouteNames.savedAddresses:
        return MaterialPageRoute(
          builder: (_) => const SavedAddressesScreen(),
          settings: settings,
        );

      case RouteNames.supportFaq:
        return MaterialPageRoute(
          builder: (_) => const SupportFaqScreen(),
          settings: settings,
        );

      case RouteNames.settings:
        return MaterialPageRoute(
          builder: (_) => const SettingsScreen(),
          settings: settings,
        );

      default:
        return MaterialPageRoute(
          builder: (_) => Scaffold(
            body: Center(
              child: Text('No route defined for ${settings.name}'),
            ),
          ),
        );
    }
  }
}
