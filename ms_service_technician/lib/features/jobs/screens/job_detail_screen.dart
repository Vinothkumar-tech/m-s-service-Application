import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/app_link_helper.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/status_chip.dart';
import '../controllers/job_controller.dart';
import '../models/job_model.dart';
import 'spare_parts_selector_screen.dart';
import 'technician_bill_dialog.dart';

class JobDetailScreen extends ConsumerStatefulWidget {
  final JobModel job;

  const JobDetailScreen({super.key, required this.job});

  @override
  ConsumerState<JobDetailScreen> createState() => _JobDetailScreenState();
}

class _JobDetailScreenState extends ConsumerState<JobDetailScreen> {
  late TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController(text: widget.job.technicianNotes);
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _saveNotes(JobModel current) {
    ref.read(jobControllerProvider.notifier).updateNotes(current.id, _notesController.text.trim());
    SnackbarHelper.showSuccess(context, 'Field inspection notes saved');
  }

  void _showAddCustomPartDialog(JobModel current) {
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
                ref.read(jobControllerProvider.notifier).addSparePart(
                      current.id,
                      SparePartModel(name: name, quantity: qty, unitPrice: price),
                    );
                Navigator.pop(ctx);
                SnackbarHelper.showSuccess(context, 'Spare part added to invoice');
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

  void _showCompleteJobModal(JobModel current) {
    String paymentMode = 'Cash';
    bool isPaid = false;
    final completionNotesCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusLg)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => Padding(
          padding: EdgeInsets.only(
            left: AppDimensions.base,
            right: AppDimensions.base,
            top: AppDimensions.base,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + AppDimensions.base,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Complete Service Job', style: AppTextStyles.h3),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const SizedBox(height: AppDimensions.sm),
              Text(
                'Total Payable by Customer: ${CurrencyFormatter.format(current.totalAmount)}',
                style: AppTextStyles.h4.copyWith(color: AppColors.success),
              ),
              const SizedBox(height: AppDimensions.base),
              AppTextField(
                label: 'Final Work Resolution Remarks',
                hint: 'e.g. Unit tested in cooling mode. Air temp 14°C achieved.',
                controller: completionNotesCtrl,
                maxLines: 2,
              ),
              const SizedBox(height: AppDimensions.base),
              const Text('Payment Settlement Mode:', style: AppTextStyles.subtitle2),
              const SizedBox(height: AppDimensions.xs),
              Wrap(
                spacing: AppDimensions.sm,
                runSpacing: AppDimensions.xs,
                children: ['Cash', 'UPI / QR', 'Card', 'Bill Later'].map((mode) {
                  final isSelected = paymentMode == mode;
                  return ChoiceChip(
                    label: Text(mode),
                    selected: isSelected,
                    onSelected: (val) {
                      if (val) {
                        setModalState(() {
                          paymentMode = mode;
                          isPaid = (mode != 'Bill Later');
                        });
                      }
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppDimensions.md),
              Row(
                children: [
                  Checkbox(
                    value: isPaid,
                    onChanged: (v) => setModalState(() => isPaid = v ?? false),
                  ),
                  const Expanded(
                    child: Text('Payment received in full from customer', style: AppTextStyles.bodyMedium),
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.base),
              AppButton(
                label: 'Confirm Completion & Open Bill',
                icon: Icons.check_circle_outline,
                isFullWidth: true,
                onPressed: () async {
                  await ref.read(jobControllerProvider.notifier).completeJob(
                        jobId: current.id,
                        paymentMode: paymentMode,
                        isPaid: isPaid,
                        finalNotes: completionNotesCtrl.text.trim(),
                      );
                  if (!context.mounted) return;
                  Navigator.pop(ctx);
                  SnackbarHelper.showSuccess(
                    context,
                    '✅ Work completed! Bill auto-created in Customer App & Admin notified.',
                  );
                  // Automatically open Bill screen for PDF, Gmail, WhatsApp & Print
                  final updatedList = ref.read(jobControllerProvider);
                  final updatedJob = updatedList.firstWhere(
                    (j) => j.id == current.id,
                    orElse: () => current.copyWith(status: 'Completed'),
                  );
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TechnicianBillDialog(job: updatedJob),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showCollectPaymentDialog(JobModel current) {
    String selectedMode = 'UPI / QR';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimensions.radiusLg)),
          title: const Text('Collect Customer Payment', style: AppTextStyles.h4),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Amount Due: ${CurrencyFormatter.format(current.totalAmount)}',
                style: AppTextStyles.h3.copyWith(color: AppColors.success),
              ),
              const SizedBox(height: AppDimensions.base),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: AppColors.border),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  ),
                  child: Column(
                    children: [
                      const Icon(Icons.qr_code_2_rounded, size: 100, color: AppColors.primary),
                      const SizedBox(height: 4),
                      Text('Scan with GPay / PhonePe / Paytm', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      const Text('MS Service Center • msservice@okaxis', style: TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppDimensions.base),
              const Text('Or select received payment method:', style: AppTextStyles.caption),
              const SizedBox(height: AppDimensions.xs),
              Wrap(
                spacing: 8,
                children: ['UPI / QR', 'Cash', 'Card'].map((m) {
                  return ChoiceChip(
                    label: Text(m),
                    selected: selectedMode == m,
                    onSelected: (val) {
                      if (val) setModalState(() => selectedMode = m);
                    },
                  );
                }).toList(),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                ref.read(jobControllerProvider.notifier).recordPayment(current.id, selectedMode);
                Navigator.pop(ctx);
                SnackbarHelper.showSuccess(context, 'Payment recorded as Paid ($selectedMode)');
              },
              child: const Text('Confirm Payment Received'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showServiceOtpDialog(JobModel current, {bool triggerArrival = true}) async {
    DateTime otpExpiresAt = current.serviceOtpExpiresAt ?? DateTime.now().add(const Duration(minutes: 10));

    // When clicking 'Reached Customer Place', generate a fresh 10-minute OTP in Customer App!
    if (triggerArrival) {
      final arrivalRes = await ref.read(jobControllerProvider.notifier).requestArrivalOtp(current.id);
      if (arrivalRes['otpExpiresAt'] is DateTime) {
        otpExpiresAt = arrivalRes['otpExpiresAt'] as DateTime;
      }
      if (mounted) {
        SnackbarHelper.showSuccess(
          context,
          '📍 Reached customer place! 10-min OTP generated in Customer App & Admin notified.',
        );
      }
    }

    if (!mounted) return;
    final verified = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ServiceOtpDialog(
        jobId: current.id,
        initialExpiresAt: otpExpiresAt,
      ),
    );
    if (verified == true && mounted) {
      SnackbarHelper.showSuccess(
        context,
        '✅ Correct Customer Verified OK! Live work duration timer started.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final jobs = ref.watch(jobControllerProvider);
    final current = jobs.firstWhere(
      (j) => j.id == widget.job.id,
      orElse: () => widget.job,
    );

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(current.id),
        actions: [
          IconButton(
            icon: const Icon(Icons.receipt_long_outlined),
            tooltip: 'Create / Share Bill',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => TechnicianBillDialog(job: current),
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.share_outlined),
            tooltip: 'Share job summary',
            onPressed: () async {
              try {
                final summary = '🔧 *M.S. SERVICE JOB SUMMARY*\n'
                    'Job ID: ${current.id}\n'
                    'Customer: ${current.customerName} (${current.customerPhone})\n'
                    'Address: ${current.customerAddress}\n'
                    'Service: ${current.serviceType}\n'
                    'Status: ${current.status}\n'
                    'Scheduled: ${DateFormatter.formatShortDate(current.scheduledDate)} • ${current.scheduledTime}\n'
                    'Technician Notes: ${current.technicianNotes}';
                await AppLinkHelper.copyToClipboard(summary);
                if (context.mounted) {
                  SnackbarHelper.showSuccess(context, 'Job details copied to clipboard!');
                }
              } catch (e) {
                if (context.mounted) {
                  SnackbarHelper.showInfo(context, 'Job details copied');
                }
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Status & Scheduled Slot Banner
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Current Job Status', style: AppTextStyles.caption),
                        const SizedBox(height: 4),
                        StatusChip(status: current.status, fontSize: 13),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text('Scheduled Time', style: AppTextStyles.caption),
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${DateFormatter.formatShortDate(current.scheduledDate)} • ${current.scheduledTime}',
                            style: AppTextStyles.h4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Live Work Duration Timer Banner (Runs after OTP Verification!)
            if (current.status == 'In Progress' ||
                (current.isServiceOtpVerified && current.workStartedAt != null)) ...[
              _LiveWorkTimerCard(
                workStartedAt: current.workStartedAt ?? DateTime.now(),
                workCompletedAt: (current.status == 'Completed' || current.status == 'Closed')
                    ? (current.workCompletedAt ?? current.completedAt ?? DateTime.now())
                    : null,
                isRunning: current.status == 'In Progress',
              ),
              const SizedBox(height: AppDimensions.base),
            ],

            // Customer Contact Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              hasShadow: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(current.customerName, style: AppTextStyles.h3),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          current.customerId.isNotEmpty ? current.customerId : 'CUST-${current.id.replaceAll(RegExp(r'\D'), '')}',
                          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Row(
                    children: [
                      const Icon(Icons.phone, size: 16, color: AppColors.textSecondary),
                      const SizedBox(width: AppDimensions.xs),
                      Text(current.customerPhone, style: AppTextStyles.bodyMedium),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.location_on, size: 16, color: AppColors.error),
                      const SizedBox(width: AppDimensions.xs),
                      Expanded(
                        child: Text(
                          current.customerAddress,
                          style: AppTextStyles.bodySmall,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.md),
                  const Divider(),
                  const SizedBox(height: AppDimensions.sm),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.call, size: 18),
                          label: const Text('Call Customer'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.success,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            AppLinkHelper.makePhoneCall(current.customerPhone);
                            SnackbarHelper.showInfo(context, 'Dialing customer ${current.customerPhone}...');
                          },
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.directions, size: 18, color: AppColors.info),
                          label: const Text('Navigate (GPS)'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.info,
                            side: const BorderSide(color: AppColors.info),
                          ),
                          onPressed: () {
                            SnackbarHelper.showInfo(context, 'Routing Google Maps to destination...');
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  Center(
                    child: TextButton.icon(
                      icon: const Icon(Icons.support_agent, size: 16, color: AppColors.primary),
                      label: const Text('Need Help? Call Office Helpline (9845012345)'),
                      onPressed: () {
                        AppLinkHelper.makePhoneCall('9845012345');
                        SnackbarHelper.showInfo(context, 'Dialing Admin Office Helpline (9845012345)...');
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Service Details Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Service Order Details', style: AppTextStyles.h4),
                  const SizedBox(height: AppDimensions.sm),
                  Text(current.serviceType, style: AppTextStyles.subtitle1.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppDimensions.md),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Customer Reported Complaint:', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text(current.complaintDescription, style: AppTextStyles.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Spare Parts & Cost Breakdown Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Billing & Spare Parts',
                          style: AppTextStyles.h4,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (current.status != 'Completed' && current.status != 'Cancelled')
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
                                  for (final part in selected) {
                                    ref.read(jobControllerProvider.notifier).addSparePart(current.id, part);
                                  }
                                  if (context.mounted) {
                                    SnackbarHelper.showSuccess(context, '${selected.length} spare parts added');
                                  }
                                }
                              },
                            ),
                            TextButton.icon(
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(Icons.add, size: 15),
                              label: const Text('Custom', style: TextStyle(fontSize: 12)),
                              onPressed: () => _showAddCustomPartDialog(current),
                            ),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Standard Service Labour Charge',
                          style: AppTextStyles.bodyMedium,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(CurrencyFormatter.format(current.serviceCharge), style: AppTextStyles.bodyMedium),
                    ],
                  ),
                  const Divider(height: AppDimensions.base),
                  if (current.spareParts.isEmpty)
                    Text('No spare parts charged yet.', style: AppTextStyles.caption.copyWith(fontStyle: FontStyle.italic))
                  else
                    ...current.spareParts.asMap().entries.map((entry) {
                      final i = entry.key;
                      final part = entry.value;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${part.name} (x${part.quantity})',
                                style: AppTextStyles.bodySmall,
                              ),
                            ),
                            Text(CurrencyFormatter.format(part.totalPrice), style: AppTextStyles.bodySmall),
                            if (current.status != 'Completed')
                              IconButton(
                                icon: const Icon(Icons.delete_outline, size: 16, color: AppColors.error),
                                onPressed: () {
                                  ref.read(jobControllerProvider.notifier).removeSparePart(current.id, i);
                                },
                              ),
                          ],
                        ),
                      );
                    }),
                  const Divider(height: AppDimensions.base),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Grand Total Payable',
                          style: AppTextStyles.h4.copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        CurrencyFormatter.format(current.totalAmount),
                        style: AppTextStyles.h3.copyWith(color: AppColors.success),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Payment Status: ${current.paymentStatus} (${current.paymentMode})',
                          style: AppTextStyles.caption,
                        ),
                      ),
                      if (current.status == 'Completed' && current.paymentStatus == 'Pending')
                        TextButton(
                          onPressed: () => _showCollectPaymentDialog(current),
                          child: const Text('Collect Now'),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.base),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      icon: const Icon(Icons.receipt_long, size: 18),
                      label: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text('Create & Share Official Bill (WhatsApp / Email)'),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                        ),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TechnicianBillDialog(job: current),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Technician Notes Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Technician Inspection Remarks',
                          style: AppTextStyles.h4,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        icon: const Icon(Icons.save_outlined, size: 16),
                        label: const Text('Save Notes'),
                        onPressed: () => _saveNotes(current),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  TextField(
                    controller: _notesController,
                    maxLines: 3,
                    style: AppTextStyles.bodyMedium,
                    decoration: const InputDecoration(
                      hintText: 'Record findings, refrigerant pressure, spare serials, customer observations...',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.xl),

            // Primary Workflow Actions Bar
            _buildActionButtons(current, theme),
            const SizedBox(height: AppDimensions.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(JobModel current, ThemeData theme) {
    if (current.status == 'Assigned') {
      return AppButton(
        label: 'Accept Complaint (OK) & Start Travel',
        icon: Icons.directions_bike_rounded,
        isFullWidth: true,
        onPressed: () {
          ref.read(jobControllerProvider.notifier).startTravel(current.id);
          SnackbarHelper.showSuccess(
            context,
            '✅ Complaint accepted! Customer & Admin notified that you are on the way.',
          );
        },
      );
    }

    if (current.status == 'On The Way') {
      return AppButton(
        label: 'Reached Customer Place (Generate 10-Min OTP)',
        icon: Icons.location_on_rounded,
        isFullWidth: true,
        color: AppColors.primary,
        onPressed: () => _showServiceOtpDialog(current, triggerArrival: true),
      );
    }

    if (current.status == 'Arrived') {
      return Column(
        children: [
          AppButton(
            label: 'Enter Customer 4-Digit OTP & Start Timer',
            icon: Icons.security_rounded,
            isFullWidth: true,
            color: AppColors.primary,
            onPressed: () => _showServiceOtpDialog(current, triggerArrival: false),
          ),
          const SizedBox(height: AppDimensions.sm),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(AppDimensions.buttonHeightMd),
            ),
            icon: const Icon(Icons.refresh, size: 18),
            label: const Text('Resend 10-Min OTP to Customer App'),
            onPressed: () async {
              final res = await ref.read(jobControllerProvider.notifier).requestArrivalOtp(current.id, resend: true);
              if (context.mounted) {
                if (res['success'] == true) {
                  SnackbarHelper.showSuccess(context, 'Fresh 10-min OTP generated in Customer App!');
                } else {
                  SnackbarHelper.showError(context, res['message'] ?? 'Could not resend OTP.');
                }
              }
            },
          ),
        ],
      );
    }

    if (current.status == 'In Progress') {
      return Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.warning,
                side: const BorderSide(color: AppColors.warning),
                minimumSize: const Size.fromHeight(AppDimensions.buttonHeightMd),
              ),
              onPressed: () {
                ref.read(jobControllerProvider.notifier).markSpareRequired(
                      current.id,
                      'Defective part identified during testing. Awaiting replacement.',
                    );
                SnackbarHelper.showInfo(context, 'Job marked as Spare Required.');
              },
              child: const Text('Need Spares'),
            ),
          ),
          const SizedBox(width: AppDimensions.sm),
          Expanded(
            flex: 2,
            child: AppButton(
              label: 'Complete Service',
              icon: Icons.check_circle_outline,
              isFullWidth: true,
              color: AppColors.success,
              onPressed: () => _showCompleteJobModal(current),
            ),
          ),
        ],
      );
    }

    if (current.status == 'Spare Required') {
      return AppButton(
        label: 'Parts Received & Resume Service',
        icon: Icons.play_arrow_rounded,
        isFullWidth: true,
        onPressed: () {
          ref.read(jobControllerProvider.notifier).startWork(current.id);
          SnackbarHelper.showSuccess(context, 'Spares received. Work resumed to In Progress.');
        },
      );
    }

    if (current.status == 'Completed') {
      if (current.paymentStatus == 'Pending') {
        return AppButton(
          label: 'Collect & Settle Payment (${CurrencyFormatter.format(current.totalAmount)})',
          icon: Icons.payments_outlined,
          isFullWidth: true,
          color: AppColors.primary,
          onPressed: () => _showCollectPaymentDialog(current),
        );
      }
      return Container(
        padding: const EdgeInsets.all(AppDimensions.base),
        decoration: BoxDecoration(
          color: AppColors.successLight,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.verified, color: AppColors.success, size: 24),
            const SizedBox(width: AppDimensions.sm),
            Expanded(
              child: Text(
                'Job Completed & Payment Received (${current.paymentMode})',
                style: AppTextStyles.h4.copyWith(color: AppColors.success),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }
}

class _LiveWorkTimerCard extends StatefulWidget {
  final DateTime workStartedAt;
  final DateTime? workCompletedAt;
  final bool isRunning;

  const _LiveWorkTimerCard({
    required this.workStartedAt,
    this.workCompletedAt,
    required this.isRunning,
  });

  @override
  State<_LiveWorkTimerCard> createState() => _LiveWorkTimerCardState();
}

class _LiveWorkTimerCardState extends State<_LiveWorkTimerCard> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.isRunning) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void didUpdateWidget(covariant _LiveWorkTimerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRunning && _timer == null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!widget.isRunning && _timer != null) {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _fmt(Duration d) {
    final s = d.inSeconds < 0 ? 0 : d.inSeconds;
    final h = (s ~/ 3600).toString().padLeft(2, '0');
    final m = ((s % 3600) ~/ 60).toString().padLeft(2, '0');
    final sec = (s % 60).toString().padLeft(2, '0');
    return '$h:$m:$sec';
  }

  @override
  Widget build(BuildContext context) {
    final end = widget.isRunning ? DateTime.now() : (widget.workCompletedAt ?? DateTime.now());
    final elapsed = end.difference(widget.workStartedAt);
    final isRunning = widget.isRunning;

    return AppCard(
      padding: const EdgeInsets.all(AppDimensions.base),
      color: isRunning ? AppColors.successLight : AppColors.primaryLight.withValues(alpha: 0.25),
      border: Border.all(color: isRunning ? AppColors.success : AppColors.primary, width: 1.5),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isRunning ? AppColors.success : AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: Icon(
              isRunning ? Icons.timer_rounded : Icons.check_circle_outline,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isRunning
                      ? '✅ Correct Customer Verified • Work Running'
                      : '✅ Service Completed • Total Work Time',
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.bold,
                    color: isRunning ? AppColors.success : AppColors.primary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  _fmt(elapsed),
                  style: AppTextStyles.h2.copyWith(
                    color: isRunning ? AppColors.success : AppColors.primary,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ServiceOtpDialog extends ConsumerStatefulWidget {
  final String jobId;
  final DateTime initialExpiresAt;

  const _ServiceOtpDialog({
    required this.jobId,
    required this.initialExpiresAt,
  });

  @override
  ConsumerState<_ServiceOtpDialog> createState() => _ServiceOtpDialogState();
}

class _ServiceOtpDialogState extends ConsumerState<_ServiceOtpDialog> {
  final TextEditingController _otpController = TextEditingController();
  late DateTime _otpExpiresAt;
  Timer? _countdownTimer;
  bool _isSubmitting = false;
  bool _isResending = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _otpExpiresAt = widget.initialExpiresAt;
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _otpController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = _otpExpiresAt.difference(DateTime.now());
    final isExpired = remaining.inSeconds <= 0;
    final remMins = isExpired ? '00' : (remaining.inSeconds ~/ 60).toString().padLeft(2, '0');
    final remSecs = isExpired ? '00' : (remaining.inSeconds % 60).toString().padLeft(2, '0');

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
      ),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: const BoxDecoration(
              color: AppColors.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.security, color: AppColors.primary, size: 24),
          ),
          const SizedBox(width: AppDimensions.sm),
          const Expanded(
            child: Text('Enter Customer Service OTP', style: AppTextStyles.h4),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'A 4-digit OTP (valid for 10 minutes) is generated in the Customer App. Ask customer for the OTP and enter it below:',
              style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
            ),
            const SizedBox(height: AppDimensions.sm),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isExpired ? AppColors.errorLight : AppColors.warningLight,
                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                border: Border.all(
                  color: isExpired ? AppColors.error : AppColors.warning,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isExpired ? Icons.timer_off_outlined : Icons.timer_outlined,
                    size: 18,
                    color: isExpired ? AppColors.error : AppColors.warning,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        isExpired
                            ? 'OTP Expired (10 mins over) — Tap Resend OTP'
                            : 'OTP Valid For: $remMins:$remSecs remaining',
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.bold,
                          color: isExpired ? AppColors.error : AppColors.warning,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.md),
            Center(
              child: SizedBox(
                width: 220,
                child: TextField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  autofocus: true,
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 10,
                    color: AppColors.primary,
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '••••',
                    hintStyle: TextStyle(
                      fontSize: 26,
                      letterSpacing: 10,
                      color: Colors.grey.shade400,
                    ),
                    filled: true,
                    fillColor: AppColors.surfaceVariant,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      borderSide: const BorderSide(color: AppColors.primary, width: 2),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      borderSide: BorderSide(color: AppColors.primary.withValues(alpha: 0.5)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      borderSide: const BorderSide(color: AppColors.primary, width: 2),
                    ),
                  ),
                ),
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: AppDimensions.sm),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.error, size: 16),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: AppTextStyles.caption.copyWith(color: AppColors.error, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppDimensions.sm),
            Center(
              child: TextButton.icon(
                icon: Icon(
                  Icons.refresh,
                  size: 16,
                  color: isExpired ? AppColors.primary : AppColors.textMuted,
                ),
                label: Text(
                  _isResending
                      ? 'Regenerating 10-Min OTP...'
                      : (isExpired ? 'Resend New 10-Min OTP Now' : 'Resend OTP'),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: isExpired ? FontWeight.bold : FontWeight.normal,
                    color: isExpired ? AppColors.primary : AppColors.textSecondary,
                  ),
                ),
                onPressed: _isResending
                    ? null
                    : () async {
                        setState(() {
                          _isResending = true;
                          _errorMessage = null;
                        });
                        final res = await ref
                            .read(jobControllerProvider.notifier)
                            .requestArrivalOtp(widget.jobId, resend: true);
                        if (!mounted) return;
                        setState(() {
                          _isResending = false;
                          if (res['otpExpiresAt'] is DateTime) {
                            _otpExpiresAt = res['otpExpiresAt'] as DateTime;
                          } else {
                            _otpExpiresAt = DateTime.now().add(const Duration(minutes: 10));
                          }
                          _otpController.clear();
                        });
                        SnackbarHelper.showInfo(
                          context,
                          'Fresh 10-minute OTP generated & sent to Customer App!',
                        );
                      },
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimensions.radiusMd)),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          ),
          onPressed: _isSubmitting || isExpired
              ? null
              : () async {
                  final code = _otpController.text.trim();
                  if (code.isEmpty) {
                    setState(() => _errorMessage = 'Please enter the 4-digit OTP code from customer.');
                    return;
                  }
                  setState(() {
                    _isSubmitting = true;
                    _errorMessage = null;
                  });
                  final res = await ref.read(jobControllerProvider.notifier).verifyServiceOtp(widget.jobId, code);
                  if (!mounted) return;
                  if (res['success'] == true) {
                    Navigator.pop(context, true);
                  } else {
                    setState(() {
                      _isSubmitting = false;
                      _errorMessage = res['message'] ?? 'Invalid OTP. Please check with customer.';
                    });
                  }
                },
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Text('Verify OTP & Start Timer'),
        ),
      ],
    );
  }
}
