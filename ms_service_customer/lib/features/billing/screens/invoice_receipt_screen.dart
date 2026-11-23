import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/constants/app_constants.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/app_link_helper.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/status_chip.dart';
import '../controllers/billing_controller.dart';
import '../models/bill_model.dart';

class InvoiceReceiptScreen extends ConsumerStatefulWidget {
  final BillModel bill;

  const InvoiceReceiptScreen({super.key, required this.bill});

  @override
  ConsumerState<InvoiceReceiptScreen> createState() => _InvoiceReceiptScreenState();
}

class _InvoiceReceiptScreenState extends ConsumerState<InvoiceReceiptScreen> {
  late BillModel _currentBill;

  @override
  void initState() {
    super.initState();
    _currentBill = widget.bill;
  }

  void _showPaymentModal() {
    String selectedMethod = 'UPI / Google Pay';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusXl)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: const EdgeInsets.all(AppDimensions.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Select Payment Option', style: AppTextStyles.h3),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Total Payable: ${CurrencyFormatter.format(_currentBill.totalAmount)}',
                style: AppTextStyles.subtitle1.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: AppDimensions.lg),

              _buildPaymentOption(
                title: 'Google Pay / PhonePe / UPI QR',
                subtitle: 'Instant UPI settlement with zero extra fees',
                icon: Icons.qr_code_scanner,
                value: 'UPI / Google Pay',
                groupValue: selectedMethod,
                onTap: () => setModalState(() => selectedMethod = 'UPI / Google Pay'),
              ),
              const SizedBox(height: AppDimensions.sm),

              _buildPaymentOption(
                title: 'Credit or Debit Card',
                subtitle: 'Visa, Mastercard, RuPay',
                icon: Icons.credit_card,
                value: 'Credit / Debit Card',
                groupValue: selectedMethod,
                onTap: () => setModalState(() => selectedMethod = 'Credit / Debit Card'),
              ),
              const SizedBox(height: AppDimensions.sm),

              _buildPaymentOption(
                title: 'Cash on Completion',
                subtitle: 'Pay directly to technician after satisfaction',
                icon: Icons.payments_outlined,
                value: 'Cash on Completion',
                groupValue: selectedMethod,
                onTap: () => setModalState(() => selectedMethod = 'Cash on Completion'),
              ),
              const SizedBox(height: AppDimensions.xl),

