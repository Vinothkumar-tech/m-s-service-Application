import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/app_link_helper.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_filter_button.dart';
import '../../../shared/widgets/app_search_bar.dart';
import '../../../shared/widgets/status_chip.dart';
import '../controllers/billing_controller.dart';
import 'share_bill_dialog.dart';

class BillingListScreen extends ConsumerStatefulWidget {
  const BillingListScreen({super.key});

  @override
  ConsumerState<BillingListScreen> createState() => _BillingListScreenState();
}

class _BillingListScreenState extends ConsumerState<BillingListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'All';

  final List<String> _filters = ['All', 'Paid', 'Pending', 'Refunded'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allBills = ref.watch(billingControllerProvider);

    final filtered = allBills.where((b) {
      final matchesSearch = _searchQuery.isEmpty ||
          b.id.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          b.customerName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          b.serviceType.toLowerCase().contains(_searchQuery.toLowerCase());

      if (!matchesSearch) return false;

      if (_selectedFilter == 'All') return true;
      return b.paymentStatus.toLowerCase() == _selectedFilter.toLowerCase();
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Billing & Invoices'),
        actions: [
          IconButton(
            tooltip: 'Add Bill',
            icon: const Icon(Icons.add_circle_outline),
            onPressed: () => Navigator.pushNamed(context, RouteNames.addBill),
          ),
        ],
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
                  hintText: 'Search invoices by ID, customer name...',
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
                    children: _filters.map((f) {
                      return AppFilterButton(
                        label: f,
                        isSelected: _selectedFilter == f,
                        onTap: () {
                          setState(() {
                            _selectedFilter = f;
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
                    title: 'No Invoices Found',
                    description: 'No bills match your current filters.',
                    icon: Icons.receipt_long_outlined,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppDimensions.base),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                    itemBuilder: (context, index) {
                      final bill = filtered[index];
                      return AppCard(
                        onTap: () {
                          final pdfUrl = '${ApiEndpoints.baseUrl}/bills/${bill.id}/pdf/';
                          AppLinkHelper.launchExternalUrl(pdfUrl);
                          SnackbarHelper.showSuccess(context, 'Opening official PDF invoice for #${bill.id}...');
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      const Icon(Icons.picture_as_pdf, size: 18, color: AppColors.error),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          bill.id,
                                          style: AppTextStyles.h4,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.visibility_outlined, size: 18, color: AppColors.primary),
                                      tooltip: 'View Invoice Details',
                                      padding: const EdgeInsets.all(4),
                                      constraints: const BoxConstraints(),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => Navigator.pushNamed(
                                        context,
                                        RouteNames.invoicePreview,
                                        arguments: bill,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.primary),
                                      tooltip: 'Edit Bill Details',
                                      padding: const EdgeInsets.all(4),
                                      constraints: const BoxConstraints(),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => Navigator.pushNamed(
                                        context,
                                        RouteNames.addBill,
                                        arguments: bill,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      icon: const Icon(Icons.share, size: 18, color: AppColors.primary),
                                      tooltip: 'Share Bill with Customer',
                                      padding: const EdgeInsets.all(4),
                                      constraints: const BoxConstraints(),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => ShareBillDialog.show(context, bill),
                                    ),
                                    const SizedBox(width: 4),
                                    StatusChip(status: bill.paymentStatus),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: AppDimensions.sm),
                            Text(
                              bill.customerName,
                              style: AppTextStyles.h4,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${bill.serviceType} • Tech: ${bill.technicianName}',
                              style: AppTextStyles.caption,
                              maxLines: 1,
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
                                      const Text('Invoice Date', style: AppTextStyles.caption),
                                      Text(
                                        DateFormatter.formatDate(bill.invoiceDate),
                                        style: AppTextStyles.bodySmall,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppDimensions.sm),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    const Text('Total Amount', style: AppTextStyles.caption),
                                    Text(
                                      CurrencyFormatter.format(bill.totalAmount),
                                      style: AppTextStyles.h3.copyWith(color: AppColors.success),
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
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'add_bill_fab',
        onPressed: () => Navigator.pushNamed(context, RouteNames.addBill),
        icon: const Icon(Icons.receipt_long, color: Colors.white),
        label: const Text('Create Bill', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: AppColors.primary,
      ),
    );
  }
}
