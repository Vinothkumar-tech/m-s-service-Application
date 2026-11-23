import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/app_link_helper.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_filter_button.dart';
import '../../../shared/widgets/app_search_bar.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../../shared/widgets/status_chip.dart';
import '../controllers/customer_controller.dart';
import '../models/customer_model.dart';

class CustomerListScreen extends ConsumerStatefulWidget {
  final bool showBackButton;

  const CustomerListScreen({super.key, this.showBackButton = false});

  @override
  ConsumerState<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends ConsumerState<CustomerListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'All';

  final List<String> _filters = ['All', 'Active', 'Inactive', 'AC Service', 'RO Service'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _confirmDelete(CustomerModel customer) async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Delete Customer',
      message: 'Are you sure you want to delete customer record for "${customer.name}"? This cannot be undone.',
      confirmLabel: 'Delete',
      confirmColor: AppColors.error,
    );

    if (confirmed == true && mounted) {
      ref.read(customerControllerProvider.notifier).deleteCustomer(customer.id);
      SnackbarHelper.showSuccess(context, 'Customer deleted successfully');
    }
  }

  @override
  Widget build(BuildContext context) {
    final allCustomers = ref.watch(customerControllerProvider);

    final filtered = allCustomers.where((c) {
      final matchesSearch = _searchQuery.isEmpty ||
          c.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          c.mobile.contains(_searchQuery) ||
          c.city.toLowerCase().contains(_searchQuery.toLowerCase());

      if (!matchesSearch) return false;

      if (_selectedFilter == 'All') return true;
      if (_selectedFilter == 'Active') return c.status == 'Active';
      if (_selectedFilter == 'Inactive') return c.status == 'Inactive';
      return c.serviceType.toLowerCase().contains(_selectedFilter.toLowerCase());
    }).toList();

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Customer Directory'),
        automaticallyImplyLeading: widget.showBackButton,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload from Database',
            onPressed: () => ref.read(customerControllerProvider.notifier).loadCustomers(),
          ),
          IconButton(
            icon: const Icon(Icons.person_add_alt_1_outlined),
            tooltip: 'Add Customer',
            onPressed: () => Navigator.pushNamed(context, RouteNames.customerAdd),
          ),
          PopupMenuButton<String>(
            tooltip: 'More Options',
            onSelected: (val) async {
              if (val == 'clear_demo') {
                final confirm = await ConfirmationDialog.show(
                  context: context,
                  title: 'Clear Demo Customers',
                  message: 'Remove placeholder demo customers from view and MySQL database?',
                  confirmLabel: 'Clear Demo Data',
                  confirmColor: AppColors.error,
                );
                if (confirm == true && context.mounted) {
                  await ref.read(customerControllerProvider.notifier).clearDemoCustomers();
                  if (context.mounted) {
                    SnackbarHelper.showSuccess(context, 'Demo customers cleared successfully');
                  }
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'clear_demo',
                child: Row(
                  children: [
                    Icon(Icons.cleaning_services_outlined, size: 18, color: AppColors.error),
                    SizedBox(width: 8),
                    Text('Clear Demo Customers', style: TextStyle(color: AppColors.error)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          // Search & Filter header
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
                  hintText: 'Search by customer name, mobile or city...',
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
                    children: _filters.map((filter) {
                      return AppFilterButton(
                        label: filter,
                        isSelected: _selectedFilter == filter,
                        onTap: () {
                          setState(() {
                            _selectedFilter = filter;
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

          // Customer List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(customerControllerProvider.notifier).loadCustomers(),
              child: filtered.isEmpty
                  ? SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Padding(
                        padding: const EdgeInsets.only(top: 80),
                        child: AppEmptyState(
                          title: 'No Customers Found',
                          description: _searchQuery.isNotEmpty
                              ? 'No customer matched your search criteria.'
                              : 'No customer records available.',
                          icon: Icons.person_off_outlined,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppDimensions.base),
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                    itemBuilder: (context, index) {
                      final customer = filtered[index];
                      return AppCard(
                        onTap: () => Navigator.pushNamed(
                          context,
                          RouteNames.customerDetail,
                          arguments: customer,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 20,
                                        backgroundColor: theme.colorScheme.primaryContainer,
                                        child: Text(
                                          customer.name.isNotEmpty ? customer.name.substring(0, 1) : 'C',
                                          style: AppTextStyles.h4.copyWith(color: theme.colorScheme.primary),
                                        ),
                                      ),
                                      const SizedBox(width: AppDimensions.md),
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
                                                  customer.name,
                                                  style: AppTextStyles.h4,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                                                    borderRadius: BorderRadius.circular(4),
                                                    border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.25)),
                                                  ),
                                                  child: Text(
                                                    customer.id.startsWith('CUST-') ? customer.id : 'CUST-${customer.id}',
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.bold,
                                                      color: theme.colorScheme.primary,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Text(customer.mobile, style: AppTextStyles.caption),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusChip(status: customer.status),
                              ],
                            ),
                            const SizedBox(height: AppDimensions.md),
                            Row(
                              children: [
                                const Icon(Icons.location_on_outlined, size: 16, color: AppColors.textMuted),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    customer.address,
                                    style: AppTextStyles.bodySmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppDimensions.sm),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    customer.serviceType,
                                    style: AppTextStyles.caption.copyWith(
                                      color: theme.colorScheme.primary,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.phone_outlined, size: 18, color: AppColors.success),
                                      tooltip: 'Call Customer (${customer.mobile})',
                                      padding: const EdgeInsets.all(6),
                                      constraints: const BoxConstraints(),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => AppLinkHelper.makePhoneCall(customer.mobile),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.chat_outlined, size: 18, color: Color(0xFF25D366)),
                                      tooltip: 'WhatsApp Customer',
                                      padding: const EdgeInsets.all(6),
                                      constraints: const BoxConstraints(),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => AppLinkHelper.openWhatsApp(
                                        customer.mobile,
                                        'Hello ${customer.name}, greeting from MS Service Solutions regarding your ${customer.serviceType}.',
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, size: 18),
                                      padding: const EdgeInsets.all(6),
                                      constraints: const BoxConstraints(),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => Navigator.pushNamed(
                                        context,
                                        RouteNames.customerEdit,
                                        arguments: customer,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                                      padding: const EdgeInsets.all(6),
                                      constraints: const BoxConstraints(),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => _confirmDelete(customer),
                                    ),
                                    const Icon(Icons.chevron_right, size: 18, color: AppColors.textMuted),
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
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_add_customer',
        onPressed: () => Navigator.pushNamed(context, RouteNames.customerAdd),
        backgroundColor: theme.colorScheme.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
