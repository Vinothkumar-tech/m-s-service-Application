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
import '../../../shared/widgets/status_chip.dart';
import '../controllers/billing_controller.dart';
import '../models/bill_model.dart';
import '../widgets/payment_selection_modal.dart';

class BillsScreen extends ConsumerStatefulWidget {
  const BillsScreen({super.key});

  @override
  ConsumerState<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends ConsumerState<BillsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allBills = ref.watch(billingControllerProvider);
    final unpaidBills = ref.watch(unpaidBillsProvider);
    final paidBills = ref.watch(paidBillsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Bills & Payments'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Bills from Backend',
            onPressed: () => ref.read(billingControllerProvider.notifier).loadBills(),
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
                Tab(text: 'All (${allBills.length})'),
                Tab(text: 'Pending (${unpaidBills.length})'),
                Tab(text: 'Paid (${paidBills.length})'),
              ],
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(billingControllerProvider.notifier).loadBills(),
        child: TabBarView(
          controller: _tabController,
          children: [
            _buildBillList(allBills, 'No invoices found'),
            _buildBillList(unpaidBills, 'No pending payments! All settled.'),
            _buildBillList(paidBills, 'No paid invoices yet'),
          ],
        ),
      ),
    );
  }

  Widget _buildBillList(List<BillModel> bills, String emptyMessage) {
    if (bills.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => ref.read(billingControllerProvider.notifier).loadBills(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: 400,
            child: AppEmptyState(
              icon: Icons.receipt_long_outlined,
              title: 'No Bills to Show',
              message: emptyMessage,
            ),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(AppDimensions.base),
      itemCount: bills.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.md),
      itemBuilder: (context, index) {
        final bill = bills[index];
        final isPending = bill.paymentStatus.toLowerCase() == 'pending';

        return AppCard(
          padding: const EdgeInsets.all(AppDimensions.base),
          onTap: () => Navigator.pushNamed(context, RouteNames.invoiceReceipt, arguments: bill),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    bill.id,
                    style: AppTextStyles.label.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  StatusChip(status: bill.paymentStatus),
                ],
              ),
              const SizedBox(height: AppDimensions.sm),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(bill.serviceType, style: AppTextStyles.h4),
                        const SizedBox(height: 2),
                        Text(
                          'Order: ${bill.orderId} • ${DateFormatter.formatDate(bill.invoiceDate)}',
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    CurrencyFormatter.format(bill.totalAmount),
                    style: AppTextStyles.h3.copyWith(
                      color: isPending ? AppColors.error : AppColors.success,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const Divider(height: AppDimensions.lg),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: bill.paymentMethod != null
                        ? Text(
                            'Paid via ${bill.paymentMethod}',
                            style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          )
                        : const Text(
                            'Due upon completion',
                            style: TextStyle(fontSize: 11, color: AppColors.warning),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isPending ? AppColors.success : AppColors.surfaceVariant,
                      foregroundColor: isPending ? Colors.white : AppColors.textPrimary,
                      elevation: 0,
                      minimumSize: const Size(90, 34),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: () {
                      if (isPending) {
                        PaymentSelectionModal.show(
                          context,
                          orderId: bill.orderId,
                          billId: bill.id,
                          totalAmount: bill.totalAmount,
                          serviceCharge: bill.serviceCharge,
                          sparesTotal: bill.sparesTotal,
                          taxAmount: bill.taxAmount,
                          serviceType: bill.serviceType,
                          onPaymentSuccess: () {
                            ref.read(billingControllerProvider.notifier).loadBills();
                          },
                        );
                      } else {
                        Navigator.pushNamed(
                          context,
                          RouteNames.invoiceReceipt,
                          arguments: bill,
                        );
                      }
                    },
                    child: Text(
                      isPending ? 'Pay Now' : 'Receipt',
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
