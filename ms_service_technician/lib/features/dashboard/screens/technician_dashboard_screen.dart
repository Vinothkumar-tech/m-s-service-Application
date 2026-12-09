import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/constants/app_enums.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../../../shared/widgets/duty_status_badge.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../attendance/controllers/attendance_controller.dart';
import '../../authentication/controllers/auth_controller.dart';
import '../../earnings/controllers/salary_controller.dart';
import '../../jobs/controllers/job_controller.dart';
import '../../jobs/models/job_model.dart';
import '../../notifications/controllers/notification_controller.dart';

class TechnicianDashboardScreen extends ConsumerWidget {
  const TechnicianDashboardScreen({super.key});

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning,';
    if (hour < 17) return 'Good Afternoon,';
    return 'Good Evening,';
  }

  void _showDutyStatusModal(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusLg)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Change Duty Status', style: AppTextStyles.h4),
            const SizedBox(height: AppDimensions.base),
            ListTile(
              leading: const Icon(Icons.radio_button_checked, color: AppColors.success),
              title: const Text('On Duty (Available for jobs)'),
              onTap: () {
                ref.read(authControllerProvider.notifier).updateDutyStatus(DutyStatus.onDuty);
                Navigator.pop(ctx);
                SnackbarHelper.showSuccess(context, 'Status set to On Duty');
              },
            ),
            ListTile(
              leading: const Icon(Icons.pause_circle_outline, color: AppColors.warning),
              title: const Text('On Break (Lunch / Travel)'),
              onTap: () {
                ref.read(authControllerProvider.notifier).updateDutyStatus(DutyStatus.onBreak);
                Navigator.pop(ctx);
                SnackbarHelper.showInfo(context, 'Status set to On Break');
              },
            ),
            ListTile(
              leading: const Icon(Icons.radio_button_off, color: AppColors.textMuted),
              title: const Text('Off Duty (Shift ended)'),
              onTap: () {
                ref.read(authControllerProvider.notifier).updateDutyStatus(DutyStatus.offDuty);
                Navigator.pop(ctx);
                SnackbarHelper.showInfo(context, 'Status set to Off Duty');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final tech = auth.technician;
    final allJobs = ref.watch(jobControllerProvider);
    final unreadNotifs = ref.watch(unreadNotificationCountProvider);
    final salary = ref.watch(salaryControllerProvider).first;
    final attendanceNotifier = ref.read(attendanceControllerProvider.notifier);
    final todayAtt = ref.watch(attendanceControllerProvider).firstWhere(
          (a) => a.date.day == DateTime.now().day && a.date.month == DateTime.now().month,
          orElse: () => ref.watch(attendanceControllerProvider).first,
        );
    final isPunchedIn = attendanceNotifier.isPunchedIn;

    final assignedCount = allJobs.where((j) => j.status == 'Assigned' || j.status == 'On The Way').length;
    final inProgressCount = allJobs.where((j) => j.status == 'In Progress' || j.status == 'Spare Required').length;
    final completedCount = allJobs.where((j) => j.status == 'Completed').length;

    // Active or Next Priority Job
    JobModel? activeJob;
    try {
      activeJob = allJobs.firstWhere(
        (j) => j.status == 'In Progress' || j.status == 'On The Way',
      );
    } catch (_) {
      try {
        activeJob = allJobs.firstWhere((j) => j.status == 'Assigned');
      } catch (_) {
        activeJob = null;
      }
    }

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => await Future.delayed(const Duration(milliseconds: 300)),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.base,
              vertical: AppDimensions.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Header Row with Technician Profile & Duty Badge
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: Text(
                              tech?.name.substring(0, 1).toUpperCase() ?? 'S',
                              style: AppTextStyles.h3.copyWith(color: theme.colorScheme.primary),
                            ),
                          ),
                          const SizedBox(width: AppDimensions.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(_getGreeting(), style: AppTextStyles.bodySmall),
                                Text(
                                  tech?.name ?? 'Suresh Kumar',
                                  style: AppTextStyles.h3,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DutyStatusBadge(
                          status: tech?.dutyStatus ?? DutyStatus.onDuty,
                          onTap: () => _showDutyStatusModal(context, ref),
                        ),
                        const SizedBox(width: AppDimensions.xs),
                        Stack(
                          children: [
                            IconButton(
                              icon: const Icon(Icons.notifications_none_outlined),
                              onPressed: () => Navigator.pushNamed(context, RouteNames.notifications),
                            ),
                            if (unreadNotifs > 0)
                              Positioned(
                                right: 8,
                                top: 8,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: const BoxDecoration(
                                    color: AppColors.error,
                                    shape: BoxShape.circle,
                                  ),
                                  constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                                  child: Text(
                                    '$unreadNotifs',
                                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.base),

                // Shift Attendance Quick Punch Card
                AppCard(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  color: isPunchedIn ? AppColors.surface : theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
                  hasShadow: true,
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isPunchedIn ? AppColors.successLight : AppColors.warningLight,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isPunchedIn ? Icons.check_circle_outline : Icons.schedule,
                          color: isPunchedIn ? AppColors.success : AppColors.warning,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isPunchedIn ? 'On Shift (Active Punch)' : 'Not Punched In Yet',
                              style: AppTextStyles.h4,
                            ),
                            Text(
                              isPunchedIn
                                  ? 'Check-In: ${todayAtt.checkIn ?? "08:50 AM"}'
                                  : 'Punch in to start receiving dispatch calls',
                              style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isPunchedIn ? AppColors.error : theme.colorScheme.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          minimumSize: const Size(80, 36),
                        ),
                        onPressed: () {
                          if (isPunchedIn) {
                            attendanceNotifier.punchOut();
                            SnackbarHelper.showSuccess(context, 'Shift check-out recorded');
                          } else {
                            attendanceNotifier.punchIn('Field Mobile GPS, Chennai');
                            SnackbarHelper.showSuccess(context, 'Shift check-in recorded');
                          }
                        },
                        child: Text(isPunchedIn ? 'Punch Out' : 'Punch In'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),

                // KPI Stats Grid (4 cards)
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: AppDimensions.sm,
                  mainAxisSpacing: AppDimensions.sm,
                  childAspectRatio: MediaQuery.sizeOf(context).width < 360
                      ? 1.15
                      : (MediaQuery.sizeOf(context).width < 400 ? 1.18 : 1.25),
                  children: [
                    _buildKpiCard(
                      title: 'Assigned Jobs',
                      value: '$assignedCount',
                      subtitle: 'Pending visit',
                      icon: Icons.assignment_outlined,
                      color: AppColors.info,
                      onTap: () => Navigator.pushNamed(context, RouteNames.jobList),
                    ),
                    _buildKpiCard(
                      title: 'In Progress',
                      value: '$inProgressCount',
                      subtitle: 'On-site active',
                      icon: Icons.pending_actions_outlined,
                      color: AppColors.warning,
                      onTap: () => Navigator.pushNamed(context, RouteNames.jobList),
                    ),
                    _buildKpiCard(
                      title: 'Completed',
                      value: '$completedCount',
                      subtitle: 'Resolved jobs',
                      icon: Icons.task_alt,
                      color: AppColors.success,
                      onTap: () => Navigator.pushNamed(context, RouteNames.jobList),
                    ),
                    _buildKpiCard(
                      title: 'Est. Earnings',
                      value: CurrencyFormatter.format(salary.netSalary),
                      subtitle: 'Sep 2026',
                      icon: Icons.payments_outlined,
                      color: theme.colorScheme.primary,
                      onTap: () => Navigator.pushNamed(context, RouteNames.earnings),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.xl),

                // High-Priority Active / Upcoming Job Card
                if (activeJob != null) ...[
                  AppSectionHeader(
                    title: 'Current Active Service Call',
                    actionLabel: 'View All',
                    onAction: () => Navigator.pushNamed(context, RouteNames.jobList),
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  AppCard(
                    padding: const EdgeInsets.all(AppDimensions.base),
                    hasShadow: true,
                    border: Border.all(color: theme.colorScheme.primary, width: 1.5),
                    onTap: () => Navigator.pushNamed(
                      context,
                      RouteNames.jobDetail,
                      arguments: activeJob,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(activeJob.id, style: AppTextStyles.h4.copyWith(color: theme.colorScheme.primary)),
                            StatusChip(status: activeJob.status),
                          ],
                        ),
                        const SizedBox(height: AppDimensions.xs),
                        Text(activeJob.serviceType, style: AppTextStyles.h4),
                        const SizedBox(height: AppDimensions.xs),
                        Row(
                          children: [
                            const Icon(Icons.person_outline, size: 16, color: AppColors.textSecondary),
                            const SizedBox(width: AppDimensions.xs),
                            Expanded(
                              child: Text(
                                activeJob.customerName,
                                style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: AppDimensions.sm),
                            const Icon(Icons.schedule, size: 16, color: AppColors.textMuted),
                            const SizedBox(width: AppDimensions.xs),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                activeJob.scheduledTime,
                                style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.location_on_outlined, size: 16, color: AppColors.error),
                            const SizedBox(width: AppDimensions.xs),
                            Expanded(
                              child: Text(
                                activeJob.customerAddress,
                                style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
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
                              child: OutlinedButton.icon(
                                icon: const Icon(Icons.call, size: 18, color: AppColors.success),
                                label: const Text('Call Customer'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.success,
                                  side: const BorderSide(color: AppColors.success),
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                ),
                                onPressed: () {
                                  SnackbarHelper.showInfo(context, 'Dialing customer: ${activeJob?.customerPhone}');
                                },
                              ),
                            ),
                            const SizedBox(width: AppDimensions.sm),
                            Expanded(
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.play_arrow_rounded, size: 18),
                                label: const Text('Open Job'),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                ),
                                onPressed: () => Navigator.pushNamed(
                                  context,
                                  RouteNames.jobDetail,
                                  arguments: activeJob,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimensions.xl),
                ],

                // Today's Scheduled Queue
                AppSectionHeader(
                  title: "Today's Assigned Queue",
                  actionLabel: 'Manage All',
                  onAction: () => Navigator.pushNamed(context, RouteNames.jobList),
                ),
                const SizedBox(height: AppDimensions.xs),

                ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: allJobs.take(3).length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                  itemBuilder: (context, index) {
                    final job = allJobs[index];
                    return AppCard(
                      onTap: () => Navigator.pushNamed(
                        context,
                        RouteNames.jobDetail,
                        arguments: job,
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: AppColors.getStatusBgColor(job.status),
                              borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                            ),
                            child: Icon(
                              Icons.home_repair_service_outlined,
                              color: AppColors.getStatusColor(job.status),
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: AppDimensions.md),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        job.customerName,
                                        style: AppTextStyles.h4,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    StatusChip(status: job.status),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  job.serviceType,
                                  style: AppTextStyles.bodySmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.access_time, size: 14, color: AppColors.textMuted),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        job.scheduledTime,
                                        style: AppTextStyles.caption,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: AppDimensions.sm),
                                    const Icon(Icons.currency_rupee, size: 14, color: AppColors.textMuted),
                                    Flexible(
                                      child: Text(
                                        CurrencyFormatter.format(job.totalAmount),
                                        style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppDimensions.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 15, color: color),
              ),
            ],
          ),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: AppTextStyles.kpiValue.copyWith(fontSize: 19),
              ),
            ),
          ),
          Text(
            subtitle,
            style: AppTextStyles.caption.copyWith(fontSize: 11),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
