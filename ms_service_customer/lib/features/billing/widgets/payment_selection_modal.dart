import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/app_link_helper.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../orders/controllers/order_controller.dart';
import '../controllers/billing_controller.dart';

enum PaymentMethodType { upi, cash }

class PaymentSelectionModal extends ConsumerStatefulWidget {
  final String orderId;
  final String? billId;
  final double totalAmount;
  final double serviceCharge;
  final double sparesTotal;
  final double taxAmount;
  final String serviceType;
  final String technicianName;
  final VoidCallback? onPaymentSuccess;
  final bool autoLaunchGPay;

  const PaymentSelectionModal({
    super.key,
    required this.orderId,
    this.billId,
    required this.totalAmount,
    this.serviceCharge = 399.0,
    this.sparesTotal = 0.0,
    this.taxAmount = 0.0,
    required this.serviceType,
    this.technicianName = 'Certified Technician',
    this.onPaymentSuccess,
    this.autoLaunchGPay = false,
  });

  static Future<bool?> show(
    BuildContext context, {
    required String orderId,
    String? billId,
    required double totalAmount,
    double serviceCharge = 399.0,
    double sparesTotal = 0.0,
    double taxAmount = 0.0,
    required String serviceType,
    String technicianName = 'Certified Technician',
    VoidCallback? onPaymentSuccess,
    bool autoLaunchGPay = false,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PaymentSelectionModal(
        orderId: orderId,
        billId: billId,
        totalAmount: totalAmount,
        serviceCharge: serviceCharge,
        sparesTotal: sparesTotal,
        taxAmount: taxAmount,
        serviceType: serviceType,
        technicianName: technicianName,
        onPaymentSuccess: onPaymentSuccess,
        autoLaunchGPay: autoLaunchGPay,
      ),
    );
  }

  @override
  ConsumerState<PaymentSelectionModal> createState() => _PaymentSelectionModalState();
}

class _PaymentSelectionModalState extends ConsumerState<PaymentSelectionModal> {
  PaymentMethodType _selectedMethod = PaymentMethodType.upi;
  final TextEditingController _utrController = TextEditingController();
  bool _isProcessing = false;
  bool _hasLaunchedUpiApp = false;
  String? _launchedAppName;
  static const String _upiId = 'msservice@okaxis';
  static const String _payeeName = 'MS Service Center';

