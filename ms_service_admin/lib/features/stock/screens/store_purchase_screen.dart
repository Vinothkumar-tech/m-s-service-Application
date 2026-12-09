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
import '../../../shared/widgets/app_filter_button.dart';
import '../../../shared/widgets/app_search_bar.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../controllers/stock_controller.dart';
import '../models/stock_model.dart';
import 'add_supplier_dialog.dart';
import 'edit_stock_dialog.dart';
import 'allocate_stock_dialog.dart';

class StorePurchaseScreen extends ConsumerStatefulWidget {
  const StorePurchaseScreen({super.key});

  @override
  ConsumerState<StorePurchaseScreen> createState() => _StorePurchaseScreenState();
}

class _StorePurchaseScreenState extends ConsumerState<StorePurchaseScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  final _techSearchController = TextEditingController();
  String _searchQuery = '';
  String _techSearchQuery = '';
  String _selectedCategory = 'All';

  final List<String> _categories = ['All', 'Electrical', 'Mechanical', 'General'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    _techSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stockState = ref.watch(stockControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Store & Purchase Management'),
        actions: [
          IconButton(
            tooltip: 'Refresh Inventory',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.read(stockControllerProvider.notifier).loadAll(),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          labelStyle: AppTextStyles.h4,
          tabAlignment: TabAlignment.start,
          tabs: [
            Tab(
              icon: const Icon(Icons.inventory_2_outlined, size: 20),
              text: 'Store Stock (${stockState.stocks.length})',
            ),
            Tab(
              icon: const Icon(Icons.engineering_outlined, size: 20),
              text: 'Technician Stocks (${stockState.technicianStocks.length})',
            ),
            Tab(
              icon: const Icon(Icons.shopping_bag_outlined, size: 20),
              text: 'Purchases (${stockState.purchases.length})',
            ),
            Tab(
              icon: const Icon(Icons.local_shipping_outlined, size: 20),
              text: 'Suppliers (${stockState.suppliers.length})',
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Header Metrics Card
          _buildMetricsOverview(stockState),

          // Tab views
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildStockInventoryTab(stockState),
                _buildTechnicianStocksTab(stockState),
                _buildPurchasesTab(stockState),
                _buildSuppliersTab(stockState),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: _buildFab(),
    );
  }

  Widget? _buildFab() {
    return AnimatedBuilder(
      animation: _tabController,
      builder: (context, _) {
        if (_tabController.index == 0 || _tabController.index == 2) {
          return FloatingActionButton.extended(
            heroTag: 'add_purchase_fab',
            onPressed: () => Navigator.pushNamed(context, RouteNames.addPurchase),
            icon: const Icon(Icons.add_shopping_cart, color: Colors.white),
            label: const Text('Inward Stock / Purchase', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            backgroundColor: AppColors.primary,
          );
        } else if (_tabController.index == 1) {
          return FloatingActionButton.extended(
            heroTag: 'issue_tech_stock_fab',
            onPressed: () => showDialog(
              context: context,
              builder: (_) => const AllocateStockDialog(),
            ),
            icon: const Icon(Icons.outbox, color: Colors.white),
            label: const Text('Issue Stock to Tech', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            backgroundColor: AppColors.info,
          );
        } else {
          return FloatingActionButton.extended(
            heroTag: 'add_supplier_fab',
            onPressed: () => showDialog(
              context: context,
              builder: (_) => const AddSupplierDialog(),
            ),
            icon: const Icon(Icons.person_add_alt_1, color: Colors.white),
            label: const Text('Add Supplier', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            backgroundColor: AppColors.secondary,
          );
        }
      },
    );
  }

  Widget _buildMetricsOverview(StockState state) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimensions.base,
        vertical: AppDimensions.sm,
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            SizedBox(
              width: 140,
              child: _metricTile(
                label: 'Store Spares',
                value: '${state.totalStockItems} pcs',
                icon: Icons.all_inbox_rounded,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: AppDimensions.xs),
            SizedBox(
              width: 140,
              child: _metricTile(
                label: 'Tech Stock',
                value: '${state.totalTechnicianStockItems} pcs',
                icon: Icons.engineering_outlined,
                color: AppColors.info,
              ),
            ),
            const SizedBox(width: AppDimensions.xs),
            SizedBox(
              width: 140,
              child: _metricTile(
                label: 'Low Stock',
                value: '${state.lowStockItemsCount} items',
                icon: Icons.warning_amber_rounded,
                color: state.lowStockItemsCount > 0 ? AppColors.warning : AppColors.success,
              ),
            ),
            const SizedBox(width: AppDimensions.xs),
            SizedBox(
              width: 155,
              child: _metricTile(
                label: 'Store Value',
                value: CurrencyFormatter.format(state.totalStockValue),
                icon: Icons.account_balance_wallet_outlined,
                color: AppColors.success,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricTile({
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTextStyles.h4.copyWith(
                fontWeight: FontWeight.bold,
                color: color,
              ),
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TAB 1: STORE STOCK INVENTORY
  // ==========================================
  Widget _buildStockInventoryTab(StockState state) {
    final filtered = state.stocks.where((item) {
      final matchesQuery = _searchQuery.isEmpty ||
          item.partName.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          item.partNumber.toLowerCase().contains(_searchQuery.toLowerCase());
      if (!matchesQuery) return false;
      if (_selectedCategory == 'All') return true;
      return item.category.toLowerCase() == _selectedCategory.toLowerCase();
    }).toList();

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.base,
            vertical: AppDimensions.sm,
          ),
          child: Column(
            children: [
              AppSearchBar(
                controller: _searchController,
                hintText: 'Search spare parts by name, part #...',
                onChanged: (val) => setState(() => _searchQuery = val),
              ),
              const SizedBox(height: AppDimensions.sm),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: _categories.map((c) {
                    return AppFilterButton(
                      label: c,
                      isSelected: _selectedCategory == c,
                      onTap: () => setState(() => _selectedCategory = c),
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
                  title: 'No Spare Parts Found',
                  description: 'No components match your search in the store.',
                  icon: Icons.inventory_2_outlined,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.base,
                    AppDimensions.base,
                    AppDimensions.base,
                    80,
                  ),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return _buildStockItemCard(item);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildStockItemCard(StockItemModel item) {
    final isLow = item.quantity <= item.minimumQuantity;
    final isOut = item.quantity <= 0;

    Color badgeColor = AppColors.success;
    if (isOut) {
      badgeColor = AppColors.error;
    } else if (isLow) {
      badgeColor = AppColors.warning;
    }

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                child: Icon(
                  Icons.precision_manufacturing_outlined,
                  color: badgeColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.partName, style: AppTextStyles.h4),
                    const SizedBox(height: 2),
                    Text(
                      'Part #${item.partNumber} • Category: ${item.category}',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              StatusChip(status: item.status),
            ],
          ),
          const Divider(height: AppDimensions.base),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Current Available Stock', style: AppTextStyles.caption),
                  Row(
                    children: [
                      Text(
                        '${item.quantity} Units',
                        style: AppTextStyles.h3.copyWith(
                          color: isOut ? AppColors.error : AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (isLow && !isOut) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'Low Stock',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: AppColors.warning,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Selling Unit Price', style: AppTextStyles.caption),
                  Text(
                    CurrencyFormatter.format(item.unitPrice),
                    style: AppTextStyles.h4.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: AppDimensions.base),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Min. Alert: ${item.minimumQuantity} units',
                style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.edit_note, size: 18),
                label: const Text('Edit Stock'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  ),
                ),
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => EditStockDialog(item: item),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TAB 2: TECHNICIAN STOCKS
  // ==========================================
  Widget _buildTechnicianStocksTab(StockState state) {
    final filtered = state.technicianStocks.where((ts) {
      if (_techSearchQuery.isEmpty) return true;
      final q = _techSearchQuery.toLowerCase();
      return ts.technicianName.toLowerCase().contains(q) ||
          ts.partName.toLowerCase().contains(q) ||
          ts.partNumber.toLowerCase().contains(q) ||
          ts.technicianMobile.contains(q);
    }).toList();

    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.base,
            vertical: AppDimensions.sm,
          ),
          child: Column(
            children: [
              AppSearchBar(
                controller: _techSearchController,
                hintText: 'Search technician, mobile, spare part...',
                onChanged: (val) => setState(() => _techSearchQuery = val),
              ),
              const SizedBox(height: AppDimensions.xs),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${filtered.length} Tech Stock Records',
                    style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.outbox, size: 16),
                    label: const Text('Issue Stock to Tech'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.info,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      ),
                    ),
                    onPressed: () => showDialog(
                      context: context,
                      builder: (_) => const AllocateStockDialog(),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: filtered.isEmpty
              ? AppEmptyState(
                  title: 'No Technician Stock Allocated',
                  description: 'No field technicians currently hold allocated spare parts. Tap "Issue Stock" to allocate parts from Store.',
                  icon: Icons.engineering_outlined,
                  action: ElevatedButton.icon(
                    icon: const Icon(Icons.outbox),
                    label: const Text('Issue Stock to Technician'),
                    onPressed: () => showDialog(
                      context: context,
                      builder: (_) => const AllocateStockDialog(),
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.base,
                    AppDimensions.base,
                    AppDimensions.base,
                    80,
                  ),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                  itemBuilder: (context, index) {
                    final ts = filtered[index];
                    return _buildTechnicianStockCard(ts);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildTechnicianStockCard(TechnicianStockModel ts) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.info.withValues(alpha: 0.15),
                child: Text(
                  ts.technicianName.isNotEmpty ? ts.technicianName[0].toUpperCase() : 'T',
                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.info),
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            ts.technicianName,
                            style: AppTextStyles.h4,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.infoLight.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'Tech #${ts.technicianId}',
                            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.info),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      ts.technicianMobile.isNotEmpty ? '📞 ${ts.technicianMobile}' : 'Field Technician',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.successLight.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                  border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.handyman, size: 14, color: AppColors.success),
                    const SizedBox(width: 4),
                    Text(
                      '${ts.quantity} in Hand',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.success,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: AppDimensions.base),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ts.partName, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
                  Text(
                    'Code: ${ts.partNumber} • Category: ${ts.category}',
                    style: AppTextStyles.caption,
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('Value per unit', style: AppTextStyles.caption),
                  Text(
                    CurrencyFormatter.format(ts.unitPrice),
                    style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.sm),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Updated: ${DateFormatter.formatDate(ts.lastUpdated ?? DateTime.now())}',
                style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.replay, size: 14),
                    label: const Text('Return to Store', style: TextStyle(fontSize: 11)),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => _showReturnStockDialog(ts),
                  ),
                  const SizedBox(width: 6),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.add, size: 14),
                    label: const Text('Issue More', style: TextStyle(fontSize: 11)),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => showDialog(
                      context: context,
                      builder: (_) => AllocateStockDialog(
                        preselectedTechnicianId: ts.technicianId,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showReturnStockDialog(TechnicianStockModel ts) {
    final qtyController = TextEditingController(text: '1');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        ),
        title: Row(
          children: [
            const Icon(Icons.replay, color: AppColors.primary),
            const SizedBox(width: 8),
            const Text('Return Stock to Store', style: AppTextStyles.h3),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Return ${ts.partName} from ${ts.technicianName} back to Store Inventory.',
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: AppDimensions.sm),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Current held quantity: ${ts.quantity} units',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            AppTextField(
              label: 'Return Quantity',
              controller: qtyController,
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final qty = int.tryParse(qtyController.text.trim()) ?? 1;
              if (qty <= 0 || qty > ts.quantity) {
                SnackbarHelper.showError(ctx, 'Enter valid quantity between 1 and ${ts.quantity}');
                return;
              }
              Navigator.pop(ctx);
              final success = await ref
                  .read(stockControllerProvider.notifier)
                  .returnStockFromTechnician(
                    technicianStockId: ts.technicianStockId,
                    quantity: qty,
                  );
              if (mounted) {
                if (success) {
                  SnackbarHelper.showSuccess(context, 'Returned $qty units back to Store successfully!');
                } else {
                  SnackbarHelper.showError(context, 'Failed to return stock');
                }
              }
            },
            child: const Text('Confirm Return'),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // TAB 3: PURCHASES / INWARD ORDERS
  // ==========================================
  Widget _buildPurchasesTab(StockState state) {
    if (state.purchases.isEmpty) {
      return const AppEmptyState(
        title: 'No Purchase Orders',
        description: 'No purchase or stock inward records found. Tap below to inward new stock.',
        icon: Icons.shopping_cart_outlined,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.base,
        AppDimensions.base,
        AppDimensions.base,
        80,
      ),
      itemCount: state.purchases.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
      itemBuilder: (context, index) {
        final po = state.purchases[index];
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.receipt_long, size: 18, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Text(po.purchaseId, style: AppTextStyles.h4),
                    ],
                  ),
                  StatusChip(status: po.status),
                ],
              ),
              const SizedBox(height: AppDimensions.sm),
              Text(po.supplierName, style: AppTextStyles.h4),
              Text(
                'Inv: ${po.invoiceNumber} • Date: ${DateFormatter.formatDate(po.purchaseDate)}',
                style: AppTextStyles.caption,
              ),
              if (po.items.isNotEmpty) ...[
                const SizedBox(height: AppDimensions.sm),
                Container(
                  padding: const EdgeInsets.all(AppDimensions.sm),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  ),
                  child: Column(
                    children: po.items.map((it) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${it.partName} x ${it.quantity}', style: AppTextStyles.bodySmall),
                            Text(CurrencyFormatter.format(it.totalPrice), style: AppTextStyles.caption),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
              const Divider(height: AppDimensions.base),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${po.totalItemsCount} Total Parts Received',
                    style: AppTextStyles.caption,
                  ),
                  Text(
                    CurrencyFormatter.format(po.totalAmount),
                    style: AppTextStyles.h3.copyWith(color: AppColors.success),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // ==========================================
  // TAB 3: SUPPLIERS DIRECTORY
  // ==========================================
  Widget _buildSuppliersTab(StockState state) {
    if (state.suppliers.isEmpty) {
      return const AppEmptyState(
        title: 'No Suppliers Added',
        description: 'Add your spare parts vendors and component suppliers.',
        icon: Icons.local_shipping_outlined,
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppDimensions.base,
        AppDimensions.base,
        AppDimensions.base,
        80,
      ),
      itemCount: state.suppliers.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
      itemBuilder: (context, index) {
        final sup = state.suppliers[index];
        return AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    ),
                    child: const Icon(Icons.storefront_outlined, color: AppColors.secondary, size: 20),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(sup.supplierName, style: AppTextStyles.h4),
                        if (sup.contactPerson.isNotEmpty)
                          Text('Contact: ${sup.contactPerson}', style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(sup.supplierId, style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const Divider(height: AppDimensions.base),
              Row(
                children: [
                  const Icon(Icons.phone_outlined, size: 16, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Text(sup.mobile, style: AppTextStyles.bodySmall),
                  if (sup.email.isNotEmpty) ...[
                    const SizedBox(width: 16),
                    const Icon(Icons.email_outlined, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(child: Text(sup.email, style: AppTextStyles.caption, overflow: TextOverflow.ellipsis)),
                  ],
                ],
              ),
              if (sup.address.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 16, color: AppColors.textSecondary),
                    const SizedBox(width: 6),
                    Expanded(child: Text(sup.address, style: AppTextStyles.caption, overflow: TextOverflow.ellipsis)),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
