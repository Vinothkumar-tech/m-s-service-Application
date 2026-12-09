import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../technicians/controllers/technician_controller.dart';
import '../controllers/attendance_controller.dart';
import '../models/attendance_model.dart';

class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key});

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  String _selectedMonth = 'September 2026';

  final List<String> _months = ['September 2026', 'August 2026', 'July 2026'];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _showMarkAttendanceDialog() {
    final technicians = ref.read(technicianControllerProvider);
    if (technicians.isEmpty) {
      SnackbarHelper.showError(context, 'No technicians available.');
      return;
    }

    String selectedTechId = technicians.first.id;
    String selectedTechName = technicians.first.name;
    DateTime selectedDate = DateTime.now();
    String selectedStatus = 'Present';
    final checkInController = TextEditingController(text: '09:00 AM');
    final checkOutController = TextEditingController(text: '06:00 PM');
    final notesController = TextEditingController();

    final statusOptions = ['Present', 'Leave', 'Week Off', 'Half Day', 'Late', 'Outside Work'];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: AppDimensions.base,
                right: AppDimensions.base,
                top: AppDimensions.base,
                bottom: MediaQuery.of(context).viewInsets.bottom + AppDimensions.base,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Record / Mark Attendance', style: AppTextStyles.h3),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const Divider(),
                    const SizedBox(height: AppDimensions.sm),

                    // Technician Dropdown
                    Text('Technician', style: AppTextStyles.subtitle2),
                    const SizedBox(height: 4),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedTechId,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      items: technicians.map((t) {
                        return DropdownMenuItem(
                          value: t.id,
                          child: Text('${t.name} (${t.id})', overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setModalState(() {
                            selectedTechId = val;
                            selectedTechName = technicians.firstWhere((t) => t.id == val).name;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: AppDimensions.md),

                    // Date Picker
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Date', style: AppTextStyles.subtitle2),
                              const SizedBox(height: 4),
                              OutlinedButton.icon(
                                icon: const Icon(Icons.calendar_today, size: 16),
                                label: Text(DateFormatter.formatDate(selectedDate)),
                                onPressed: () async {
                                  final picked = await showDatePicker(
                                    context: context,
                                    initialDate: selectedDate,
                                    firstDate: DateTime(2025),
                                    lastDate: DateTime(2030),
                                  );
                                  if (picked != null) {
                                    setModalState(() => selectedDate = picked);
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppDimensions.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Status', style: AppTextStyles.subtitle2),
                              const SizedBox(height: 4),
                              DropdownButtonFormField<String>(
                                isExpanded: true,
                                initialValue: selectedStatus,
                                decoration: const InputDecoration(
                                  border: OutlineInputBorder(),
                                  contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                                ),
                                items: statusOptions.map((s) => DropdownMenuItem(value: s, child: Text(s, overflow: TextOverflow.ellipsis))).toList(),
                                onChanged: (val) {
                                  if (val != null) setModalState(() => selectedStatus = val);
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.md),

                    // Check-in and Check-out
                    Row(
                       children: [
                        Expanded(
                          child: AppTextField(
                            label: 'Check In Time',
                            controller: checkInController,
                            hint: '09:00 AM',
                          ),
                        ),
                        const SizedBox(width: AppDimensions.md),
                        Expanded(
                          child: AppTextField(
                            label: 'Check Out Time',
                            controller: checkOutController,
                            hint: '06:00 PM',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimensions.md),

                    // Notes
                    AppTextField(
                      label: 'Notes / Remarks',
                      controller: notesController,
                      hint: 'e.g. Regular shift / On duty',
                    ),
                    const SizedBox(height: AppDimensions.lg),

                    // Save Button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: const Icon(Icons.cloud_upload_outlined),
                        label: const Text('Save to Database', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        onPressed: () async {
                          final newRecord = AttendanceModel(
                            id: 'temp_${DateTime.now().millisecondsSinceEpoch}',
                            technicianId: selectedTechId,
                            technicianName: selectedTechName,
                            date: selectedDate,
                            status: selectedStatus,
                            checkIn: checkInController.text.trim().isNotEmpty ? checkInController.text.trim() : null,
                            checkOut: checkOutController.text.trim().isNotEmpty ? checkOutController.text.trim() : null,
                            notes: notesController.text.trim(),
                          );

                          Navigator.pop(context);
                          final scaffoldMessenger = ScaffoldMessenger.of(context);
                          final success = await ref.read(attendanceControllerProvider.notifier).addRecord(newRecord);
                          if (!mounted) return;
                          if (success) {
                            scaffoldMessenger.showSnackBar(
                              const SnackBar(
                                content: Text('Attendance saved to MySQL database successfully!'),
                                backgroundColor: AppColors.success,
                              ),
                            );
                          } else {
                            scaffoldMessenger.showSnackBar(
                              const SnackBar(
                                content: Text('Attendance updated in local cache.'),
                                backgroundColor: AppColors.warning,
                              ),
                            );
                          }
                        },
                      ),
                    ),
                    const SizedBox(height: AppDimensions.sm),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showChangeStatusDialog(AttendanceModel att) {
    final statusOptions = ['Present', 'Leave', 'Week Off', 'Half Day', 'Late', 'Outside Work'];

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: Text('Update Status: ${att.technicianName}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: statusOptions.map((status) {
              return ListTile(
                title: Text(status),
                trailing: att.status == status ? const Icon(Icons.check, color: AppColors.primary) : null,
                onTap: () {
                  Navigator.pop(ctx);
                  ref.read(attendanceControllerProvider.notifier).updateStatus(att.id, status);
                  SnackbarHelper.showSuccess(context, 'Status updated in MySQL database to $status');
                },
              );
            }).toList(),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final dailyAttendance = ref.watch(attendanceControllerProvider);
    final summary = ref.watch(monthlyAttendanceSummaryProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Attendance Management'),
        actions: [
          IconButton(
            tooltip: 'Reload from Database',
            icon: const Icon(Icons.refresh),
            onPressed: () async {
              await ref.read(attendanceControllerProvider.notifier).loadAttendance();
              await ref.read(monthlyAttendanceSummaryProvider.notifier).loadSummary();
              if (context.mounted) {
                SnackbarHelper.showSuccess(context, 'Attendance refreshed from MySQL database');
              }
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: theme.colorScheme.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: theme.colorScheme.primary,
          tabs: const [
            Tab(text: 'Daily Log'),
            Tab(text: 'Monthly Summary (15 Metrics)'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. Daily Attendance Tab
          RefreshIndicator(
            onRefresh: () async {
              await ref.read(attendanceControllerProvider.notifier).loadAttendance();
              await ref.read(monthlyAttendanceSummaryProvider.notifier).loadSummary();
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(AppDimensions.base),
              itemCount: dailyAttendance.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
              itemBuilder: (context, index) {
                final att = dailyAttendance[index];
                return AppCard(
                  onTap: () => _showChangeStatusDialog(att),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Text(
                          att.technicianName.isNotEmpty ? att.technicianName.substring(0, 1) : 'T',
                          style: AppTextStyles.h4.copyWith(color: theme.colorScheme.primary),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(att.technicianName, style: AppTextStyles.h4),
                            Text(DateFormatter.formatDate(att.date), style: AppTextStyles.caption),
                            if (att.checkIn != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                'In: ${att.checkIn} • Out: ${att.checkOut ?? "Active"}',
                                style: AppTextStyles.bodySmall,
                              ),
                            ],
                            if (att.notes.isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text('Note: ${att.notes}', style: AppTextStyles.caption),
                            ],
                          ],
                        ),
                      ),
                      Tooltip(
                        message: 'Tap to change status in database',
                        child: StatusChip(status: att.status),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // 2. Monthly Summary (All 15 Fields)
          RefreshIndicator(
            onRefresh: () async {
              await ref.read(monthlyAttendanceSummaryProvider.notifier).loadSummary();
            },
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppDimensions.base),
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Month selector
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Select Reconciliation Month:', style: AppTextStyles.subtitle2),
                      DropdownButton<String>(
                        value: _selectedMonth,
                        items: _months.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                        onChanged: (val) {
                          if (val != null) setState(() => _selectedMonth = val);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.base),

                  // 15 Metric Grid Cards
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: AppDimensions.sm,
                    mainAxisSpacing: AppDimensions.sm,
                    childAspectRatio: 2.1,
                    children: [
                      _buildMetricCard('Total Working Days', '${summary.totalDays}', Icons.calendar_month, AppColors.primary),
                      _buildMetricCard('Present Days', '${summary.present}', Icons.how_to_reg, AppColors.success),
                      _buildMetricCard('Week Off Days', '${summary.weekOff}', Icons.weekend, AppColors.secondary),
                      _buildMetricCard('Leave Days', '${summary.leave}', Icons.event_busy, AppColors.error),
                      _buildMetricCard('Half Days', '${summary.halfDay}', Icons.hourglass_bottom, AppColors.warning),
                      _buildMetricCard('Late Arrivals', '${summary.late}', Icons.alarm, AppColors.warning),
                      _buildMetricCard('Permission Hours', '${summary.permission}', Icons.timer_outlined, AppColors.accent),
                      _buildMetricCard('Outside Work Days', '${summary.outsideWork}', Icons.business_outlined, AppColors.purple),
                      _buildMetricCard('Pending Complaints', '${summary.pendingComplaints}', Icons.pending_actions, AppColors.warning),
                      _buildMetricCard('Repeat Complaints', '${summary.repeatComplaints}', Icons.replay, AppColors.error),
                      _buildMetricCard('Bill Pending', '${summary.billPending}', Icons.receipt_long, AppColors.warning),
                      _buildMetricCard('Total Complaints', '${summary.totalComplaints}', Icons.assignment, AppColors.primary),
                      _buildMetricCard('Completed Complaints', '${summary.completedComplaints}', Icons.done_all, AppColors.success),
                      _buildMetricCard('Spare Parts Required', '${summary.sparePartsRequired}', Icons.hardware_outlined, AppColors.secondary),
                      _buildMetricCard('Work Done Orders', '${summary.workDone}', Icons.task_alt, AppColors.success),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.xl),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_mark_attendance',
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('Record Attendance', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: theme.colorScheme.primary,
        onPressed: _showMarkAttendanceDialog,
      ),
    );
  }

  Widget _buildMetricCard(String label, String value, IconData icon, Color color) {
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: AppDimensions.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: AppTextStyles.h4.copyWith(color: color, fontWeight: FontWeight.bold),
                ),
                Text(
                  label,
                  style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
