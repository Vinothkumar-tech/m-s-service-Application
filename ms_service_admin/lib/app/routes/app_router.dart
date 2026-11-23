import 'package:flutter/material.dart';
import '../../features/authentication/screens/admin_login_screen.dart';
import '../../features/dashboard/screens/admin_dashboard_screen.dart';
import '../../features/customers/screens/customer_list_screen.dart';
import '../../features/customers/screens/customer_detail_screen.dart';
import '../../features/customers/screens/customer_add_edit_screen.dart';
import '../../features/customers/models/customer_model.dart';
import '../../features/technicians/screens/technician_list_screen.dart';
import '../../features/technicians/screens/technician_detail_screen.dart';
import '../../features/technicians/screens/technician_add_edit_screen.dart';
import '../../features/technicians/models/technician_model.dart';
import '../../features/allocation/screens/technician_allocation_screen.dart';
import '../../features/services/screens/service_list_screen.dart';
import '../../features/services/screens/service_detail_screen.dart';
import '../../features/services/models/service_model.dart';
import '../../features/bookings/screens/booking_list_screen.dart';
import '../../features/complaints/screens/complaint_list_screen.dart';
import '../../features/complaints/screens/complaint_detail_screen.dart';
import '../../features/complaints/models/complaint_model.dart';
import '../../features/billing/screens/billing_list_screen.dart';
import '../../features/billing/screens/add_bill_screen.dart';
import '../../features/billing/screens/invoice_preview_screen.dart';
import '../../features/billing/models/bill_model.dart';
import '../../features/stock/screens/store_purchase_screen.dart';
import '../../features/stock/screens/add_purchase_screen.dart';
import '../../features/attendance/screens/attendance_screen.dart';
import '../../features/salary/screens/salary_summary_screen.dart';
import '../../features/salary/screens/salary_slip_screen.dart';
import '../../features/salary/models/salary_model.dart';
import '../../features/notifications/screens/notification_screen.dart';
import '../../features/reports/screens/reports_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/settings/screens/admin_profile_screen.dart';
import '../../features/settings/screens/service_areas_coupons_screen.dart';
import '../../shared/screens/more_menu_screen.dart';
import '../../shared/layouts/admin_shell_layout.dart';
import 'route_names.dart';

class AppRouter {
  AppRouter._();

  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case RouteNames.initial:
      case RouteNames.login:
        return MaterialPageRoute(builder: (_) => const AdminLoginScreen());

      case RouteNames.adminShell:
        return MaterialPageRoute(builder: (_) => const AdminShellLayout());

      case RouteNames.adminDashboard:
        return MaterialPageRoute(builder: (_) => const AdminDashboardScreen());

      case RouteNames.customerList:
        return MaterialPageRoute(builder: (_) => const CustomerListScreen(showBackButton: true));

      case RouteNames.customerDetail:
        final customer = settings.arguments as CustomerModel;
        return MaterialPageRoute(builder: (_) => CustomerDetailScreen(customer: customer));

      case RouteNames.customerAdd:
        return MaterialPageRoute(builder: (_) => const CustomerAddEditScreen());

      case RouteNames.customerEdit:
        final customer = settings.arguments as CustomerModel;
        return MaterialPageRoute(builder: (_) => CustomerAddEditScreen(initialCustomer: customer));

      case RouteNames.technicianList:
        return MaterialPageRoute(builder: (_) => const TechnicianListScreen(showBackButton: true));

      case RouteNames.technicianDetail:
        final tech = settings.arguments as TechnicianModel;
        return MaterialPageRoute(builder: (_) => TechnicianDetailScreen(technician: tech));

      case RouteNames.technicianAdd:
        return MaterialPageRoute(builder: (_) => const TechnicianAddEditScreen());

      case RouteNames.technicianEdit:
        final tech = settings.arguments as TechnicianModel;
        return MaterialPageRoute(builder: (_) => TechnicianAddEditScreen(initialTechnician: tech));

      case RouteNames.technicianAssign:
        final srv = settings.arguments as ServiceModel;
        return MaterialPageRoute(builder: (_) => TechnicianAllocationScreen(service: srv));

      case RouteNames.serviceList:
        return MaterialPageRoute(builder: (_) => const ServiceListScreen(showBackButton: true));

      case RouteNames.serviceDetail:
        final srv = settings.arguments as ServiceModel;
        return MaterialPageRoute(builder: (_) => ServiceDetailScreen(service: srv));

      case RouteNames.bookingList:
        return MaterialPageRoute(builder: (_) => const BookingListScreen());

      case RouteNames.complaintList:
        return MaterialPageRoute(builder: (_) => const ComplaintListScreen());

      case RouteNames.complaintDetail:
        final cmp = settings.arguments as ComplaintModel;
        return MaterialPageRoute(builder: (_) => ComplaintDetailScreen(complaint: cmp));

      case RouteNames.billingList:
        return MaterialPageRoute(builder: (_) => const BillingListScreen());

      case RouteNames.addBill:
      case RouteNames.editBill:
        final bill = settings.arguments as BillModel?;
        return MaterialPageRoute(builder: (_) => AddBillScreen(billToEdit: bill));

      case RouteNames.storePurchase:
        return MaterialPageRoute(builder: (_) => const StorePurchaseScreen());

      case RouteNames.addPurchase:
        return MaterialPageRoute(builder: (_) => const AddPurchaseScreen());

      case RouteNames.invoicePreview:
        final bill = settings.arguments as BillModel;
        return MaterialPageRoute(builder: (_) => InvoicePreviewScreen(bill: bill));

      case RouteNames.attendance:
        return MaterialPageRoute(builder: (_) => const AttendanceScreen());

      case RouteNames.salary:
        return MaterialPageRoute(builder: (_) => const SalarySummaryScreen());

      case RouteNames.salarySlip:
        final sal = settings.arguments as SalaryModel;
        return MaterialPageRoute(builder: (_) => SalarySlipScreen(salary: sal));

      case RouteNames.notifications:
        return MaterialPageRoute(builder: (_) => const NotificationScreen());

      case RouteNames.reports:
        return MaterialPageRoute(builder: (_) => const ReportsScreen());

      case RouteNames.settings:
        return MaterialPageRoute(builder: (_) => const SettingsScreen());

      case RouteNames.adminProfile:
        return MaterialPageRoute(builder: (_) => const AdminProfileScreen());

      case RouteNames.serviceAreas:
        return MaterialPageRoute(builder: (_) => const ServiceAreasCouponsScreen());

      case RouteNames.moreMenu:
        return MaterialPageRoute(builder: (_) => const MoreMenuScreen());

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
