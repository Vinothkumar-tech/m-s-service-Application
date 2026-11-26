import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_search_bar.dart';
import '../../../shared/widgets/status_chip.dart';
import '../controllers/order_controller.dart';
import '../models/order_model.dart';

class MyOrdersScreen extends ConsumerStatefulWidget {
  final void Function(int tabIndex)? onTabSwitch;

  const MyOrdersScreen({super.key, this.onTabSwitch});

  @override
  ConsumerState<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends ConsumerState<MyOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allOrders = ref.watch(orderControllerProvider);
    final activeOrders = allOrders
        .where((o) => o.status != 'Completed' && o.status != 'Cancelled')
        .where((o) => _matchesSearch(o))
        .toList();
    final pastOrders = allOrders
        .where((o) => o.status == 'Completed' || o.status == 'Cancelled')
        .where((o) => _matchesSearch(o))
        .toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Service Requests'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload Status from Backend',
            onPressed: () => ref.read(orderControllerProvider.notifier).loadOrders(),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: AppColors.primary,
              unselectedLabelColor: AppColors.textSecondary,
              indicatorColor: AppColors.primary,
              indicatorWeight: 3,
              labelStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
              tabs: [
                Tab(text: 'Active (${activeOrders.length})'),
                Tab(text: 'Past History (${pastOrders.length})'),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(AppDimensions.base, AppDimensions.base, AppDimensions.base, AppDimensions.xs),
            child: AppSearchBar(
              controller: _searchController,
              hint: 'Search by Order ID or appliance...',
              onChanged: (val) => setState(() => _searchQuery = val.trim().toLowerCase()),
              onClear: () => setState(() => _searchQuery = ''),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(orderControllerProvider.notifier).loadOrders(),
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildOrderList(activeOrders, isActiveList: true),
                  _buildOrderList(pastOrders, isActiveList: false),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _matchesSearch(OrderModel order) {
    if (_searchQuery.isEmpty) return true;
    return order.id.toLowerCase().contains(_searchQuery) ||
        order.serviceType.toLowerCase().contains(_searchQuery) ||
        order.description.toLowerCase().contains(_searchQuery) ||
        (order.technicianName?.toLowerCase().contains(_searchQuery) ?? false);
  }

  Widget _buildOrderList(List<OrderModel> orders, {required bool isActiveList}) {
    if (orders.isEmpty) {
      return AppEmptyState(
        icon: isActiveList ? Icons.assignment_outlined : Icons.history,
        title: isActiveList ? 'No Active Service Requests' : 'No Past Requests Found',
        message: isActiveList
            ? 'Need appliance maintenance? Book an appointment today.'
            : 'Your completed services will appear here.',
        actionLabel: isActiveList ? 'Book a Service' : null,
        onAction: isActiveList ? () => widget.onTabSwitch?.call(1) : null,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppDimensions.base),
      itemCount: orders.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.md),
      itemBuilder: (context, index) {
        final order = orders[index];
        return _buildOrderCard(order);
      },
    );
  }

  Widget _buildOrderCard(OrderModel order) {
    return AppCard(
      padding: const EdgeInsets.all(AppDimensions.base),
      onTap: () => Navigator.pushNamed(context, RouteNames.orderTracking, arguments: order),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Order ID and Status
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                order.id,
                style: AppTextStyles.label.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              StatusChip(status: order.status),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),

          // Service Title
          Text(order.serviceType, style: AppTextStyles.h4),
          const SizedBox(height: 2),
          Text(
            order.description,
            style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppDimensions.sm),

          // Appointment Schedule
          Row(
            children: [
              const Icon(Icons.calendar_today_outlined, size: 14, color: AppColors.textMuted),
              const SizedBox(width: 4),
              Text(
                '${DateFormatter.formatDate(order.scheduledDate)} • ${order.scheduledTime}',
                style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w500),
              ),
            ],
          ),
          const Divider(height: AppDimensions.lg),

          // Technician Info and Action
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              if (order.technicianName != null) ...[
                Expanded(
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: AppColors.primaryContainer,
                        child: Text(
                          order.technicianName!.substring(0, 1),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.technicianName!,
                              style: AppTextStyles.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              '${order.technicianRating ?? 4.8} ★ Specialist',
                              style: AppTextStyles.caption.copyWith(fontSize: 10),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                Expanded(
                  child: Text(
                    'Assigning technician...',
                    style: AppTextStyles.caption.copyWith(color: AppColors.warning, fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
              const SizedBox(width: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  CurrencyFormatter.format(order.grandTotal),
                  style: AppTextStyles.h4.copyWith(color: AppColors.primary),
                ),
              ),
            ],
          ),
          if ((order.billId != null && order.billId!.isNotEmpty || order.status.toLowerCase().contains('completed')) && !order.isPaid) ...[
            const SizedBox(height: AppDimensions.sm),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                border: Border.all(color: const Color(0xFFBBF7D0)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.flash_on_rounded, color: AppColors.success, size: 16),
                      const SizedBox(width: 4),
                      Text(
                        'Bill Ready: ${CurrencyFormatter.format(order.grandTotal)}',
                        style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold, color: Color(0xFF15803D)),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text(
                      'Pay Now ➔',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
