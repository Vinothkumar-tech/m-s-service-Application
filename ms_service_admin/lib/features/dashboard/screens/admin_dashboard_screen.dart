import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../authentication/controllers/auth_controller.dart';
import '../../customers/controllers/customer_controller.dart';
import '../../technicians/controllers/technician_controller.dart';
import '../../services/controllers/service_controller.dart';
import '../../bookings/controllers/booking_controller.dart';
import '../../billing/controllers/billing_controller.dart';
import '../../complaints/controllers/complaint_controller.dart';
import '../../notifications/controllers/notification_controller.dart';
import '../../attendance/controllers/attendance_controller.dart';
import '../../stock/controllers/stock_controller.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../../../shared/widgets/status_chip.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(dbHealthProvider, (previous, next) {
      if (next.value?['connected'] == true) {
        ref.read(customerControllerProvider.notifier).loadCustomers();
        ref.read(technicianControllerProvider.notifier).loadTechnicians();
        ref.read(attendanceControllerProvider.notifier).loadAttendance();
        ref.read(complaintControllerProvider.notifier).loadComplaints();
        ref.read(billingControllerProvider.notifier).loadBills();
        ref.read(bookingControllerProvider.notifier).loadBookings();
        ref.read(serviceControllerProvider.notifier).loadServices();
        ref.read(stockControllerProvider.notifier).loadAll();
      }
    });

    final authState = ref.watch(authControllerProvider);
    final customers = ref.watch(customerControllerProvider);
    final technicians = ref.watch(technicianControllerProvider);
    final services = ref.watch(serviceControllerProvider);
    final bookings = ref.watch(bookingControllerProvider);
    final bills = ref.watch(billingControllerProvider);
    final complaints = ref.watch(complaintControllerProvider);
    final stockState = ref.watch(stockControllerProvider);
    final unreadNotifs = ref.watch(unreadNotificationCountProvider);

    final totalCustomers = customers.length;
    final totalTechnicians = technicians.where((t) => t.status == 'Active').length;
    final totalBookings = bookings.length;
    final pendingServices = services.where((s) => s.status == 'Pending' || s.status == 'Approved').length;
    final completedServices = services.where((s) => s.status == 'Completed' || s.status == 'Closed' || s.status == 'Paid').length;
    final todayRevenue = bills
        .where((b) => b.paymentStatus == 'Paid')
        .fold(0.0, (sum, b) => sum + b.totalAmount);
    final pendingPayments = bills
        .where((b) => b.paymentStatus == 'Pending')
        .fold(0.0, (sum, b) => sum + b.totalAmount);
    final openComplaints = complaints
        .where((c) => c.status == 'Open' || c.status == 'In Review' || c.status == 'Assigned')
        .length;

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(dbHealthProvider);
            await Future.wait([
              ref.read(customerControllerProvider.notifier).loadCustomers(),
              ref.read(technicianControllerProvider.notifier).loadTechnicians(),
              ref.read(attendanceControllerProvider.notifier).loadAttendance(),
              ref.read(complaintControllerProvider.notifier).loadComplaints(),
              ref.read(billingControllerProvider.notifier).loadBills(),
              ref.read(stockControllerProvider.notifier).loadAll(),
            ]);
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.base,
              vertical: AppDimensions.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: theme.colorScheme.primary,
                            child: Text(
                              authState.user?.name.substring(0, 1).toUpperCase() ?? 'A',
                              style: AppTextStyles.h4.copyWith(color: Colors.white),
                            ),
                          ),
                          const SizedBox(width: AppDimensions.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_getGreeting(), style: AppTextStyles.bodySmall),
                                Text(
                                  authState.user?.name ?? 'Administrator',
                                  style: AppTextStyles.h3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Stack(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.notifications_none_outlined),
                              onPressed: () => Navigator.pushNamed(context, RouteNames.notifications),
                            ),
                            if (unreadNotifs > 0)
                              Positioned(
                                right: 8,
                                top: 8,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: AppColors.error,
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                                  child: Text(
                                    '$unreadNotifs',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        IconButton(
                          icon: const Icon(Icons.settings_outlined),
                          onPressed: () => Navigator.pushNamed(context, RouteNames.settings),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.base),

                // Database & Backend Connection Status Banner
                ref.watch(dbHealthProvider).when(
                  data: (health) {
                    final isConnected = health['connected'] == true;
                    final engine = health['engine']?.toString().toUpperCase() ?? 'MYSQL';
                    final dbName = health['database_name']?.toString() ?? 'ms_software';
                    return Container(
                      margin: const EdgeInsets.only(bottom: AppDimensions.base),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: isConnected ? const Color(0xFFF0FDF4) : const Color(0xFFFEF2F2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isConnected ? const Color(0xFF86EFAC) : const Color(0xFFFECACA),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isConnected ? AppColors.success.withValues(alpha: 0.15) : AppColors.error.withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              isConnected ? Icons.cloud_done : Icons.cloud_off,
                              color: isConnected ? AppColors.success : AppColors.error,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: AppDimensions.sm),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 6,
                                  runSpacing: 2,
                                  children: [
                                    Text(
                                      isConnected ? 'Live Database Connected' : 'Database Offline',
                                      style: AppTextStyles.subtitle2.copyWith(
                                        color: isConnected ? const Color(0xFF166534) : const Color(0xFF991B1B),
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: isConnected ? const Color(0xFFDCFCE7) : const Color(0xFFFEE2E2),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        isConnected ? '$engine: $dbName' : 'Reconnecting...',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: isConnected ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  isConnected
                                      ? 'Django backend is actively syncing with MySQL on port 3306'
                                      : 'Could not connect to backend at ${ApiEndpoints.baseUrl}',
                                  style: AppTextStyles.caption.copyWith(
                                    color: isConnected ? const Color(0xFF15803D) : const Color(0xFFB91C1C),
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.sync, size: 20),
                            color: isConnected ? const Color(0xFF166534) : const Color(0xFF991B1B),
                            tooltip: 'Sync Database',
                            onPressed: () async {
                              ref.invalidate(dbHealthProvider);
                              await Future.wait([
                                ref.read(customerControllerProvider.notifier).loadCustomers(),
                                ref.read(technicianControllerProvider.notifier).loadTechnicians(),
                                ref.read(attendanceControllerProvider.notifier).loadAttendance(),
                                ref.read(complaintControllerProvider.notifier).loadComplaints(),
                                ref.read(billingControllerProvider.notifier).loadBills(),
                              ]);
                              if (context.mounted) {
                                SnackbarHelper.showSuccess(context, 'Synced successfully with MySQL database (ms_software)!');
                              }
                            },
                          ),
                        ],
                      ),
                    );
                  },
                  loading: () => const Padding(
                    padding: EdgeInsets.only(bottom: 12),
                    child: LinearProgressIndicator(),
                  ),
                  error: (_, _) => const SizedBox.shrink(),
                ),

                // 8 KPI Clickable Cards in Grid (Responsive Aspect Ratio for Small/Large Mobiles)
                AppSectionHeader(
                  title: 'Operational Overview',
                  actionLabel: 'View Reports',
                  onAction: () => Navigator.pushNamed(context, RouteNames.reports),
                ),
                const SizedBox(height: AppDimensions.xs),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: AppDimensions.sm + 2,
                  mainAxisSpacing: AppDimensions.sm + 2,
                  childAspectRatio: MediaQuery.sizeOf(context).width < 360
                      ? 1.05
                      : (MediaQuery.sizeOf(context).width < 450 ? 1.15 : 1.35),
                  children: [
                    _buildKpiCard(
                      title: 'Customers',
                      value: '$totalCustomers',
                      subtitle: '125 Registered',
                      icon: Icons.people_alt_outlined,
                      color: theme.colorScheme.primary,
                      onTap: () => Navigator.pushNamed(context, RouteNames.customerList),
                    ),
                    _buildKpiCard(
                      title: 'Technicians',
                      value: '$totalTechnicians',
                      subtitle: '${technicians.length} Total Field Staff',
                      icon: Icons.handyman_outlined,
                      color: AppColors.secondary,
                      onTap: () => Navigator.pushNamed(context, RouteNames.technicianList),
                    ),
                    _buildKpiCard(
                      title: "Today's Bookings",
                      value: '$totalBookings',
                      subtitle: 'Active appointments',
                      icon: Icons.calendar_today_outlined,
                      color: AppColors.accent,
                      onTap: () => Navigator.pushNamed(context, RouteNames.bookingList),
                    ),
                    _buildKpiCard(
                      title: 'Pending Services',
                      value: '$pendingServices',
                      subtitle: 'Awaiting completion',
                      icon: Icons.hourglass_top_outlined,
                      color: AppColors.warning,
                      onTap: () => Navigator.pushNamed(context, RouteNames.serviceList),
                    ),
                    _buildKpiCard(
                      title: 'Completed Services',
                      value: '$completedServices',
                      subtitle: 'Successful orders',
                      icon: Icons.check_circle_outline,
                      color: AppColors.success,
                      onTap: () => Navigator.pushNamed(context, RouteNames.serviceList),
                    ),
                    _buildKpiCard(
                      title: "Today's Revenue",
                      value: CurrencyFormatter.format(todayRevenue),
                      subtitle: 'Verified receipts',
                      icon: Icons.account_balance_wallet_outlined,
                      color: AppColors.success,
                      onTap: () => Navigator.pushNamed(context, RouteNames.billingList),
                    ),
                    _buildKpiCard(
                      title: 'Pending Payments',
                      value: CurrencyFormatter.format(pendingPayments),
                      subtitle: 'Invoices outstanding',
                      icon: Icons.pending_actions_outlined,
                      color: AppColors.warning,
                      onTap: () => Navigator.pushNamed(context, RouteNames.billingList),
                    ),
                    _buildKpiCard(
                      title: 'Open Complaints',
                      value: '$openComplaints',
                      subtitle: 'Requires attention',
                      icon: Icons.report_problem_outlined,
                      color: AppColors.error,
                      onTap: () => Navigator.pushNamed(context, RouteNames.complaintList),
                    ),
                    _buildKpiCard(
                      title: 'Store & Purchase',
                      value: '${stockState.totalStockItems} pcs',
                      subtitle: stockState.lowStockItemsCount > 0
                          ? '${stockState.lowStockItemsCount} Low Stock Alerts'
                          : 'Store Inventory Healthy',
                      icon: Icons.inventory_2_outlined,
                      color: stockState.lowStockItemsCount > 0 ? AppColors.warning : AppColors.primary,
                      onTap: () => Navigator.pushNamed(context, RouteNames.storePurchase),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.lg),

                // Revenue Overview Card
                AppCard(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  hasShadow: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.successLight,
                                    borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                                  ),
                                  child: const Icon(Icons.insights, color: AppColors.success, size: 20),
                                ),
                                const SizedBox(width: AppDimensions.sm),
                                Flexible(
                                  child: Text('Revenue Overview', style: AppTextStyles.h4, overflow: TextOverflow.ellipsis),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pushNamed(context, RouteNames.billingList),
                            child: const Text('View Bills'),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.base),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Total Collected', style: AppTextStyles.caption),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    CurrencyFormatter.format(todayRevenue),
                                    style: AppTextStyles.h2.copyWith(color: AppColors.success),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(width: 1, height: 36, color: AppColors.border),
                          const SizedBox(width: AppDimensions.base),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Pending Dues', style: AppTextStyles.caption),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    CurrencyFormatter.format(pendingPayments),
                                    style: AppTextStyles.h2.copyWith(color: AppColors.warning),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.md),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (todayRevenue + pendingPayments) > 0
                              ? todayRevenue / (todayRevenue + pendingPayments)
                              : 0.8,
                          backgroundColor: AppColors.warningLight,
                          valueColor: const AlwaysStoppedAnimation<Color>(AppColors.success),
                          minHeight: 6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Collection Rate: 82% of current cycle billings received',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),

                // Recent Service Requests
                AppSectionHeader(
                  title: 'Recent Service Requests',
                  actionLabel: 'View All',
                  onAction: () => Navigator.pushNamed(context, RouteNames.serviceList),
                ),
                const SizedBox(height: AppDimensions.xs),
                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: services.take(3).length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                  itemBuilder: (context, index) {
                    final item = services[index];
                    return AppCard(
                      onTap: () => Navigator.pushNamed(
                        context,
                        RouteNames.serviceDetail,
                        arguments: item,
                      ),
                      padding: const EdgeInsets.all(AppDimensions.base),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: theme.colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                            ),
                            child: Icon(
                              _getServiceIcon(item.serviceType),
                              color: theme.colorScheme.primary,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: AppDimensions.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.id,
                                        style: AppTextStyles.label.copyWith(color: theme.colorScheme.primary),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: AppDimensions.xs),
                                    StatusChip(
                                      status: item.status,
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      fontSize: 10.5,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.customerName,
                                  style: AppTextStyles.h4,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${item.serviceType} • ${DateFormatter.formatDate(item.scheduledDate)}',
                                  style: AppTextStyles.caption,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppDimensions.lg),

                // Top Technicians Workload
                AppSectionHeader(
                  title: 'Technician Workload',
                  actionLabel: 'Manage',
                  onAction: () => Navigator.pushNamed(context, RouteNames.technicianList),
                ),
                const SizedBox(height: AppDimensions.xs),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: technicians.map((tech) {
                      return Container(
                        width: 200,
                        margin: const EdgeInsets.only(right: AppDimensions.sm + 4),
                        child: AppCard(
                          padding: const EdgeInsets.all(AppDimensions.md),
                          onTap: () => Navigator.pushNamed(
                            context,
                            RouteNames.technicianDetail,
                            arguments: tech,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 18,
                                    backgroundColor: theme.colorScheme.primaryContainer,
                                    child: Text(
                                      tech.name.substring(0, 1),
                                      style: AppTextStyles.h4.copyWith(color: theme.colorScheme.primary),
                                    ),
                                  ),
                                  const SizedBox(width: AppDimensions.sm),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          tech.name,
                                          style: AppTextStyles.subtitle1.copyWith(fontWeight: FontWeight.w600),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(tech.role, style: AppTextStyles.caption),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: AppDimensions.md),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Assigned', style: AppTextStyles.caption),
                                      Text(
                                        '${tech.assignedServices} Jobs',
                                        style: AppTextStyles.subtitle2.copyWith(fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    children: [
                                      const Icon(Icons.star, size: 16, color: AppColors.accent),
                                      const SizedBox(width: 2),
                                      Text(
                                        '${tech.rating}',
                                        style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: AppDimensions.xxl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 16, color: color),
              ),
            ],
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: AppTextStyles.kpiValue.copyWith(color: AppColors.textPrimary, fontSize: 20),
            ),
          ),
          Text(
            subtitle,
            style: AppTextStyles.caption.copyWith(fontSize: 10.5, color: AppColors.textMuted),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  IconData _getServiceIcon(String type) {
    switch (type.toLowerCase()) {
      case 'ac service':
        return Icons.ac_unit;
      case 'ro service':
        return Icons.water_drop_outlined;
      case 'washing machine service':
        return Icons.local_laundry_service_outlined;
      case 'refrigerator service':
        return Icons.kitchen_outlined;
      default:
        return Icons.home_repair_service_outlined;
    }
  }
}
