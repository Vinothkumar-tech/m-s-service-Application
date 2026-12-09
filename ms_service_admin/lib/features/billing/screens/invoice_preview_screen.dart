import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/constants/app_constants.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/app_link_helper.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../technicians/controllers/technician_controller.dart';
import '../controllers/billing_controller.dart';
import '../models/bill_model.dart';
import 'share_bill_dialog.dart';

class InvoicePreviewScreen extends ConsumerStatefulWidget {
  final BillModel bill;

  const InvoicePreviewScreen({super.key, required this.bill});

  @override
  ConsumerState<InvoicePreviewScreen> createState() => _InvoicePreviewScreenState();
}

class _InvoicePreviewScreenState extends ConsumerState<InvoicePreviewScreen> {
  late BillModel current;

  @override
  void initState() {
    super.initState();
    current = widget.bill;
  }

  static String _normalizePaymentMethod(String? raw) {
    if (raw == null || raw.trim().isEmpty) return 'UPI / QR Code';
    final lower = raw.trim().toLowerCase();
    if (lower.contains('cash')) return 'Cash';
    if (lower.contains('card') || lower.contains('pos') || lower.contains('debit') || lower.contains('credit')) return 'Debit/Credit Card';
    if (lower.contains('net') || lower.contains('bank')) return 'Net Banking';
    return 'UPI / QR Code';
  }