              AppButton(
                label: 'Confirm Payment of ${CurrencyFormatter.format(_currentBill.totalAmount)}',
                isFullWidth: true,
                onPressed: () {
                  final txn = 'TXN-${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}';
                  ref.read(billingControllerProvider.notifier).payBill(
                        billId: _currentBill.id,
                        paymentMethod: selectedMethod,
                        transactionId: txn,
                      );

                  setState(() {
                    _currentBill = _currentBill.copyWith(
                      paymentStatus: 'Paid',
                      paymentMethod: selectedMethod,
                      transactionId: txn,
                      paidAt: DateTime.now(),
                    );
                  });

                  Navigator.pop(ctx);
                  SnackbarHelper.showSuccess(
                    context,
                    'Payment successful! Invoice ${_currentBill.id} marked as Paid.',
                  );
                },
              ),
              const SizedBox(height: AppDimensions.md),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaymentOption({
    required String title,
    required String subtitle,
    required IconData icon,
    required String value,
    required String groupValue,
    required VoidCallback onTap,
  }) {
    final isSelected = value == groupValue;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.md),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryContainer.withValues(alpha: 0.4) : Colors.white,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(
            color: isSelected ? AppColors.primary : AppColors.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: isSelected ? AppColors.primary : AppColors.textSecondary),
            const SizedBox(width: AppDimensions.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.label.copyWith(fontWeight: FontWeight.bold)),
                  Text(subtitle, style: AppTextStyles.caption.copyWith(fontSize: 10.5)),
                ],
              ),
            ),
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? AppColors.primary : AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  void _downloadPdf() {
    final pdfUrl = '${ApiEndpoints.baseUrl}/bills/${_currentBill.id}/pdf/';
    AppLinkHelper.launchExternalUrl(pdfUrl);
    SnackbarHelper.showSuccess(context, 'Downloading official PDF Tax Invoice: ${_currentBill.id}...');
  }

  @override
  Widget build(BuildContext context) {
    // Keep synced with state
    final bills = ref.watch(billingControllerProvider);
    try {
      _currentBill = bills.firstWhere((b) => b.id == _currentBill.id);
    } catch (_) {}

    final isPaid = _currentBill.paymentStatus.toLowerCase() == 'paid';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Invoice ${_currentBill.id}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Download PDF Invoice',
            onPressed: _downloadPdf,
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Share',
            onPressed: () {
              final pdfUrl = '${ApiEndpoints.baseUrl}/bills/${_currentBill.id}/pdf/';
              AppLinkHelper.copyToClipboard(pdfUrl);
              SnackbarHelper.showSuccess(context, 'Invoice PDF link copied to clipboard!');
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          children: [
            // Realistic Printable Invoice Card
            Container(
              padding: const EdgeInsets.all(AppDimensions.lg),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Company Letterhead
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            AppConstants.appName,
                            style: AppTextStyles.h2.copyWith(color: AppColors.primary),
                          ),
                          const Text(
                            'Appliance Care & Repair Solutions',
                            style: TextStyle(fontSize: 10, color: AppColors.textSecondary),
                          ),
                          const Text(
                            'GSTIN: 33AAECM1234F1Z5',
                            style: TextStyle(fontSize: 9.5, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                      StatusChip(status: _currentBill.paymentStatus),
                    ],
                  ),
                  const Divider(height: 24),

                  // Invoice Meta
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('INVOICE TO', style: TextStyle(fontSize: 9.5, color: AppColors.textMuted, fontWeight: FontWeight.bold)),
                          Text(_currentBill.customerName, style: AppTextStyles.label),
                          SizedBox(
                            width: 170,
                            child: Text(
                              _currentBill.customerAddress,
                              style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                              maxLines: 2,
                            ),
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('INVOICE DETAILS', style: TextStyle(fontSize: 9.5, color: AppColors.textMuted, fontWeight: FontWeight.bold)),
                          Text(_currentBill.id, style: AppTextStyles.label.copyWith(fontWeight: FontWeight.bold)),
                          Text(
                            'Date: ${DateFormatter.formatDate(_currentBill.invoiceDate)}',
                            style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                          ),
                          Text(
                            'Order: ${_currentBill.orderId}',
                            style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Divider(height: 24),

                  // Line Items
                  Text(
                    'ITEMIZED BREAKDOWN',
                    style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, letterSpacing: 0.8),
                  ),
                  const SizedBox(height: AppDimensions.sm),

                  // Header row
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    color: AppColors.surfaceVariant,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Description', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                        Text('Amount', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),

                  // Service Charge
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${_currentBill.serviceType} (Labor & Diagnostic)', style: AppTextStyles.bodySmall),
                        Text(CurrencyFormatter.format(_currentBill.serviceCharge), style: AppTextStyles.bodySmall),
                      ],
                    ),
                  ),

                  // Spares
                  ..._currentBill.spareParts.map((sp) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${sp.name} (Qty ${sp.quantity})',
                              style: AppTextStyles.bodySmall,
                            ),
                          ),
                          Text(CurrencyFormatter.format(sp.totalPrice), style: AppTextStyles.bodySmall),
                        ],
                      ),
                    );
                  }),

                  const Divider(height: 16),

                  // Calculations
                  _buildInvoiceLine('Subtotal', CurrencyFormatter.format(_currentBill.subtotal)),
                  if (_currentBill.discount > 0)
                    _buildInvoiceLine('Discount Applied', '- ${CurrencyFormatter.format(_currentBill.discount)}', isDiscount: true),
                  _buildInvoiceLine('CGST (9%)', CurrencyFormatter.format(_currentBill.taxAmount / 2)),
                  _buildInvoiceLine('SGST (9%)', CurrencyFormatter.format(_currentBill.taxAmount / 2)),

                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Payable (INR)',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        CurrencyFormatter.format(_currentBill.totalAmount),
                        style: AppTextStyles.h3.copyWith(color: AppColors.primary),
                      ),
                    ],
                  ),

                  if (isPaid) ...[
                    const Divider(height: 24),
                    Container(
                      padding: const EdgeInsets.all(AppDimensions.md),
                      decoration: BoxDecoration(
                        color: AppColors.successLight,
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.check_circle, size: 18, color: AppColors.success),
                              const SizedBox(width: 6),
                              Text(
                                'Payment Settled Successfully',
                                style: AppTextStyles.label.copyWith(color: AppColors.success, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Method: ${_currentBill.paymentMethod ?? 'UPI / Digital'}',
                            style: AppTextStyles.caption.copyWith(color: AppColors.textPrimary),
                          ),
                          if (_currentBill.transactionId != null)
                            Text(
                              'Transaction ID: ${_currentBill.transactionId}',
                              style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                            ),
                          if (_currentBill.paidAt != null)
                            Text(
                              'Paid on: ${DateFormatter.formatDateTime(_currentBill.paidAt!)}',
                              style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            AppButton(
              label: 'Download Official PDF Invoice',
              icon: Icons.picture_as_pdf,
              isFullWidth: true,
              variant: AppButtonVariant.outline,
              onPressed: _downloadPdf,
            ),
            const SizedBox(height: AppDimensions.md),

            if (!isPaid) ...[
              AppButton(
                label: 'Pay Now (${CurrencyFormatter.format(_currentBill.totalAmount)})',
                icon: Icons.lock_outline,
                isFullWidth: true,
                onPressed: _showPaymentModal,
              ),
              const SizedBox(height: AppDimensions.md),
            ],
            const SizedBox(height: AppDimensions.xxl),
          ],
        ),
      ),
    );
  }

  Widget _buildInvoiceLine(String label, String value, {bool isDiscount = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.caption.copyWith(fontSize: 12)),
          Text(
            value,
            style: AppTextStyles.caption.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: isDiscount ? AppColors.success : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
