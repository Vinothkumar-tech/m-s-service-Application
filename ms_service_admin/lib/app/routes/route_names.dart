class RouteNames {
  RouteNames._();

  static const String initial = '/';
  static const String login = '/login';

  // Admin Shell & Dashboard
  static const String adminShell = '/admin';
  static const String adminDashboard = '/admin/dashboard';

  // Customers
  static const String customerList = '/customers';
  static const String customerDetail = '/customers/detail';
  static const String customerAdd = '/customers/add';
  static const String customerEdit = '/customers/edit';

  // Technicians
  static const String technicianList = '/technicians';
  static const String technicianDetail = '/technicians/detail';
  static const String technicianAdd = '/technicians/add';
  static const String technicianEdit = '/technicians/edit';
  static const String technicianAssign = '/technicians/assign';

  // Services
  static const String serviceList = '/services';
  static const String serviceDetail = '/services/detail';

  // Bookings
  static const String bookingList = '/bookings';

  // Complaints
  static const String complaintList = '/complaints';
  static const String complaintDetail = '/complaints/detail';

  // Billing
  static const String billingList = '/billing';
  static const String addBill = '/billing/add';
  static const String editBill = '/billing/edit';
  static const String invoicePreview = '/billing/invoice';

  // Store & Purchase
  static const String storePurchase = '/store-purchase';
  static const String addPurchase = '/store-purchase/add';

  // Attendance & Salary
  static const String attendance = '/attendance';
  static const String salary = '/salary';
  static const String salarySlip = '/salary/slip';

  // Notifications, Reports, Settings
  static const String notifications = '/notifications';
  static const String reports = '/reports';
  static const String settings = '/settings';
  static const String adminProfile = '/settings/profile';
  static const String serviceAreas = '/settings/service-areas';

  // More Navigation Screen
  static const String moreMenu = '/more';
}