  void _verifyPaymentModal(BillModel bill) {
    String selectedMethod = _normalizePaymentMethod(bill.paymentMethod);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusLg)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(modalCtx).viewInsets.bottom,
            left: AppDimensions.base,
            right: AppDimensions.base,
            top: AppDimensions.base,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Confirm Payment Settlement', style: AppTextStyles.h3),
              const SizedBox(height: AppDimensions.xs),
              Text(
                'Settling payment for Bill #${bill.id} - ${CurrencyFormatter.format(bill.totalAmount)}',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: AppDimensions.base),
              DropdownButtonFormField<String>(
                key: ValueKey('verify_payment_$selectedMethod'),
                isExpanded: true,
                initialValue: ['UPI / QR Code', 'Cash', 'Debit/Credit Card', 'Net Banking'].contains(selectedMethod)
                    ? selectedMethod
                    : 'UPI / QR Code',
                decoration: const InputDecoration(
                  labelText: 'Payment Method Received',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(value: 'UPI / QR Code', child: Text('UPI / QR Code')),
                  DropdownMenuItem(value: 'Cash', child: Text('Cash in Hand')),
                  DropdownMenuItem(value: 'Debit/Credit Card', child: Text('Card POS')),
                  DropdownMenuItem(value: 'Net Banking', child: Text('Net Banking')),
                ],
                onChanged: (val) {
                  if (val != null) setModalState(() => selectedMethod = val);
                },
              ),
              const SizedBox(height: AppDimensions.lg),
              AppButton(
                label: 'Confirm & Mark as Paid',
                icon: Icons.check_circle_outline,
                isFullWidth: true,
                onPressed: () {
                  ref.read(billingControllerProvider.notifier).markAsPaid(
                    billId: bill.id,
                    paymentMethod: selectedMethod,
                  );
                  setState(() {
                    current = current.copyWith(
                      paymentStatus: 'Paid',
                      paymentMethod: selectedMethod,
                      paidAt: DateTime.now(),
                    );
                  });
                  Navigator.pop(ctx);
                  SnackbarHelper.showSuccess(context, 'Invoice #${bill.id} marked as Paid');
                },
              ),
              const SizedBox(height: AppDimensions.base),
            ],
          ),
        ),
      ),
    );
  }

  void _handleRefund(BillModel bill) async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Issue Customer Refund?',
      message: 'Are you sure you want to refund ${CurrencyFormatter.format(bill.totalAmount)} for Invoice #${bill.id}?',
      confirmLabel: 'Issue Refund',
      confirmColor: AppColors.error,
    );

    if (confirmed == true && mounted) {
      ref.read(billingControllerProvider.notifier).processRefund(billId: bill.id);
      setState(() {
        current = current.copyWith(paymentStatus: 'Refunded');
      });
      SnackbarHelper.showSuccess(context, 'Refund processed for Invoice #${bill.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Invoice ${current.id}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Bill Details',
            onPressed: () => Navigator.pushNamed(
              context,
              RouteNames.addBill,
              arguments: current,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.picture_as_pdf_outlined),
            tooltip: 'Download PDF Invoice',
            onPressed: () {
              final pdfUrl = '${ApiEndpoints.baseUrl}/bills/${current.id}/pdf/';
              AppLinkHelper.launchExternalUrl(pdfUrl);
              SnackbarHelper.showSuccess(context, 'Opening official PDF tax invoice...');
            },
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Share Invoice',
            onPressed: () => ShareBillDialog.show(context, current),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Invoice Header Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Prominent PDF Tax Invoice Action Banner
                  Container(
                    margin: const EdgeInsets.only(bottom: AppDimensions.base),
                    padding: const EdgeInsets.all(AppDimensions.md),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.picture_as_pdf, color: AppColors.error, size: 28),
                        const SizedBox(width: AppDimensions.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Official Tax Invoice PDF Generated',
                                  style: AppTextStyles.h4.copyWith(color: AppColors.primary)),
                              const Text('Official GST compliant PDF invoice is ready for download & printing.',
                                  style: AppTextStyles.caption),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            minimumSize: Size.zero,
                          ),
                          icon: const Icon(Icons.download, size: 16),
                          label: const Text('Open PDF'),
                          onPressed: () {
                            final pdfUrl = '${ApiEndpoints.baseUrl}/bills/${current.id}/pdf/';
                            AppLinkHelper.launchExternalUrl(pdfUrl);
                            SnackbarHelper.showSuccess(context, 'Opening official PDF tax invoice...');
                          },
                        ),
                      ],
                    ),
                  ),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                              ),
                              child: const Icon(Icons.receipt_long, color: AppColors.primary, size: 24),
                            ),
                            const SizedBox(width: AppDimensions.sm),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(AppConstants.companyName, style: AppTextStyles.h4, maxLines: 1, overflow: TextOverflow.ellipsis),
                                  Text(AppConstants.companyGst, style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      StatusChip(status: current.paymentStatus),
                    ],
                  ),
                  const Divider(height: AppDimensions.lg),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Invoice Number', style: AppTextStyles.caption),
                          Text(current.id, style: AppTextStyles.h4),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Invoice Date', style: AppTextStyles.caption),
                          Text(DateFormatter.formatDate(current.invoiceDate), style: AppTextStyles.bodyMedium),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.base),

                  // Customer Details with Customer ID badge & Call / WhatsApp buttons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Billed To (Customer):', style: AppTextStyles.caption),
                            Text(current.customerName, style: AppTextStyles.h4, maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text(current.customerAddress, style: AppTextStyles.bodySmall, maxLines: 2, overflow: TextOverflow.ellipsis),
                            Text('Mobile: ${current.customerMobile}', style: AppTextStyles.caption),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                          border: Border.all(color: theme.colorScheme.primary.withValues(alpha: 0.3)),
                        ),
                        child: Column(
                          children: [
                            const Text(
                              'CUSTOMER ID',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.8, color: AppColors.textMuted),
                            ),
                            Text(
                              current.customerId.isNotEmpty ? current.customerId : 'CUST-${current.id}',
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: theme.colorScheme.primary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.phone, size: 15),
                          label: const Text('Call Customer', overflow: TextOverflow.ellipsis),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                            textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                          onPressed: () {
                            AppLinkHelper.makePhoneCall(current.customerMobile);
                            SnackbarHelper.showInfo(context, 'Dialing customer ${current.customerName} (${current.customerMobile})...');
                          },
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.chat, size: 15, color: Color(0xFF25D366)),
                          label: const Text('WhatsApp', overflow: TextOverflow.ellipsis),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                            textStyle: const TextStyle(fontSize: 12),
                          ),
                          onPressed: () {
                            final pdfUrl = '${ApiEndpoints.baseUrl}/bills/${current.id}/pdf/';
                            final msg = 'Hello ${current.customerName},\nHere is your official M.S. Service invoice #${current.id} for ${current.serviceType}.\nAmount: ${CurrencyFormatter.format(current.totalAmount)} (${current.paymentStatus}).\nDownload Official PDF Tax Invoice: $pdfUrl\nThank you for choosing M.S. Service Centre!\nHelpline: 9845012345';
                            AppLinkHelper.openWhatsApp(current.customerMobile, msg);
                          },
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: AppDimensions.lg),

                  // Service & Technician Details with Call Technician button
                  Text('Service Details:', style: AppTextStyles.caption),
                  Text('${current.serviceType} (Order: ${current.serviceId})', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Attended by: ${current.technicianName}', style: AppTextStyles.bodyMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text('Technician ID: ${current.technicianId.isNotEmpty ? current.technicianId : "TECH-01"}', style: AppTextStyles.caption),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Builder(builder: (ctx) {
                        final allTechs = ref.watch(technicianControllerProvider);
                        final techMatch = allTechs.where((t) => t.id == current.technicianId || t.name == current.technicianName).firstOrNull;
                        final techPhone = techMatch?.mobile ?? '9845012345';
                        return ElevatedButton.icon(
                          icon: const Icon(Icons.phone_in_talk, size: 14),
                          label: const Text('Call Technician', style: TextStyle(fontSize: 12)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.secondary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          ),
                          onPressed: () {
                            AppLinkHelper.makePhoneCall(techPhone);
                            SnackbarHelper.showInfo(context, 'Dialing technician ${current.technicianName} ($techPhone)...');
                          },
                        );
                      }),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Itemized Bill Table Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Itemized Charges', style: AppTextStyles.h4),
                  const Divider(height: AppDimensions.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Standard Labour & Inspection', style: AppTextStyles.bodyMedium),
                      Text(CurrencyFormatter.format(current.serviceCharge), style: AppTextStyles.bodyMedium),
                    ],
                  ),
                  if (current.spareParts.isNotEmpty) ...[
                    const SizedBox(height: AppDimensions.sm),
                    const Text('Spare Parts Used:', style: AppTextStyles.caption),
                    ...current.spareParts.map((sp) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${sp.name} x ${sp.quantity}', style: AppTextStyles.caption),
                              Text(CurrencyFormatter.format(sp.totalPrice), style: AppTextStyles.caption),
                            ],
                          ),
                        )),
                  ],
                  if (current.discount > 0) ...[
                    const SizedBox(height: AppDimensions.sm),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Special Discount', style: TextStyle(color: AppColors.success, fontSize: 13)),
                        Text('- ${CurrencyFormatter.format(current.discount)}', style: const TextStyle(color: AppColors.success, fontSize: 13)),
                      ],
                    ),
                  ],
                  const Divider(height: AppDimensions.base),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Subtotal', style: AppTextStyles.bodyMedium),
                      Text(CurrencyFormatter.format(current.subTotal), style: AppTextStyles.bodyMedium),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('GST (${current.taxPercentage.toInt()}%)', style: AppTextStyles.caption),
                      Text(CurrencyFormatter.format(current.taxAmount), style: AppTextStyles.caption),
                    ],
                  ),
                  const Divider(height: AppDimensions.base),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Grand Total', style: AppTextStyles.h3),
                      Text(
                        CurrencyFormatter.format(current.totalAmount),
                        style: AppTextStyles.h2.copyWith(color: AppColors.success),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Row(
                    children: [
                      const Icon(Icons.payment, size: 16, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text('Payment Mode: ${current.paymentMethod}', style: AppTextStyles.caption),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Action Buttons
            // 1. Download & View PDF Invoice
            AppButton(
              label: 'Download / View Official PDF Invoice',
              icon: Icons.picture_as_pdf,
              isFullWidth: true,
              onPressed: () {
                final pdfUrl = '${ApiEndpoints.baseUrl}/bills/${current.id}/pdf/';
                AppLinkHelper.launchExternalUrl(pdfUrl);
                SnackbarHelper.showSuccess(context, 'Opening official PDF tax invoice...');
              },
            ),
            const SizedBox(height: AppDimensions.sm),

            // 2. Multi-channel send with PDF (WhatsApp & Gmail)
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.chat, size: 16),
                    label: const Text('WhatsApp Bill'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF25D366),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () {
                      final pdfUrl = '${ApiEndpoints.baseUrl}/bills/${current.id}/pdf/';
                      final msg = '🧾 *M.S. SERVICE OFFICIAL TAX INVOICE*\n'
                          'Invoice No: *${current.id}*\n'
                          'Customer ID: *${current.customerId.isNotEmpty ? current.customerId : "CUST-${current.id}"}*\n'
                          'Customer: ${current.customerName}\n'
                          'Service: ${current.serviceType}\n'
                          'Total Payable: *${CurrencyFormatter.format(current.totalAmount)}* (${current.paymentStatus})\n\n'
                          '📄 *Official PDF Tax Invoice Link:*\n$pdfUrl\n\n'
                          'Thank you for choosing M.S. Service Centre!\nHelpline: 9845012345';
                      AppLinkHelper.openWhatsApp(current.customerMobile, msg);
                    },
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.email_outlined, size: 16),
                    label: const Text('Send Gmail'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: () {
                      final pdfUrl = '${ApiEndpoints.baseUrl}/bills/${current.id}/pdf/';
                      final subject = 'M.S. Service Official Tax Invoice #${current.id} - ${current.serviceType}';
                      final body = 'Dear ${current.customerName},\n\n'
                          'Please find your official tax invoice #${current.id} for appliance service & repair.\n'
                          'Customer ID: ${current.customerId.isNotEmpty ? current.customerId : "CUST-${current.id}"}\n'
                          'Total Amount: ${CurrencyFormatter.format(current.totalAmount)} (${current.paymentStatus})\n\n'
                          'Official PDF Tax Invoice Download Link:\n$pdfUrl\n\n'
                          'Thank you for choosing M.S. Service Centre!\n'
                          'Customer Support Helpline: +91 98450 12345 | support@msservice.in';
                      AppLinkHelper.openGmail(
                        to: current.customerMobile.contains('@') ? current.customerMobile : '',
                        subject: subject,
                        body: body,
                      );
                      SnackbarHelper.showInfo(context, 'Opening Gmail composer with PDF tax invoice link...');
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),

            // 3. Edit Bill Button
            AppButton(
              label: 'Edit Bill & Modify Charges',
              type: AppButtonType.outlined,
              icon: Icons.edit_note,
              isFullWidth: true,
              onPressed: () => Navigator.pushNamed(
                context,
                RouteNames.addBill,
                arguments: current,
              ),
            ),
            const SizedBox(height: AppDimensions.sm),

            // 4. Verify Payment / Refund
            if (current.paymentStatus == 'Pending') ...[
              AppButton(
                label: 'Verify & Mark as Paid',
                icon: Icons.check_circle_outline,
                isFullWidth: true,
                onPressed: () => _verifyPaymentModal(current),
              ),
            ] else if (current.paymentStatus == 'Paid') ...[
              AppButton(
                label: 'Process Refund',
                type: AppButtonType.danger,
                icon: Icons.replay,
                isFullWidth: true,
                onPressed: () => _handleRefund(current),
              ),
            ],
            const SizedBox(height: AppDimensions.xl),
          ],
        ),
      ),
    );
  }
}
