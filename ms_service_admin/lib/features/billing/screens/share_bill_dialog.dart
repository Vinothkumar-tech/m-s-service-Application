import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/helpers/app_link_helper.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/status_chip.dart';
import '../models/bill_model.dart';

class ShareBillDialog extends StatefulWidget {
  final BillModel bill;

  const ShareBillDialog({
    super.key,
    required this.bill,
  });

  static Future<void> show(BuildContext context, BillModel bill) {
    return showDialog(
      context: context,
      builder: (ctx) => ShareBillDialog(bill: bill),
    );
  }

  @override
  State<ShareBillDialog> createState() => _ShareBillDialogState();
}

class _ShareBillDialogState extends State<ShareBillDialog> {
  bool _isLoading = true;
  String _shareText = '';
  String _whatsappUrl = '';
  String _smsText = '';

  @override
  void initState() {
    super.initState();
    _generateReceipt();
  }

  Future<void> _generateReceipt() async {
    // 1. Build high quality local receipt text first
    final b = widget.bill;
    final dateStr = DateFormatter.formatDate(b.invoiceDate);
    final totalStr = CurrencyFormatter.format(b.totalAmount);
    final subtotalStr = CurrencyFormatter.format(b.subTotal);
    final taxStr = CurrencyFormatter.format(b.taxAmount);
    final discountStr = CurrencyFormatter.format(b.discount);

    final itemLines = <String>[];
    itemLines.add('• ${b.serviceType} (Labor & Inspection): ${CurrencyFormatter.format(b.serviceCharge)}');
    for (final sp in b.spareParts) {
      itemLines.add('• ${sp.name} (Qty: ${sp.quantity}): ${CurrencyFormatter.format(sp.totalPrice)}');
    }

    final localShareText =
        '🧾 *M.S. SERVICE INVOICE RECEIPT*\n'
        '━━━━━━━━━━━━━━━━━━━━\n'
        'Invoice No : *${b.id}*\n'
        'Date       : $dateStr\n'
        'Customer   : *${b.customerName}*\n'
        'Mobile     : ${b.customerMobile}\n'
        'Service    : ${b.serviceType}\n'
        'Technician : ${b.technicianName}\n'
        '━━━━━━━━━━━━━━━━━━━━\n'
        '*Itemized Charges:*\n'
        '${itemLines.join('\n')}\n'
        'Subtotal   : $subtotalStr\n'
        'GST (${b.taxPercentage.toInt()}%)   : $taxStr\n'
        'Discount   : $discountStr\n'
        '━━━━━━━━━━━━━━━━━━━━\n'
        '💰 *Grand Total : $totalStr*\n'
        'Status     : *${b.paymentStatus.toUpperCase()}*\n'
        'Pay Mode   : ${b.paymentMethod}\n'
        '━━━━━━━━━━━━━━━━━━━━\n'
        'Thank you for choosing M.S. Service Centre!\n'
        '📞 Helpline: 9845012345 | ✉️ support@msservice.in';

    final cleanDigits = b.customerMobile.replaceAll(RegExp(r'\D'), '');
    final countryPhone = cleanDigits.length == 10 ? '91$cleanDigits' : cleanDigits;
    final encoded = Uri.encodeComponent(localShareText);

    _shareText = localShareText;
    _whatsappUrl = countryPhone.isNotEmpty
        ? 'https://wa.me/$countryPhone?text=$encoded'
        : 'https://wa.me/?text=$encoded';
    _smsText =
        'M.S. Service Invoice #${b.id} for $totalStr (${b.paymentStatus}). Thank you for choosing us! Call 9845012345.';

    // 2. Fetch from backend API to ensure server synchronization
    try {
      final res = await ApiClient.instance.get('${ApiEndpoints.bills}${b.id}/share/');
      if (res != null && res is Map<String, dynamic>) {
        if (mounted) {
          setState(() {
            _shareText = res['shareText']?.toString() ?? localShareText;
            _whatsappUrl = res['whatsappUrl']?.toString() ?? _whatsappUrl;
            _smsText = res['smsText']?.toString() ?? _smsText;
            _isLoading = false;
          });
          return;
        }
      }
    } catch (_) {}

    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  void _copyToClipboard(String text, String successMessage) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) {
      SnackbarHelper.showSuccess(context, successMessage);
    }
  }

  void _shareViaWhatsApp() async {
    await Clipboard.setData(ClipboardData(text: _shareText));
    final launched = await AppLinkHelper.openWhatsApp(widget.bill.customerMobile, _shareText);
    if (mounted) {
      if (launched) {
        SnackbarHelper.showSuccess(
          context,
          'Opening WhatsApp for ${widget.bill.customerName}...',
        );
      } else {
        SnackbarHelper.showSuccess(
          context,
          'Receipt copied to clipboard!',
        );
      }
    }
  }

  void _shareViaEmail() async {
    await Clipboard.setData(ClipboardData(text: _shareText));
    final launched = await AppLinkHelper.openGmail(
      to: '',
      subject: 'M.S. Service Invoice Receipt #${widget.bill.id}',
      body: _shareText,
    );
    if (mounted) {
      if (launched) {
        SnackbarHelper.showSuccess(context, 'Opening email client...');
      } else {
        SnackbarHelper.showSuccess(context, 'Receipt copied to clipboard!');
      }
    }
  }

  void _showPrintPreview() {
    final b = widget.bill;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        ),
        title: Row(
          children: [
            const Icon(Icons.print, color: AppColors.primary),
            const SizedBox(width: AppDimensions.sm),
            const Expanded(
              child: Text(
                'Printable Invoice',
                style: AppTextStyles.h3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Container(
          constraints: const BoxConstraints(maxWidth: 440),
          padding: const EdgeInsets.all(AppDimensions.base),
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: AppColors.border),
            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Column(
                    children: [
                      const Text(
                        'M.S. SERVICE CENTRE',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 1),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Expert Home Appliance Repairs & Maintenance',
                        style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                      const Text(
                        'GSTIN: 33AAACM1234F1Z8 | Contact: 9845012345',
                        style: TextStyle(fontSize: 11, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                const Divider(height: AppDimensions.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Invoice: ${b.id}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text(DateFormatter.formatDate(b.invoiceDate), style: const TextStyle(fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 4),
                Text('Customer: ${b.customerName}', style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('Mobile: ${b.customerMobile}', style: const TextStyle(fontSize: 12)),
                if (b.customerAddress.isNotEmpty)
                  Text('Address: ${b.customerAddress}', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                const Divider(height: AppDimensions.md),
                const Text('Service & Parts:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(b.serviceType, style: const TextStyle(fontSize: 12)),
                    Text(CurrencyFormatter.format(b.serviceCharge), style: const TextStyle(fontSize: 12)),
                  ],
                ),
                ...b.spareParts.map((sp) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('  + ${sp.name} (x${sp.quantity})', style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
                          Text(CurrencyFormatter.format(sp.totalPrice), style: const TextStyle(fontSize: 11)),
                        ],
                      ),
                    )),
                const Divider(height: AppDimensions.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Subtotal:', style: TextStyle(fontSize: 12)),
                    Text(CurrencyFormatter.format(b.subTotal), style: const TextStyle(fontSize: 12)),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('GST (${b.taxPercentage.toInt()}%):', style: const TextStyle(fontSize: 12)),
                    Text(CurrencyFormatter.format(b.taxAmount), style: const TextStyle(fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Grand Total:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    Text(
                      CurrencyFormatter.format(b.totalAmount),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.success),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Payment Status: ${b.paymentStatus}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                    Text('Mode: ${b.paymentMethod}', style: const TextStyle(fontSize: 11)),
                  ],
                ),
                const SizedBox(height: AppDimensions.md),
                const Center(
                  child: Text(
                    '*** Thank you for your business! ***',
                    style: TextStyle(fontSize: 11, fontStyle: FontStyle.italic, color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ElevatedButton.icon(
            icon: const Icon(Icons.copy, size: 16),
            label: const Text('Copy Printable Text'),
            onPressed: () {
              Navigator.pop(ctx);
              _copyToClipboard(_shareText, 'Printable invoice text copied to clipboard!');
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.bill;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
      ),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500),
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.successLight.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.share, color: AppColors.success, size: 22),
                        ),
                        const SizedBox(width: AppDimensions.sm),
                        const Expanded(
                          child: Text(
                            'Share Customer Bill',
                            style: AppTextStyles.h3,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.sm),
              Text(
                'Send itemized receipt directly to customer via WhatsApp, SMS, or Clipboard.',
                style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
              ),
              const Divider(height: AppDimensions.lg),

              // Customer & Bill Snapshot Card
              Container(
                padding: const EdgeInsets.all(AppDimensions.base),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(b.customerName, style: AppTextStyles.h4, maxLines: 1, overflow: TextOverflow.ellipsis),
                              Text('📞 ${b.customerMobile}', style: AppTextStyles.bodySmall),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusChip(status: b.paymentStatus),
                      ],
                    ),
                    const Divider(height: AppDimensions.base),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Bill #${b.id} • ${b.serviceType}',
                            style: AppTextStyles.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          CurrencyFormatter.format(b.totalAmount),
                          style: AppTextStyles.h3.copyWith(color: AppColors.success),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    // Direct PDF button inside dialog
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.picture_as_pdf, color: AppColors.error, size: 16),
                        label: const Text('Download / View Official PDF Tax Invoice', style: TextStyle(color: AppColors.error, fontSize: 12)),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.error),
                          padding: const EdgeInsets.symmetric(vertical: 8),
                        ),
                        onPressed: () {
                          final pdfUrl = '${ApiEndpoints.baseUrl}/bills/${b.id}/pdf/';
                          AppLinkHelper.launchExternalUrl(pdfUrl);
                          SnackbarHelper.showSuccess(context, 'Opening official PDF tax invoice...');
                        },
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.base),

              // Sharing Options Grid / Buttons
              const Text('Share Options', style: AppTextStyles.h4),
              const SizedBox(height: AppDimensions.sm),

              // 1. WhatsApp Button
              ElevatedButton.icon(
                icon: const Icon(Icons.chat, color: Colors.white, size: 20),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Share via WhatsApp (${b.customerMobile})'),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF25D366),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  ),
                ),
                onPressed: _shareViaWhatsApp,
              ),
              const SizedBox(height: AppDimensions.sm),

              // 1b. Email Button
              OutlinedButton.icon(
                icon: const Icon(Icons.email, color: AppColors.primary, size: 20),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Send Bill Receipt via Email', style: TextStyle(color: AppColors.primary)),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.primary),
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  ),
                ),
                onPressed: _shareViaEmail,
              ),
              const SizedBox(height: AppDimensions.sm),

              // 2. Copy Receipt Button
              OutlinedButton.icon(
                icon: const Icon(Icons.content_copy, size: 18),
                label: const FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text('Copy Complete Receipt to Clipboard'),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  ),
                ),
                onPressed: () => _copyToClipboard(
                  _shareText,
                  'Itemized bill receipt copied to clipboard! Ready to paste anywhere.',
                ),
              ),
              const SizedBox(height: AppDimensions.sm),

              // 3. Row with SMS & Print Preview
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.sms_outlined, size: 18),
                      label: const Text('Copy SMS'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                        ),
                      ),
                      onPressed: () => _copyToClipboard(
                        _smsText,
                        'SMS text copied to clipboard!',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.print_outlined, size: 18),
                      label: const Text('Print Preview'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                        ),
                      ),
                      onPressed: _showPrintPreview,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.base),

              // Receipt Preview Box
              const Text('Receipt Message Preview', style: AppTextStyles.h4),
              const SizedBox(height: AppDimensions.xs),
              Container(
                height: 140,
                padding: const EdgeInsets.all(AppDimensions.sm),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.border),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                        child: SelectableText(
                          _shareText,
                          style: const TextStyle(fontSize: 12, fontFamily: 'monospace', height: 1.4),
                        ),
                      ),
              ),
              const SizedBox(height: AppDimensions.base),

              // Close Button
              AppButton(
                label: 'Close',
                type: AppButtonType.secondary,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
