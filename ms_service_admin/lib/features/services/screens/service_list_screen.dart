import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_filter_button.dart';
import '../../../shared/widgets/app_search_bar.dart';
import '../../../shared/widgets/status_chip.dart';
import '../controllers/service_controller.dart';

class ServiceListScreen extends ConsumerStatefulWidget {
  final bool showBackButton;

  const ServiceListScreen({super.key, this.showBackButton = false});

  @override
  ConsumerState<ServiceListScreen> createState() => _ServiceListScreenState();
}

class _ServiceListScreenState extends ConsumerState<ServiceListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedStatus = 'All';

  final List<String> _statusFilters = [
    'All',
    'Pending',
    'Approved',
    'Assigned',
    'On The Way',
    'In Progress',
    'Spare Required',
    'Completed',
    'Closed',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final services = ref.watch(serviceControllerProvider);

    final filtered = services.where((s) {
      final matchesSearch = _searchQuery.isEmpty ||
          s.id.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          s.customerName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          s.serviceType.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          (s.technicianName?.toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);

      if (!matchesSearch) return false;

      if (_selectedStatus == 'All') return true;
      return s.status.toLowerCase() == _selectedStatus.toLowerCase();
    }).toList();

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Service Management'),
        automaticallyImplyLeading: widget.showBackButton,
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.base,
              vertical: AppDimensions.sm + 2,
            ),
            child: Column(
              children: [
                AppSearchBar(
                  controller: _searchController,
                  hintText: 'Search by Order ID, customer, technician...',
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                    });
                  },
                ),
                const SizedBox(height: AppDimensions.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _statusFilters.map((st) {
                      return AppFilterButton(
                        label: st,
                        isSelected: _selectedStatus == st,
                        onTap: () {
                          setState(() {
                            _selectedStatus = st;
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          Expanded(
            child: filtered.isEmpty
                ? const AppEmptyState(
                    title: 'No Service Requests',
                    description: 'No service matches the selected filter.',
                    icon: Icons.assignment_outlined,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppDimensions.base),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                    itemBuilder: (context, index) {
                      final srv = filtered[index];
                      return AppCard(
                        onTap: () => Navigator.pushNamed(
                          context,
                          RouteNames.serviceDetail,
                          arguments: srv,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        srv.id,
                                        style: AppTextStyles.h4.copyWith(color: theme.colorScheme.primary),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        srv.serviceType,
                                        style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusChip(status: srv.status),
                              ],
                            ),
                            const SizedBox(height: AppDimensions.sm),
                            Text(srv.customerName, style: AppTextStyles.h4),
                            Text(srv.customerAddress, style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: AppDimensions.sm),
                            Text(
                              srv.description,
                              style: AppTextStyles.bodySmall,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const Divider(height: AppDimensions.base),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Assigned Technician', style: AppTextStyles.caption),
                                      Text(
                                        srv.technicianName ?? 'Not Assigned',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTextStyles.bodySmall.copyWith(
                                          color: srv.technicianName != null ? AppColors.textPrimary : AppColors.error,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppDimensions.sm),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text('Estimated Charge', style: AppTextStyles.caption),
                                    Text(
                                      CurrencyFormatter.format(srv.grandTotal),
                                      style: AppTextStyles.subtitle1.copyWith(
                                        color: AppColors.success,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