  @override
  void initState() {
    super.initState();
    if (widget.autoLaunchGPay) {
      // Delay slightly to allow bottom sheet animation to complete smoothly
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted) {
          _launchGooglePayDirect();
        }
      });
    }
  }

  @override
  void dispose() {
    _utrController.dispose();
    super.dispose();
  }

  Future<void> _launchGooglePayDirect() async {
    await _launchUpiAppDirect(
      appName: 'Google Pay',
      packageName: AppLinkHelper.gpayPackage,
    );
  }

  Future<void> _launchUpiAppDirect({required String appName, String? packageName}) async {
    final note = 'Service ${widget.orderId}';
    final refCode = 'MSPAY${DateTime.now().millisecondsSinceEpoch.toString().substring(5)}';

    if (_utrController.text.trim().isEmpty) {
      _utrController.text = refCode;
    }

    setState(() {
      _hasLaunchedUpiApp = true;
      _launchedAppName = appName;
    });

    final launched = await AppLinkHelper.launchUpiPayment(
      payeeUpiId: _upiId,
      payeeName: _payeeName,
      amount: widget.totalAmount,
      transactionNote: note,
      packageName: packageName,
    );

    if (!mounted) return;

    if (launched) {
      SnackbarHelper.showSuccess(
        context,
        '🚀 $appName opened for $_payeeName with ${CurrencyFormatter.format(widget.totalAmount)} pre-filled!',
      );
    } else {
      await AppLinkHelper.copyToClipboard('$_payeeName | $_upiId');
      if (!mounted) return;
      SnackbarHelper.showInfo(
        context,
        'Banking Name: $_payeeName | UPI ID: $_upiId copied to clipboard!',
      );
    }
  }



  void _handlePayment() async {
    setState(() => _isProcessing = true);

    final paymentMethodStr = _selectedMethod == PaymentMethodType.upi ? 'UPI' : 'Cash';
    final txnId = _selectedMethod == PaymentMethodType.upi && _utrController.text.trim().isNotEmpty
        ? _utrController.text.trim()
        : 'TXN-${paymentMethodStr.toUpperCase()}-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

    try {
      // 1. Update Order Controller
      await ref.read(orderControllerProvider.notifier).payOrder(
            orderId: widget.orderId,
            paymentMethod: paymentMethodStr,
            transactionId: txnId,
          );

      // 2. Update Billing Controller if billId is present or synthesized
      final targetBillId = widget.billId ?? 'INV-${widget.orderId.replaceAll(RegExp(r'\D'), '')}';
      await ref.read(billingControllerProvider.notifier).payBill(
            billId: targetBillId,
            paymentMethod: paymentMethodStr,
            transactionId: txnId,
            orderId: widget.orderId,
          );

      if (!mounted) return;

      setState(() => _isProcessing = false);
      Navigator.pop(context, true);

      widget.onPaymentSuccess?.call();

      final modeDesc = _selectedMethod == PaymentMethodType.upi ? 'UPI / Online' : 'Cash to Technician';
      SnackbarHelper.showSuccess(
        context,
        'Payment of ${CurrencyFormatter.format(widget.totalAmount)} received via $modeDesc!',
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isProcessing = false);
      SnackbarHelper.showError(context, 'Payment submission error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusXl)),
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimensions.base,
        AppDimensions.base,
        AppDimensions.base,
        AppDimensions.base + bottomInset,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Modal Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.primaryLight,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.payment_rounded, color: AppColors.primary, size: 20),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Service Bill Payment',
                              style: AppTextStyles.h3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${widget.orderId} • ${widget.serviceType}',
                        style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: _isProcessing ? null : () => Navigator.pop(context, false),
                ),
              ],
            ),
            const Divider(height: AppDimensions.lg),

            // Total Amount Highlight Card
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primaryContainer.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Grand Total Payable', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600)),
                      if (widget.sparesTotal > 0 || widget.taxAmount > 0)
                        Text(
                          'Labour + Spares + 18% GST',
                          style: TextStyle(fontSize: 10, color: AppColors.textMuted),
                        ),
                    ],
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      CurrencyFormatter.format(widget.totalAmount),
                      style: AppTextStyles.h2.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            Text(
              'SELECT PAYMENT METHOD',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppDimensions.sm),

            // Option 1: UPI Payment
            _buildMethodCard(
              type: PaymentMethodType.upi,
              icon: Icons.qr_code_scanner_rounded,
              iconColor: const Color(0xFF0284C7),
              title: 'UPI (GPay / PhonePe / Paytm / QR)',
              subtitle: 'Scan QR code or send to official UPI ID',
              badges: const ['GPay', 'PhonePe', 'Paytm', 'BHIM'],
            ),
            const SizedBox(height: AppDimensions.sm),

            // Option 2: Cash Handover
            _buildMethodCard(
              type: PaymentMethodType.cash,
              icon: Icons.payments_rounded,
              iconColor: AppColors.success,
              title: 'Cash Payment (Handover to Technician)',
              subtitle: 'Pay exact cash of ${CurrencyFormatter.format(widget.totalAmount)} on-site',
              badges: const ['Doorstep', 'Receipt Provided'],
            ),
            const SizedBox(height: AppDimensions.base),

            // Expandable details based on selection
            if (_selectedMethod == PaymentMethodType.upi) ...[
              _buildUpiDetails(),
            ] else ...[
              _buildCashDetails(),
            ],

            const SizedBox(height: AppDimensions.lg),

            // Confirm Button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: _selectedMethod == PaymentMethodType.upi ? AppColors.primary : AppColors.success,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                ),
                elevation: 1,
              ),
              onPressed: _isProcessing ? null : _handlePayment,
              child: _isProcessing
                  ? const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        ),
                        SizedBox(width: 10),
                        Text('Confirming Payment...', style: TextStyle(fontWeight: FontWeight.bold)),
                      ],
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _selectedMethod == PaymentMethodType.upi ? Icons.check_circle_outline : Icons.done_all,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              _selectedMethod == PaymentMethodType.upi
                                  ? 'Confirm UPI Payment of ${CurrencyFormatter.format(widget.totalAmount)}'
                                  : 'Confirm Cash Handover (${CurrencyFormatter.format(widget.totalAmount)})',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
            const SizedBox(height: AppDimensions.xs),
            Center(
              child: Text(
                '🔒 100% Secure • Official Invoice automatically synced with GST invoice record',
                style: AppTextStyles.caption.copyWith(fontSize: 10, color: AppColors.textMuted),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMethodCard({
    required PaymentMethodType type,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required List<String> badges,
  }) {
    final isSelected = _selectedMethod == type;

    return InkWell(
      onTap: () => setState(() => _selectedMethod = type),
      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.md),
        decoration: BoxDecoration(
          color: isSelected ? iconColor.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(
            color: isSelected ? iconColor : AppColors.border,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected ? iconColor : iconColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : iconColor,
                size: 22,
              ),
            ),
            const SizedBox(width: AppDimensions.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.label.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: badges.map((b) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Text(
                          b,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade800,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? iconColor : Colors.grey.shade400,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: iconColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpiDetails() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.base),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F9FF),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: const Color(0xFFBAE6FD)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.flash_on_rounded, color: Color(0xFF0284C7), size: 20),
                  const SizedBox(width: 6),
                  Text(
                    'Instant App Redirection',
                    style: AppTextStyles.label.copyWith(fontWeight: FontWeight.w700, color: const Color(0xFF0369A1)),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFF0284C7).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Auto-fill: ${CurrencyFormatter.format(widget.totalAmount)}',
                  style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Color(0xFF0284C7)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Main Launch Button -> Google Pay (GPay)
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.flash_on_rounded, size: 20),
              label: Text(
                'Pay with Google Pay (GPay) • ${CurrencyFormatter.format(widget.totalAmount)}',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF1A73E8),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                elevation: 2,
              ),
              onPressed: () => _launchGooglePayDirect(),
            ),
          ),
          const SizedBox(height: 10),

          // Branded Quick App Launchers
          Text(
            'CHOOSE YOUR PREFERRED UPI APP:',
            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Colors.grey.shade600, letterSpacing: 0.5),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              _buildAppChip(
                label: 'GPay',
                color: const Color(0xFF4285F4),
                icon: Icons.g_mobiledata_rounded,
                onTap: () => _launchUpiAppDirect(
                  appName: 'Google Pay',
                  packageName: AppLinkHelper.gpayPackage,
                ),
              ),
              const SizedBox(width: 6),
              _buildAppChip(
                label: 'PhonePe',
                color: const Color(0xFF5F259F),
                icon: Icons.account_balance_wallet_outlined,
                onTap: () => _launchUpiAppDirect(
                  appName: 'PhonePe',
                  packageName: AppLinkHelper.phonePePackage,
                ),
              ),
              const SizedBox(width: 6),
              _buildAppChip(
                label: 'Paytm',
                color: const Color(0xFF00BAF2),
                icon: Icons.payments_outlined,
                onTap: () => _launchUpiAppDirect(
                  appName: 'Paytm',
                  packageName: AppLinkHelper.paytmPackage,
                ),
              ),
              const SizedBox(width: 6),
              _buildAppChip(
                label: 'Other UPI',
                color: const Color(0xFF059669),
                icon: Icons.apps_rounded,
                onTap: () => _launchUpiAppDirect(
                  appName: 'UPI App',
                  packageName: null,
                ),
              ),
            ],
          ),

          // Post-launch guidance banner
          if (_hasLaunchedUpiApp) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle_outline, color: Color(0xFF059669), size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_launchedAppName ?? "UPI App"} launched with ${CurrencyFormatter.format(widget.totalAmount)} pre-filled. After paying, tap "Confirm Payment" below.',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF065F46), fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const Divider(height: 20),

          // Official Verified Banking Details Card
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
              border: Border.all(color: const Color(0xFFBAE6FD)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.verified_user_rounded, color: AppColors.success, size: 16),
                        SizedBox(width: 6),
                        Text(
                          'Verified Payee / Banking Name',
                          style: TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.successLight,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
                      ),
                      child: const Text(
                        'Verified ✅',
                        style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: AppColors.success),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _payeeName,
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppColors.textPrimary),
                ),
                const Divider(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Official UPI VPA:',
                      style: TextStyle(fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      ),
                      icon: const Icon(Icons.copy, size: 13),
                      label: const Text('Copy UPI ID', style: TextStyle(fontSize: 11)),
                      onPressed: () {
                        Clipboard.setData(const ClipboardData(text: _upiId));
                        SnackbarHelper.showInfo(context, 'UPI ID copied: $_upiId');
                      },
                    ),
                  ],
                ),
                Text(
                  _upiId,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, letterSpacing: 0.5, color: Color(0xFF0369A1)),
                ),
                const SizedBox(height: 6),
                const Text(
                  '💡 In Google Pay & UPI apps, the verified recipient will display as "MS Service Center".',
                  style: TextStyle(fontSize: 10.5, color: AppColors.textMuted, fontStyle: FontStyle.italic),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.sm),

          // Optional UTR Reference Input
          TextField(
            controller: _utrController,
            decoration: InputDecoration(
              labelText: 'UPI Ref / UTR No. (Auto-filled on launch)',
              hintText: 'e.g. MSPAY4829104',
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(AppDimensions.radiusSm)),
              isDense: true,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAppChip({
    required String label,
    required Color color,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.4), width: 1.2),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.08),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: color),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCashDetails() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.base),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.handshake_outlined, color: AppColors.success, size: 20),
              const SizedBox(width: 8),
              Text(
                'Doorstep Cash Handover',
                style: AppTextStyles.label.copyWith(fontWeight: FontWeight.bold, color: const Color(0xFF15803D)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '• Hand over cash of ${CurrencyFormatter.format(widget.totalAmount)} directly to technician ${widget.technicianName}.\n'
            '• The technician has verified the work and will immediately acknowledge cash receipt.\n'
            '• Your digital Tax Invoice and official receipt will be generated instantly in your app.',
            style: AppTextStyles.caption.copyWith(color: const Color(0xFF166534), height: 1.4),
          ),
        ],
      ),
    );
  }
}
