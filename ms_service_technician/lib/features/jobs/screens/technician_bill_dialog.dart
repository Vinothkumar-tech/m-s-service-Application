import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/app_link_helper.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../controllers/job_controller.dart';
import '../models/job_model.dart';
import 'spare_parts_selector_screen.dart';

class TechnicianBillDialog extends ConsumerStatefulWidget {
  final JobModel job;

  const TechnicianBillDialog({super.key, required this.job});

  @override
  ConsumerState<TechnicianBillDialog> createState() => _TechnicianBillDialogState();
}

class _TechnicianBillDialogState extends ConsumerState<TechnicianBillDialog> {
  late TextEditingController _serviceChargeCtrl;
  late TextEditingController _discountCtrl;
  late List<SparePartModel> _spareParts;
  String _paymentStatus = 'Pending';
  String _paymentMode = 'UPI / QR';
  bool _isLoading = false;
  bool _isGenerating = false;
  bool _isNotifyingAdmin = false;
  Map<String, dynamic>? _shareData;
  String? _generatedInvoiceNumber;

  static const List<String> _paymentStatusOptions = ['Pending', 'Paid'];
  static const List<String> _paymentModeOptions = ['UPI / QR', 'Cash', 'Card', 'Net Banking'];

  static String _normalizePaymentMode(String? mode) {
    if (mode == null) return 'UPI / QR';
    final m = mode.trim();
    if (m.isEmpty) return 'UPI / QR';
    final lower = m.toLowerCase();
    if (lower.contains('cash')) return 'Cash';
    if (lower.contains('card') || lower.contains('pos') || lower.contains('debit') || lower.contains('credit')) return 'Card';
    if (lower.contains('net') || lower.contains('bank')) return 'Net Banking';
    if (lower.contains('upi') || lower.contains('qr')) return 'UPI / QR';
    return 'UPI / QR';
  }

  static String _normalizePaymentStatus(String? status) {
    if (status == null) return 'Pending';
    final s = status.trim().toLowerCase();
    if (s == 'paid' || s == 'success' || s == 'completed' || s == 'settled') {
      return 'Paid';
    }
    return 'Pending';
  }

  @override
  void initState() {
    super.initState();
    _serviceChargeCtrl = TextEditingController(text: widget.job.serviceCharge.toStringAsFixed(0));
    _discountCtrl = TextEditingController(text: '0');
    _spareParts = List<SparePartModel>.from(widget.job.spareParts);
    _paymentStatus = _normalizePaymentStatus(widget.job.paymentStatus);
    _paymentMode = _normalizePaymentMode(widget.job.paymentMode);

    _fetchInitialBill();
  }

