import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../../shared/widgets/status_chip.dart';
import '../controllers/service_controller.dart';
import '../models/service_model.dart';
import '../widgets/service_workflow_timeline.dart';

class ServiceDetailScreen extends ConsumerStatefulWidget {
  final ServiceModel service;

  const ServiceDetailScreen({super.key, required this.service});

  @override
  ConsumerState<ServiceDetailScreen> createState() => _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends ConsumerState<ServiceDetailScreen> {
  void _addSparePartDialog(ServiceModel current) {
    final nameController = TextEditingController();
    final qtyController = TextEditingController(text: '1');
    final priceController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Spare Part', style: AppTextStyles.h4),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Part Name *', hintText: 'e.g. Copper Flare Nut'),
            ),
            const SizedBox(height: AppDimensions.sm),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: qtyController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Qty *'),
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: TextField(
                    controller: priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Unit Price (₹) *'),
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
              final name = nameController.text.trim();
              final qty = int.tryParse(qtyController.text) ?? 1;
              final price = double.tryParse(priceController.text) ?? 0.0;
              if (name.isNotEmpty && price > 0) {
                ref.read(serviceControllerProvider.notifier).addSparePart(
                      current.id,
                      SparePartModel(name: name, quantity: qty, unitPrice: price),
                    );
                Navigator.pop(ctx);
                SnackbarHelper.showSuccess(context, 'Spare part added');
              }
            },
            child: const Text('Add Part'),
          ),
        ],
      ),
    );
  }

  void _showUpdateStatusSheet(ServiceModel current) {
    const allStatuses = [
      'Pending',
      'Approved',
      'Assigned',
      'On The Way',
      'Arrived',
      'In Progress',
      'Spare Required',
      'Completed',
      'Bill Pending',
      'Paid',
      'Closed',
      'Cancelled',
    ];

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusXl)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.base),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Update Service Status', style: AppTextStyles.h3),
              const SizedBox(height: 4),
              const Text('Select the new status for this service order:', style: AppTextStyles.caption),
              const Divider(height: AppDimensions.base),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: allStatuses.length,
                  itemBuilder: (context, index) {
                    final st = allStatuses[index];
                    final isCurrent = st == current.status;
                    return ListTile(
                      title: Text(st, style: AppTextStyles.bodyMedium),
                      trailing: isCurrent ? const Icon(Icons.check, color: AppColors.success) : null,
                      onTap: () {
                        ref.read(serviceControllerProvider.notifier).updateStatus(current.id, st);
                        Navigator.pop(ctx);
                        SnackbarHelper.showSuccess(context, 'Status updated to $st');
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allServices = ref.watch(serviceControllerProvider);
    final current = allServices.firstWhere(
      (s) => s.id == widget.service.id,
      orElse: () => widget.service,
    );
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(current.id),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Live Status',
            onPressed: () async {
              await ref.read(serviceControllerProvider.notifier).loadServices();
              if (context.mounted) {
                SnackbarHelper.showSuccess(context, 'Live status refreshed from server!');
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.published_with_changes_outlined),
            tooltip: 'Update Status',
            onPressed: () => _showUpdateStatusSheet(current),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Timeline Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: ServiceWorkflowTimeline(currentStatus: current.status),
            ),
            const SizedBox(height: AppDimensions.base),

            // Order & Customer Details Card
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
                          current.serviceType,
                          style: AppTextStyles.h3,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      StatusChip(status: current.status),
                    ],
                  ),
                  const Divider(height: AppDimensions.base),
                  _buildDetailRow('Customer Name', current.customerName),
                  _buildDetailRow('Mobile Number', current.customerMobile),
                  _buildDetailRow('Service Address', current.customerAddress),
                  _buildDetailRow('Scheduled Slot', '${DateFormatter.formatDate(current.scheduledDate)} at ${current.scheduledTime}'),
                  _buildDetailRow('Complaint', current.description),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Assigned Technician Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Assigned Technician', style: AppTextStyles.h4),
                      TextButton.icon(
                        icon: const Icon(Icons.person_pin_outlined, size: 16),
                        label: Text(current.technicianId != null ? 'Reassign' : 'Assign'),
                        onPressed: () => Navigator.pushNamed(
                          context,
                          RouteNames.technicianAssign,
                          arguments: current,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: AppDimensions.sm),
                  if (current.technicianName != null) ...[
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 20,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Text(
                            current.technicianName!.substring(0, 1),
                            style: AppTextStyles.h4.copyWith(color: theme.colorScheme.primary),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(current.technicianName!, style: AppTextStyles.h4),
                              Text('ID: ${current.technicianId}', style: AppTextStyles.caption),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(AppDimensions.md),
                      decoration: BoxDecoration(
                        color: AppColors.errorLight,
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.warning_amber_rounded, color: AppColors.error, size: 20),
                          const SizedBox(width: AppDimensions.sm),
                          const Expanded(
                            child: Text(
                              'No technician assigned yet. Tap Assign above to allocate.',
                              style: TextStyle(color: AppColors.error, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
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
                      Text('Spare Parts & Costing', style: AppTextStyles.h4),
                      TextButton.icon(
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add Spare'),
                        onPressed: () => _addSparePartDialog(current),
                      ),
                    ],
                  ),
                  const Divider(height: AppDimensions.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Standard Service Charge', style: AppTextStyles.bodyMedium),
                      Text(CurrencyFormatter.format(current.serviceCharge), style: AppTextStyles.bodyMedium),
                    ],
                  ),
                  if (current.spareParts.isNotEmpty) ...[
                    const SizedBox(height: AppDimensions.sm),
                    ...current.spareParts.map((sp) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('${sp.name} (x${sp.quantity})', style: AppTextStyles.caption),
                              Text(CurrencyFormatter.format(sp.totalPrice), style: AppTextStyles.caption),
                            ],
                          ),
                        )),
                  ],
                  const Divider(height: AppDimensions.base),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total Bill Amount', style: AppTextStyles.h4),
                      Text(
                        CurrencyFormatter.format(current.grandTotal),
                        style: AppTextStyles.h3.copyWith(color: AppColors.success),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Technician Inspection Notes
            if (current.technicianNotes.isNotEmpty) ...[
              AppCard(
                padding: const EdgeInsets.all(AppDimensions.base),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Technician Field Notes', style: AppTextStyles.h4),
                    const Divider(height: AppDimensions.sm),
                    Text(current.technicianNotes, style: AppTextStyles.bodyMedium),
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.base),
            ],

            // Customer Feedback
            if (current.feedbackRating != null) ...[
              AppCard(
                padding: const EdgeInsets.all(AppDimensions.base),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Customer Feedback', style: AppTextStyles.h4),
                    const Divider(height: AppDimensions.sm),
                    Row(
                      children: [
                        const Icon(Icons.star, color: AppColors.accent, size: 18),
                        const SizedBox(width: 4),
                        Text('${current.feedbackRating} / 5.0', style: AppTextStyles.h4),
                      ],
                    ),
                    if (current.feedbackComment != null) ...[
                      const SizedBox(height: 4),
                      Text('"${current.feedbackComment}"', style: AppTextStyles.bodySmall),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.base),
            ],

            // Admin Action Buttons
            Row(
              children: [
                if (current.status == 'Pending') ...[
                  Expanded(
                    child: AppButton(
                      label: 'Approve',
                      icon: Icons.check,
                      onPressed: () {
                        ref.read(serviceControllerProvider.notifier).approveService(current.id);
                        SnackbarHelper.showSuccess(context, 'Service request approved');
                      },
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  Expanded(
                    child: AppButton(
                      label: 'Reject',
                      type: AppButtonType.danger,
                      icon: Icons.close,
                      onPressed: () async {
                        final confirmed = await ConfirmationDialog.show(
                          context: context,
                          title: 'Reject Service Request',
                          message: 'Are you sure you want to reject this request?',
                          confirmLabel: 'Reject',
                        );
                        if (confirmed == true && context.mounted) {
                          ref.read(serviceControllerProvider.notifier).rejectService(current.id);
                          SnackbarHelper.showSuccess(context, 'Service request rejected');
                        }
                      },
                    ),
                  ),
                ] else if (current.status != 'Closed' && current.status != 'Cancelled') ...[
                  Expanded(
                    child: AppButton(
                      label: 'Close Order',
                      icon: Icons.archive_outlined,
                      onPressed: () async {
                        final confirmed = await ConfirmationDialog.show(
                          context: context,
                          title: 'Close Service Request',
                          message: 'Are you sure you want to mark this service request as Closed?',
                          confirmLabel: 'Close Service',
                          confirmColor: theme.colorScheme.primary,
                        );
                        if (confirmed == true && context.mounted) {
                          ref.read(serviceControllerProvider.notifier).closeService(current.id);
                          SnackbarHelper.showSuccess(context, 'Service order closed');
                        }
                      },
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: AppDimensions.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: AppTextStyles.caption),
          ),
          Expanded(
            child: Text(value, style: AppTextStyles.bodyMedium),
          ),
        ],
      ),
    );
  }
}
