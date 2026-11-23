import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/services/push_notification_service.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_filter_button.dart';
import '../../jobs/controllers/job_controller.dart';
import '../controllers/notification_controller.dart';

class TechnicianNotificationScreen extends ConsumerStatefulWidget {
  const TechnicianNotificationScreen({super.key});

  @override
  ConsumerState<TechnicianNotificationScreen> createState() => _TechnicianNotificationScreenState();
}

class _TechnicianNotificationScreenState extends ConsumerState<TechnicianNotificationScreen> {
  String _selectedCategory = 'All';
  final List<String> _categories = ['All', 'Job', 'Salary', 'Admin Announcement'];

  void _showFcmTokenDialog() {
    final token = PushNotificationService.fcmToken ?? 'Generating token...';
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppDimensions.radiusMd)),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.notifications_active, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: AppDimensions.sm),
              const Text('Technician FCM Push', style: AppTextStyles.h4),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Firebase Cloud Messaging device token for receiving real-time job & emergency alerts:',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: AppDimensions.base),
              Container(
                padding: const EdgeInsets.all(AppDimensions.sm),
                decoration: BoxDecoration(
                  color: AppColors.surfaceVariant,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                  border: Border.all(color: AppColors.border),
                ),
                child: SelectableText(
                  token,
                  style: const TextStyle(fontSize: 11, fontFamily: 'monospace'),
                ),
              ),
              const SizedBox(height: AppDimensions.sm),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: PushNotificationService.isTokenStoredInDb
                      ? AppColors.successLight
                      : Colors.amber.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                  border: Border.all(
                    color: PushNotificationService.isTokenStoredInDb ? AppColors.success : Colors.orange,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      PushNotificationService.isTokenStoredInDb ? Icons.check_circle : Icons.cloud_sync,
                      size: 16,
                      color: PushNotificationService.isTokenStoredInDb ? AppColors.success : Colors.orange,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        PushNotificationService.isTokenStoredInDb
                            ? 'MySQL Database: ${PushNotificationService.dbStatusMessage ?? "Registered in database"}'
                            : 'Database Status: Ready to sync',
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.bold,
                          color: PushNotificationService.isTokenStoredInDb ? AppColors.success : Colors.orange.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton.icon(
              icon: const Icon(Icons.copy, size: 16),
              label: const Text('Copy Token'),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: token));
                Navigator.pop(ctx);
                SnackbarHelper.showSuccess(context, 'FCM Token copied to clipboard!');
              },
            ),
            TextButton.icon(
              icon: const Icon(Icons.cloud_upload_outlined, size: 16),
              label: const Text('Sync to DB'),
              onPressed: () async {
                final success = await PushNotificationService.syncTokenWithBackend(token);
                if (!ctx.mounted) return;
                setDialogState(() {});
                if (mounted) setState(() {});
                if (success) {
                  SnackbarHelper.showSuccess(ctx, 'Token synced with backend MySQL database!');
                } else {
                  SnackbarHelper.showError(ctx, 'Could not sync token with server.');
                }
              },
            ),
            ElevatedButton.icon(
              icon: const Icon(Icons.send_rounded, size: 16),
              label: const Text('Test Alert'),
              onPressed: () async {
                await PushNotificationService.showTestNotification(
                  title: '⚡ M.S. Technician Urgent Alert',
                  body: 'New emergency repair allocated: Daikin Inverter AC - T. Nagar',
                );
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                if (mounted) {
                  SnackbarHelper.showSuccess(context, '🔔 Heads-up test push notification dispatched!');
                }
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifs = ref.watch(notificationControllerProvider);
    final allJobs = ref.watch(jobControllerProvider);

    final filtered = notifs.where((n) {
      if (_selectedCategory == 'All') return true;
      return n.category.toLowerCase() == _selectedCategory.toLowerCase();
    }).toList();

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          IconButton(
            icon: const Icon(Icons.phonelink_ring_outlined),
            tooltip: 'FCM Device Token & Test Push',
            onPressed: _showFcmTokenDialog,
          ),
          TextButton(
            onPressed: () {
              ref.read(notificationControllerProvider.notifier).markAllAsRead();
              SnackbarHelper.showSuccess(context, 'All notifications marked as read');
            },
            child: const Text('Mark all read'),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.base,
              vertical: AppDimensions.sm,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _categories.map((c) {
                  return Padding(
                    padding: const EdgeInsets.only(right: AppDimensions.sm),
                    child: AppFilterButton(
                      label: c,
                      isSelected: _selectedCategory == c,
                      onTap: () => setState(() => _selectedCategory = c),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: filtered.isEmpty
                ? const AppEmptyState(
                    title: 'No Notifications',
                    description: 'You are all caught up!',
                    icon: Icons.notifications_none,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppDimensions.base),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return AppCard(
                        color: item.isRead ? Colors.white : theme.colorScheme.primaryContainer.withValues(alpha: 0.2),
                        onTap: () async {
                          ref.read(notificationControllerProvider.notifier).markAsRead(item.id);
                          await ref.read(jobControllerProvider.notifier).loadJobs();
                          if (!context.mounted) return;
                          final freshJobs = ref.read(jobControllerProvider);
                          final combined = '${item.relatedJobId ?? ''} ${item.title} ${item.message}';
                          final match = RegExp(r'(?:JOB-|MS-|CMP-|#)(\d+)').firstMatch(combined);
                          dynamic matchedJob;
                          if (item.relatedJobId != null) {
                            for (final j in freshJobs) {
                              if (j.id == item.relatedJobId) {
                                matchedJob = j;
                                break;
                              }
                            }
                          }
                          if (matchedJob == null && match != null) {
                            final rawNum = int.tryParse(match.group(1) ?? '');
                            if (rawNum != null) {
                              final jobIdStr = rawNum >= 2000 ? 'JOB-$rawNum' : 'JOB-${2000 + rawNum}';
                              for (final j in freshJobs) {
                                if (j.id == jobIdStr || j.id == 'JOB-$rawNum' || j.id == '$rawNum') {
                                  matchedJob = j;
                                  break;
                                }
                              }
                            }
                          }
                          if (matchedJob != null) {
                            Navigator.pushNamed(context, RouteNames.jobDetail, arguments: matchedJob);
                          } else if (freshJobs.isNotEmpty && item.category.toLowerCase() == 'job') {
                            Navigator.pushNamed(context, RouteNames.jobDetail, arguments: freshJobs.first);
                          }
                        },
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _getCategoryColor(item.category).withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                _getCategoryIcon(item.category),
                                color: _getCategoryColor(item.category),
                                size: 20,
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
                                          item.title,
                                          style: AppTextStyles.h4.copyWith(
                                            fontWeight: item.isRead ? FontWeight.w500 : FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      if (!item.isRead)
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: theme.colorScheme.primary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(item.message, style: AppTextStyles.bodySmall),
                                  const SizedBox(height: 6),
                                  Text(
                                    DateFormatter.formatDateTime(item.timestamp),
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'job':
        return AppColors.info;
      case 'salary':
        return AppColors.success;
      case 'admin announcement':
        return AppColors.warning;
      default:
        return AppColors.primary;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'job':
        return Icons.handyman_outlined;
      case 'salary':
        return Icons.payments_outlined;
      case 'admin announcement':
        return Icons.campaign_outlined;
      default:
        return Icons.notifications_none;
    }
  }
}