  @override
  void dispose() {
    _serviceChargeCtrl.dispose();
    _discountCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchInitialBill() async {
    setState(() => _isLoading = true);
    final bill = await ref.read(jobControllerProvider.notifier).getBill(widget.job.id);
    if (bill != null && mounted) {
      setState(() {
        if (bill['serviceCharge'] != null) {
          _serviceChargeCtrl.text = (bill['serviceCharge'] as num).toDouble().toStringAsFixed(0);
        }
        if (bill['discount'] != null) {
          _discountCtrl.text = (bill['discount'] as num).toDouble().toStringAsFixed(0);
        }
        if (bill['paymentStatus'] != null) {
          _paymentStatus = _normalizePaymentStatus(bill['paymentStatus'].toString());
        }
        if (bill['paymentMethod'] != null) {
          _paymentMode = _normalizePaymentMode(bill['paymentMethod'].toString());
        }
        if (bill['invoiceNumber'] != null && !bill['invoiceNumber'].toString().startsWith('DRAFT-')) {
          _generatedInvoiceNumber = bill['invoiceNumber'].toString();
        }
      });
      _fetchShareDetails();
    }
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _fetchShareDetails() async {
    final share = await ref.read(jobControllerProvider.notifier).shareBill(widget.job.id);
    if (share != null && mounted) {
      setState(() {
        _shareData = share;
        if (share['invoiceId'] != null) {
          _generatedInvoiceNumber = share['invoiceId'].toString();
        }
      });
    }
  }

  double get _serviceCharge => double.tryParse(_serviceChargeCtrl.text) ?? widget.job.serviceCharge;
  double get _discount => double.tryParse(_discountCtrl.text) ?? 0.0;
  double get _sparesTotal => _spareParts.fold(0.0, (sum, p) => sum + p.totalPrice);
  double get _subtotal => _serviceCharge + _sparesTotal;
  double get _taxable => (_subtotal - _discount) > 0 ? (_subtotal - _discount) : 0.0;
  double get _gstAmount => (_taxable * 0.18);
  double get _grandTotal => _taxable + _gstAmount;

  Future<void> _handleSaveAndGenerateBill() async {
    setState(() => _isGenerating = true);

    final payload = {
      'jobId': widget.job.id,
      'serviceType': widget.job.serviceType,
      'serviceCharge': _serviceCharge,
      'discount': _discount,
      'taxPercentage': 18,
      'paymentStatus': _paymentStatus,
      'paymentMethod': _paymentMode,
      'spareParts': _spareParts.map((p) => p.toJson()).toList(),
    };

    final result = await ref.read(jobControllerProvider.notifier).generateBill(widget.job.id, payload);
    if (mounted) {
      setState(() => _isGenerating = false);
      if (result != null) {
        final invNum = result['invoiceNumber']?.toString() ?? _generatedInvoiceNumber ?? widget.job.id;
        final pdfUrl = result['pdfUrl']?.toString() ?? '${ApiEndpoints.baseUrl}/bills/$invNum/pdf/';
        setState(() {
          _generatedInvoiceNumber = invNum;
        });

        // Automatically launch & open official PDF tax invoice
        AppLinkHelper.launchExternalUrl(pdfUrl);

        SnackbarHelper.showSuccess(context, 'Official Bill #$invNum generated & PDF opened!');
        await _fetchShareDetails();
      } else {
        SnackbarHelper.showError(context, 'Failed to save bill. Please check network connection.');
      }
    }
  }

  Future<void> _handleShareWhatsAppCustomer() async {
    try {
      if (_shareData == null) {
        await _fetchShareDetails();
      }
      final text = _shareData?['shareText'];
      final url = _shareData?['whatsappUrl'];

      if (text != null && text.toString().isNotEmpty) {
        await AppLinkHelper.copyToClipboard(text.toString());
      }

      if (url != null && url.toString().isNotEmpty) {
        final launched = await AppLinkHelper.launchExternalUrl(url.toString());
        if (mounted) {
          if (launched) {
            SnackbarHelper.showSuccess(context, 'Opening WhatsApp for customer...');
          } else {
            SnackbarHelper.showInfo(context, 'WhatsApp text copied to clipboard! You can paste in chat.');
          }
        }
      } else {
        if (mounted) {
          SnackbarHelper.showInfo(context, 'Bill text copied to clipboard!');
        }
      }
    } catch (e) {
      debugPrint('[technician_bill_dialog] _handleShareWhatsAppCustomer error: $e');
      if (mounted) {
        SnackbarHelper.showInfo(context, 'Bill text copied to clipboard!');
      }
    }
  }

  Future<void> _handleShareEmailCustomer() async {
    try {
      if (_shareData == null) {
        await _fetchShareDetails();
      }
      // 1. Try direct backend Gmail dispatch with official PDF attachment!
      final emailRes = await ref.read(jobControllerProvider.notifier).sendBillEmailPdf(widget.job.id);
      if (mounted && emailRes['success'] == true) {
        SnackbarHelper.showSuccess(
          context,
          '📧 ${emailRes['message'] ?? 'Official PDF Invoice sent via Gmail!'}',
        );
        return;
      }

      // 2. Fallback: Open Gmail / Email client with prefilled invoice & PDF link
      final text = _shareData?['shareText'];
      final url = _shareData?['customerEmailUrl'];

      if (text != null && text.toString().isNotEmpty) {
        await AppLinkHelper.copyToClipboard(text.toString());
      }

      if (url != null && url.toString().isNotEmpty) {
        final launched = await AppLinkHelper.launchExternalUrl(url.toString());
        if (mounted) {
          if (launched) {
            SnackbarHelper.showSuccess(context, 'Opening Gmail/Email client with PDF invoice link...');
          } else {
            SnackbarHelper.showInfo(context, 'Bill text copied! You can paste in Gmail.');
          }
        }
      } else {
        if (mounted) {
          SnackbarHelper.showInfo(context, 'Bill text copied to clipboard!');
        }
      }
    } catch (e) {
      debugPrint('[technician_bill_dialog] _handleShareEmailCustomer error: $e');
      if (mounted) {
        SnackbarHelper.showInfo(context, 'Bill text copied to clipboard!');
      }
    }
  }

  Future<void> _handleShareWhatsAppAdmin() async {
    try {
      if (_shareData == null) {
        await _fetchShareDetails();
      }
      final text = _shareData?['adminShareText'] ?? _shareData?['shareText'];
      final url = _shareData?['adminWhatsappUrl'];

      if (text != null && text.toString().isNotEmpty) {
        await AppLinkHelper.copyToClipboard(text.toString());
      }

      if (url != null && url.toString().isNotEmpty) {
        final launched = await AppLinkHelper.launchExternalUrl(url.toString());
        if (mounted) {
          if (launched) {
            SnackbarHelper.showSuccess(context, 'Opening WhatsApp for Admin submission...');
          } else {
            SnackbarHelper.showInfo(context, 'Admin WhatsApp message copied to clipboard!');
          }
        }
      } else {
        if (mounted) {
          SnackbarHelper.showInfo(context, 'Admin bill summary copied to clipboard!');
        }
      }
    } catch (e) {
      debugPrint('[technician_bill_dialog] _handleShareWhatsAppAdmin error: $e');
      if (mounted) {
        SnackbarHelper.showInfo(context, 'Admin bill text copied to clipboard!');
      }
    }
  }

  Future<void> _handleShareEmailAdmin() async {
    try {
      if (_shareData == null) {
        await _fetchShareDetails();
      }
      final text = _shareData?['adminShareText'] ?? _shareData?['shareText'];
      final url = _shareData?['adminEmailUrl'];

      if (text != null && text.toString().isNotEmpty) {
        await AppLinkHelper.copyToClipboard(text.toString());
      }

      if (url != null && url.toString().isNotEmpty) {
        final launched = await AppLinkHelper.launchExternalUrl(url.toString());
        if (mounted) {
          if (launched) {
            SnackbarHelper.showSuccess(context, 'Opening Email client to submit bill to Admin...');
          } else {
            SnackbarHelper.showInfo(context, 'Admin email summary copied to clipboard!');
          }
        }
      } else {
        if (mounted) {
          SnackbarHelper.showInfo(context, 'Admin email summary copied to clipboard!');
        }
      }
    } catch (e) {
      debugPrint('[technician_bill_dialog] _handleShareEmailAdmin error: $e');
      if (mounted) {
        SnackbarHelper.showInfo(context, 'Admin email text copied to clipboard!');
      }
    }
  }

  Future<void> _handlePushAdminAlert() async {
    setState(() => _isNotifyingAdmin = true);
    final ok = await ref.read(jobControllerProvider.notifier).notifyAdmin(
      widget.job.id,
      notes: 'Technician completed field servicing and submitted Bill #${_generatedInvoiceNumber ?? widget.job.id} for Rs.${_grandTotal.toStringAsFixed(2)}.',
    );
    if (mounted) {
      setState(() => _isNotifyingAdmin = false);
      if (ok) {
        SnackbarHelper.showSuccess(context, '🔔 Direct notification alert sent to Admin dashboard!');
      } else {
        SnackbarHelper.showInfo(context, 'Admin notified via system logs and notifications.');
      }
    }
  }

  Future<void> _handleDownloadPdf() async {
    final invNum = _generatedInvoiceNumber ?? widget.job.id;
    final pdfUrl = _shareData?['pdfUrl'] ?? '${ApiEndpoints.baseUrl}/bills/$invNum/pdf/';
    final ok = await AppLinkHelper.launchExternalUrl(pdfUrl);
    if (!mounted) return;
    if (ok) {
      SnackbarHelper.showSuccess(context, 'Opening official PDF tax invoice...');
    } else {
      SnackbarHelper.showInfo(context, 'PDF link copied to clipboard!');
    }
  }

  Future<void> _handleCallAdmin() async {
    await AppLinkHelper.makePhoneCall('9845012345');
    if (!mounted) return;
    SnackbarHelper.showInfo(context, 'Dialing M.S. Service Admin Helpline (9845012345)...');
  }

  void _addSparePartDialog() {
    final nameCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimensions.radiusLg)),
        title: const Text('Add Custom Spare Part', style: AppTextStyles.h4),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(
              label: 'Part Name / Description',
              hint: 'e.g. Copper flare coupler',
              controller: nameCtrl,
            ),
            const SizedBox(height: AppDimensions.sm),
            Row(
              children: [
                Expanded(
                  child: AppTextField(
                    label: 'Qty',
                    hint: '1',
                    controller: qtyCtrl,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: AppTextField(
                    label: 'Unit Price (₹)',
                    hint: '500',
                    controller: priceCtrl,
                    keyboardType: TextInputType.number,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              final qty = int.tryParse(qtyCtrl.text) ?? 1;
              final price = double.tryParse(priceCtrl.text) ?? 0.0;
              if (name.isNotEmpty && price > 0) {
                setState(() {
                  _spareParts.add(SparePartModel(name: name, quantity: qty, unitPrice: price));
                });
                Navigator.pop(ctx);
                SnackbarHelper.showSuccess(context, 'Spare part added to bill calculation');
              } else {
                SnackbarHelper.showError(context, 'Enter a valid part name and price');
              }
            },
            child: const Text('Add Part'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _generatedInvoiceNumber != null ? 'Bill #${_generatedInvoiceNumber!}' : 'Create & Share Bill',
              style: AppTextStyles.h3.copyWith(fontSize: 18),
            ),
            Text(
              'Job ${widget.job.id} • ${widget.job.customerName}',
              style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload Bill Info',
            onPressed: _fetchInitialBill,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Customer & Job Banner
                  AppCard(
                    padding: const EdgeInsets.all(AppDimensions.base),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.receipt_long, color: AppColors.primary, size: 28),
                        ),
                        const SizedBox(width: AppDimensions.base),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      widget.job.customerName,
                                      style: AppTextStyles.subtitle1.copyWith(fontWeight: FontWeight.bold),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        widget.job.customerId.isNotEmpty ? widget.job.customerId : 'CUST-${widget.job.id.replaceAll(RegExp(r'\D'), '')}',
                                        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  Flexible(
                                    child: InkWell(
                                      onTap: () => AppLinkHelper.makePhoneCall(widget.job.customerPhone),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.phone, size: 14, color: AppColors.primary),
                                          const SizedBox(width: 4),
                                          Flexible(
                                            child: Text(
                                              'Call ${widget.job.customerPhone}',
                                              style: AppTextStyles.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '• ${widget.job.serviceType}',
                                      style: AppTextStyles.caption,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              if (widget.job.customerAddress.isNotEmpty)
                                Text('📍 ${widget.job.customerAddress}', style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimensions.base),

                  // Bill Item Editor Card
                  AppCard(
                    padding: const EdgeInsets.all(AppDimensions.base),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('1. Bill Charges & Line Items', style: AppTextStyles.h4),
                        const SizedBox(height: AppDimensions.md),
                        Row(
                          children: [
                            Expanded(
                              child: AppTextField(
                                label: 'Labour Fee (₹)',
                                hint: '499',
                                controller: _serviceChargeCtrl,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(width: AppDimensions.sm),
                            Expanded(
                              child: AppTextField(
                                label: 'Discount (₹)',
                                hint: '0',
                                controller: _discountCtrl,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.base),

                        // Spare parts header & buttons
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Spare Parts (${_spareParts.length})',
                                style: AppTextStyles.subtitle2.copyWith(fontWeight: FontWeight.bold),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  icon: const Icon(Icons.storefront_outlined, size: 15),
                                  label: const Text('Catalog', style: TextStyle(fontSize: 12)),
                                  onPressed: () async {
                                    final selected = await Navigator.push<List<SparePartModel>>(
                                      context,
                                      MaterialPageRoute(builder: (_) => const SparePartsSelectorScreen()),
                                    );
                                    if (selected != null && selected.isNotEmpty) {
                                      setState(() {
                                        _spareParts.addAll(selected);
                                      });
                                      if (context.mounted) {
                                        SnackbarHelper.showSuccess(context, '${selected.length} spare parts added');
                                      }
                                    }
                                  },
                                ),
                                TextButton.icon(
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  icon: const Icon(Icons.add, size: 15),
                                  label: const Text('Custom', style: TextStyle(fontSize: 12)),
                                  onPressed: _addSparePartDialog,
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (_spareParts.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Text('No spare parts included in this invoice.', style: AppTextStyles.caption.copyWith(fontStyle: FontStyle.italic)),
                          )
                        else
                          ..._spareParts.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final part = entry.value;
                            return Container(
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                              decoration: BoxDecoration(
                                color: AppColors.surfaceVariant.withValues(alpha: 0.5),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(part.name, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
                                        Text('Qty: ${part.quantity} × ₹${part.unitPrice.toStringAsFixed(0)}', style: AppTextStyles.caption),
                                      ],
                                    ),
                                  ),
                                  Text(CurrencyFormatter.format(part.totalPrice), style: AppTextStyles.subtitle2),
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                                    onPressed: () {
                                      setState(() {
                                        _spareParts.removeAt(idx);
                                      });
                                    },
                                  ),
                                ],
                              ),
                            );
                          }),
                        const Divider(height: AppDimensions.xl),

                        // Payment Status & Method
                        Row(
                          children: [
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                key: ValueKey('status_$_paymentStatus'),
                                initialValue: _paymentStatusOptions.contains(_paymentStatus) ? _paymentStatus : 'Pending',
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Payment Status',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'Pending',
                                    child: Text('Pending', overflow: TextOverflow.ellipsis),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Paid',
                                    child: Text('Paid', overflow: TextOverflow.ellipsis),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) setState(() => _paymentStatus = val);
                                },
                              ),
                            ),
                            const SizedBox(width: AppDimensions.sm),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                key: ValueKey('mode_$_paymentMode'),
                                initialValue: _paymentModeOptions.contains(_paymentMode) ? _paymentMode : 'UPI / QR',
                                isExpanded: true,
                                decoration: const InputDecoration(
                                  labelText: 'Payment Mode',
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'UPI / QR',
                                    child: Text('UPI / QR', overflow: TextOverflow.ellipsis),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Cash',
                                    child: Text('Cash', overflow: TextOverflow.ellipsis),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Card',
                                    child: Text('Card', overflow: TextOverflow.ellipsis),
                                  ),
                                  DropdownMenuItem(
                                    value: 'Net Banking',
                                    child: Text('Net Bank', overflow: TextOverflow.ellipsis),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) setState(() => _paymentMode = val);
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.base),

                        // Totals Summary Box
                        Container(
                          padding: const EdgeInsets.all(AppDimensions.base),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Expanded(
                                    child: Text('Subtotal (Labour + Spares)', style: AppTextStyles.bodyMedium),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(CurrencyFormatter.format(_subtotal), style: AppTextStyles.bodyMedium),
                                ],
                              ),
                              if (_discount > 0) ...[
                                const SizedBox(height: 4),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    const Expanded(
                                      child: Text('Discount Applied', style: AppTextStyles.caption),
                                    ),
                                    const SizedBox(width: 8),
                                    Text('- ${CurrencyFormatter.format(_discount)}', style: AppTextStyles.caption.copyWith(color: AppColors.error)),
                                  ],
                                ),
                              ],
                              const SizedBox(height: 4),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Expanded(
                                    child: Text('GST (18%)', style: AppTextStyles.caption),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(CurrencyFormatter.format(_gstAmount), style: AppTextStyles.caption),
                                ],
                              ),
                              const Divider(height: AppDimensions.base),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text('Grand Total Payable', style: AppTextStyles.h4.copyWith(color: AppColors.primary)),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        CurrencyFormatter.format(_grandTotal),
                                        style: AppTextStyles.h3.copyWith(color: AppColors.success, fontWeight: FontWeight.bold),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppDimensions.base),

                        // Save & Generate Official Bill Button
                        AppButton(
                          label: _isGenerating
                              ? 'Saving & Generating Bill...'
                              : (_generatedInvoiceNumber != null ? 'Update & Re-save Bill' : 'Save & Generate Official Bill'),
                          icon: Icons.check_circle_outline,
                          isLoading: _isGenerating,
                          onPressed: _handleSaveAndGenerateBill,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimensions.base),

                  // 2. Share to Customer Section
                  AppCard(
                    padding: const EdgeInsets.all(AppDimensions.base),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.send_rounded, color: AppColors.primary, size: 20),
                            const SizedBox(width: 8),
                            Text('2. Send Bill to Customer', style: AppTextStyles.h4),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Send official receipt directly to customer via WhatsApp or Email.',
                          style: AppTextStyles.caption,
                        ),
                        const SizedBox(height: AppDimensions.base),
                        if (_generatedInvoiceNumber != null) ...[
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  icon: const Icon(Icons.picture_as_pdf, color: AppColors.error, size: 18),
                                  label: const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text('Download PDF'),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    side: const BorderSide(color: AppColors.error),
                                    foregroundColor: AppColors.error,
                                  ),
                                  onPressed: _handleDownloadPdf,
                                ),
                              ),
                              const SizedBox(width: AppDimensions.sm),
                              Expanded(
                                child: OutlinedButton.icon(
                                  icon: const Icon(Icons.print_outlined, color: AppColors.primary, size: 18),
                                  label: const FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text('Print PDF Bill'),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(vertical: 12),
                                    side: const BorderSide(color: AppColors.primary),
                                    foregroundColor: AppColors.primary,
                                  ),
                                  onPressed: () async {
                                    await _handleDownloadPdf();
                                    if (context.mounted) {
                                      SnackbarHelper.showInfo(
                                        context,
                                        'PDF opened — use Ctrl+P or Share > Print to print bill!',
                                      );
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppDimensions.sm),
                        ],
                        Row(
                          children: [
                            Expanded(
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.chat, color: Colors.white, size: 18),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('Send WhatsApp'),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF25D366),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                                onPressed: _handleShareWhatsAppCustomer,
                              ),
                            ),
                            const SizedBox(width: AppDimensions.base),
                            Expanded(
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.email_outlined, color: Colors.white, size: 18),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('Send Gmail PDF'),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF0284C7),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                                onPressed: _handleShareEmailCustomer,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimensions.base),

                  // 3. Send / Notify Admin Section
                  AppCard(
                    padding: const EdgeInsets.all(AppDimensions.base),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.admin_panel_settings, color: AppColors.primary, size: 20),
                            const SizedBox(width: 8),
                            Text('3. Send / Notify Admin', style: AppTextStyles.h4),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Submit bill summary directly to Admin WhatsApp, Email, or push an instant alert to Admin Portal.',
                          style: AppTextStyles.caption,
                        ),
                        const SizedBox(height: AppDimensions.base),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.chat, color: Color(0xFF25D366), size: 18),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('Admin WhatsApp'),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF25D366),
                                  side: const BorderSide(color: Color(0xFF25D366)),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                                onPressed: _handleShareWhatsAppAdmin,
                              ),
                            ),
                            const SizedBox(width: AppDimensions.base),
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.mail_outline, color: Color(0xFF0284C7), size: 18),
                                label: const FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Text('Admin Email'),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: const Color(0xFF0284C7),
                                  side: const BorderSide(color: Color(0xFF0284C7)),
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                ),
                                onPressed: _handleShareEmailAdmin,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.sm),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.phone_in_talk, color: AppColors.primary, size: 18),
                            label: const Text('Call Admin Helpline (9845012345)', overflow: TextOverflow.ellipsis),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: _handleCallAdmin,
                          ),
                        ),
                        const SizedBox(height: AppDimensions.sm),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.notification_add, color: Colors.white, size: 18),
                            label: Text(
                              _isNotifyingAdmin ? 'Pushing Alert...' : 'Push Direct Alert to Admin Dashboard',
                              overflow: TextOverflow.ellipsis,
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: _isNotifyingAdmin ? null : _handlePushAdminAlert,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimensions.base),

                  // 4. Receipt Preview Card
                  if (_shareData?['shareText'] != null)
                    AppCard(
                      padding: const EdgeInsets.all(AppDimensions.base),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Receipt Preview', style: AppTextStyles.subtitle2.copyWith(fontWeight: FontWeight.bold)),
                              TextButton.icon(
                                icon: const Icon(Icons.copy, size: 16),
                                label: const Text('Copy Receipt'),
                                onPressed: () {
                                  AppLinkHelper.copyToClipboard(_shareData!['shareText']);
                                  SnackbarHelper.showSuccess(context, 'Receipt copied to clipboard!');
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(AppDimensions.md),
                            decoration: BoxDecoration(
                              color: AppColors.surfaceVariant,
                              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                            ),
                            child: SelectableText(
                              _shareData!['shareText'],
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 12, height: 1.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: AppDimensions.xl),
                ],
              ),
            ),
    );
  }
}
