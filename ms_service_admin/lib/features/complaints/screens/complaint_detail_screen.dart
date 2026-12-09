import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../technicians/controllers/technician_controller.dart';
import '../controllers/complaint_controller.dart';
import '../models/complaint_model.dart';

class ComplaintDetailScreen extends ConsumerStatefulWidget {
  final ComplaintModel complaint;

  const ComplaintDetailScreen({super.key, required this.complaint});

  @override
  ConsumerState<ComplaintDetailScreen> createState() => _ComplaintDetailScreenState();
}

class _ComplaintDetailScreenState extends ConsumerState<ComplaintDetailScreen> {
  void _showResponseDialog(ComplaintModel current) {
    final controller = TextEditingController(text: current.response ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Respond to Complaint', style: AppTextStyles.h4),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Enter official response / action plan...',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                ref.read(complaintControllerProvider.notifier).respondToComplaint(current.id, text);
                Navigator.pop(ctx);
                SnackbarHelper.showSuccess(context, 'Response recorded');
              }
            },
            child: const Text('Save Response'),
          ),
        ],
      ),
    );
  }

  void _showResolveDialog(ComplaintModel current) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Resolve Complaint', style: AppTextStyles.h4),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Enter resolution details (e.g. Free revisit done, customer satisfied)...',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                ref.read(complaintControllerProvider.notifier).resolveComplaint(current.id, text);
                Navigator.pop(ctx);
                SnackbarHelper.showSuccess(context, 'Complaint marked as Resolved');
              }
            },
            child: const Text('Mark Resolved'),
          ),
        ],
      ),
    );
  }

  void _showAssignTechSheet(ComplaintModel current) {
    final techs = ref.read(technicianControllerProvider).where((t) => t.status == 'Active').toList();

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
              Text('Assign Technician for Follow-up', style: AppTextStyles.h3),
              const Divider(height: AppDimensions.base),
              Expanded(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: techs.length,
                  itemBuilder: (context, index) {
                    final t = techs[index];
                    return ListTile(
                      leading: CircleAvatar(child: Text(t.name.substring(0, 1))),
                      title: Text(t.name, style: AppTextStyles.h4),
                      subtitle: Text('${t.role} • ${t.specialties.join(", ")}'),
                      onTap: () {
                        ref.read(complaintControllerProvider.notifier).assignTechnician(current.id, t.id, t.name);
                        Navigator.pop(ctx);
                        SnackbarHelper.showSuccess(context, 'Technician ${t.name} assigned');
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
    final allComplaints = ref.watch(complaintControllerProvider);
    final current = allComplaints.firstWhere(
      (c) => c.id == widget.complaint.id,
      orElse: () => widget.complaint,
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(current.id),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Complaint Header Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(current.id, style: AppTextStyles.h3),
                      StatusChip(status: current.status),
                    ],
                  ),
                  const Divider(height: AppDimensions.base),
                  Text('Customer: ${current.customerName}', style: AppTextStyles.h4),
                  Text('Mobile: ${current.customerMobile}', style: AppTextStyles.bodySmall),
                  const SizedBox(height: AppDimensions.sm),
                  Text('Issue Category: ${current.complaintType}', style: AppTextStyles.subtitle2.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(current.description, style: AppTextStyles.bodyMedium),
                  const SizedBox(height: 6),
                  Text('Lodged on: ${DateFormatter.formatDateTime(current.createdAt)}', style: AppTextStyles.caption),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Assigned Technician Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Assigned Technician', style: AppTextStyles.caption),
                        Text(
                          current.technicianName ?? 'Not Assigned',
                          style: AppTextStyles.h4.copyWith(
                            color: current.technicianName != null ? AppColors.textPrimary : AppColors.error,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppDimensions.sm),
                  TextButton.icon(
                    icon: const Icon(Icons.person_add_alt, size: 16),
                    label: Text(current.technicianName != null ? 'Reassign' : 'Assign Tech'),
                    onPressed: () => _showAssignTechSheet(current),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Official Response Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Official Response', style: AppTextStyles.h4),
                      IconButton(
                        icon: const Icon(Icons.edit_note, size: 20),
                        tooltip: 'Edit Response',
                        onPressed: () => _showResponseDialog(current),
                      ),
                    ],
                  ),
                  const Divider(height: AppDimensions.sm),
                  Text(
                    current.response ?? 'No official response recorded yet.',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: current.response != null ? AppColors.textPrimary : AppColors.textMuted,
                      fontStyle: current.response != null ? FontStyle.normal : FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Resolution Card
            if (current.resolution != null || current.status == 'Resolved' || current.status == 'Closed') ...[
              AppCard(
                padding: const EdgeInsets.all(AppDimensions.base),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.verified, color: AppColors.success, size: 20),
                        const SizedBox(width: AppDimensions.sm),
                        Text('Resolution Details', style: AppTextStyles.h4),
                      ],
                    ),
                    const Divider(height: AppDimensions.sm),
                    Text(current.resolution ?? 'Complaint resolved successfully.', style: AppTextStyles.bodyMedium),
                    if (current.resolvedAt != null) ...[
                      const SizedBox(height: 4),
                      Text('Resolved on: ${DateFormatter.formatDateTime(current.resolvedAt)}', style: AppTextStyles.caption),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppDimensions.base),
            ],

            // Action Buttons
            if (current.status != 'Closed') ...[
              Row(
                children: [
                  if (current.status != 'Resolved') ...[
                    Expanded(
                      child: AppButton(
                        label: 'Respond',
                        icon: Icons.reply,
                        onPressed: () => _showResponseDialog(current),
                      ),
                    ),
                    const SizedBox(width: AppDimensions.sm),
                    Expanded(
                      child: AppButton(
                        label: 'Resolve',
                        type: AppButtonType.secondary,
                        icon: Icons.check_circle_outline,
                        onPressed: () => _showResolveDialog(current),
                      ),
                    ),
                  ] else ...[
                    Expanded(
                      child: AppButton(
                        label: 'Close Complaint',
                        icon: Icons.archive_outlined,
                        onPressed: () {
                          ref.read(complaintControllerProvider.notifier).closeComplaint(current.id);
                          SnackbarHelper.showSuccess(context, 'Complaint closed');
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: AppDimensions.xl),
          ],
        ),
      ),
    );
  }
}
