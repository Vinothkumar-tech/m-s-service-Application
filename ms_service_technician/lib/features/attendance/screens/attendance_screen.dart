import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/status_chip.dart';
import '../controllers/attendance_controller.dart';

class AttendanceScreen extends ConsumerStatefulWidget {
  final bool showBackButton;

  const AttendanceScreen({super.key, this.showBackButton = false});

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen> {
  void _showApplyLeaveModal() {
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    String leaveType = 'Casual Leave';
    final reasonController = TextEditingController();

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
                  const Text('Apply for Leave / Permission', style: AppTextStyles.h3),
                  IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
              const SizedBox(height: AppDimensions.base),
              const Text('Select Leave Type:', style: AppTextStyles.subtitle2),
              const SizedBox(height: AppDimensions.xs),
              Wrap(
                spacing: 8,
                children: ['Casual Leave', 'Sick Leave', 'Half Day', 'Permission (2 hrs)'].map((t) {
                  return ChoiceChip(
                    label: Text(t),
                    selected: leaveType == t,
                    onSelected: (val) {
                      if (val) setModalState(() => leaveType = t);
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: AppDimensions.base),
              Row(
                children: [
                  Expanded(
                    child: Text('Date: ${DateFormatter.formatDate(selectedDate)}', style: AppTextStyles.h4),
                  ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: const Text('Pick Date'),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: selectedDate,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 60)),
                      );
                      if (picked != null) {
                        setModalState(() => selectedDate = picked);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: AppDimensions.base),
              AppTextField(
                label: 'Reason for Leave',
                hint: 'e.g. Urgent family matter / Personal medical checkup',
                controller: reasonController,
                maxLines: 2,
              ),
              const SizedBox(height: AppDimensions.lg),
              AppButton(
                label: 'Submit Leave Application',
                icon: Icons.send_rounded,
                isFullWidth: true,
                onPressed: () {
                  final reason = reasonController.text.trim();
                  if (reason.isEmpty) {
                    SnackbarHelper.showError(context, 'Please specify a reason');
                    return;
                  }
                  ref.read(attendanceControllerProvider.notifier).applyLeave(
                        date: selectedDate,
                        leaveType: leaveType,
                        reason: reason,
                      );
                  Navigator.pop(ctx);
                  SnackbarHelper.showSuccess(context, 'Leave application submitted to Admin dispatch');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final attendanceLogs = ref.watch(attendanceControllerProvider);
    final attendanceNotifier = ref.read(attendanceControllerProvider.notifier);
    final isPunchedIn = attendanceNotifier.isPunchedIn;
    final today = attendanceNotifier.todayRecord;

    final presentCount = attendanceLogs.where((a) => a.status == 'Present').length;
    final leaveCount = attendanceLogs.where((a) => a.status.contains('Leave')).length;
    final weekOffCount = attendanceLogs.where((a) => a.status == 'Week Off').length;

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Attendance & Shift Log'),
        automaticallyImplyLeading: widget.showBackButton,
        actions: [
          IconButton(
            icon: const Icon(Icons.event_note_outlined),
            tooltip: 'Apply for Leave',
            onPressed: _showApplyLeaveModal,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Shift Clock Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              hasShadow: true,
              color: Colors.white,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Today', style: AppTextStyles.caption),
                          Text(DateFormatter.formatDate(DateTime.now()), style: AppTextStyles.h4),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: isPunchedIn ? AppColors.successLight : AppColors.warningLight,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                        ),
                        child: Text(
                          isPunchedIn ? '● Shift Active' : '○ Not Clocked In',
                          style: AppTextStyles.caption.copyWith(
                            color: isPunchedIn ? AppColors.success : AppColors.warning,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.base),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(AppDimensions.md),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Check-In Time', style: AppTextStyles.caption),
                              const SizedBox(height: 2),
                              Text(today?.checkIn ?? '--:--', style: AppTextStyles.h4),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(AppDimensions.md),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Check-Out Time', style: AppTextStyles.caption),
                              const SizedBox(height: 2),
                              Text(today?.checkOut ?? '--:--', style: AppTextStyles.h4),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.base),
                  AppButton(
                    label: isPunchedIn ? 'Punch Out Shift' : 'Punch In (Start Shift)',
                    icon: isPunchedIn ? Icons.logout : Icons.login,
                    isFullWidth: true,
                    color: isPunchedIn ? AppColors.error : theme.colorScheme.primary,
                    onPressed: () {
                      if (isPunchedIn) {
                        attendanceNotifier.punchOut();
                        SnackbarHelper.showSuccess(context, 'Check-out punch saved');
                      } else {
                        attendanceNotifier.punchIn('Field Hub GPS, Chennai');
                        SnackbarHelper.showSuccess(context, 'Check-in punch saved (08:50 AM)');
                      }
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Monthly Metrics Cards
            Row(
              children: [
                Expanded(
                  child: AppCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Present Days', style: AppTextStyles.caption),
                        const SizedBox(height: 4),
                        Text('$presentCount', style: AppTextStyles.kpiValue.copyWith(color: AppColors.success, fontSize: 20)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: AppCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Leaves Taken', style: AppTextStyles.caption),
                        const SizedBox(height: 4),
                        Text('$leaveCount', style: AppTextStyles.kpiValue.copyWith(color: AppColors.error, fontSize: 20)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: AppCard(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Week Offs', style: AppTextStyles.caption),
                        const SizedBox(height: 4),
                        Text('$weekOffCount', style: AppTextStyles.kpiValue.copyWith(color: AppColors.info, fontSize: 20)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.lg),

            // Daily History List
            AppSectionHeader(
              title: 'Attendance Activity History',
              actionLabel: '+ Apply Leave',
              onAction: _showApplyLeaveModal,
            ),
            const SizedBox(height: AppDimensions.xs),

            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: attendanceLogs.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
              itemBuilder: (context, index) {
                final att = attendanceLogs[index];
                return AppCard(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.getStatusBgColor(att.status),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          att.status == 'Present'
                              ? Icons.check
                              : (att.status == 'Week Off' ? Icons.weekend : Icons.event_busy),
                          color: AppColors.getStatusColor(att.status),
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(DateFormatter.formatDate(att.date), style: AppTextStyles.h4),
                            if (att.checkIn != null)
                              Text(
                                'In: ${att.checkIn} • Out: ${att.checkOut ?? "In Progress"} (${att.workHours ?? "-"})',
                                style: AppTextStyles.bodySmall,
                              )
                            else if (att.notes != null)
                              Text(att.notes!, style: AppTextStyles.caption),
                          ],
                        ),
                      ),
                      StatusChip(status: att.status),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: AppDimensions.xl),
          ],
        ),
      ),
    );
  }
}
