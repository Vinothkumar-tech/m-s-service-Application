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
import '../controllers/notification_controller.dart';
import '../../orders/controllers/order_controller.dart';

class NotificationScreen extends ConsumerStatefulWidget {
  const NotificationScreen({super.key});

  @override
  ConsumerState<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends ConsumerState<NotificationScreen> {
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
              const Text('Customer FCM Push', style: AppTextStyles.h4),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Firebase Cloud Messaging token for receiving real-time booking, technician arrival & invoice updates:',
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
                            ? 'Database: ${PushNotificationService.dbStatusMessage ?? "Registered in database"}'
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
                  SnackbarHelper.showSuccess(ctx, 'Token synced with backend database!');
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
                  title: '⚡ M.S. Service Status Update',
                  body: 'Technician Kumar is arriving at your doorstep in 10 minutes!',
                );
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                if (mounted) {
                  SnackbarHelper.showSuccess(context, '🔔 Live heads-up push alert dispatched!');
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
    final notifications = ref.watch(notificationControllerProvider);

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
          if (notifications.isNotEmpty)
            TextButton(
              onPressed: () =>
                  ref.read(notificationControllerProvider.notifier).markAllAsRead(),
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: notifications.isEmpty
          ? const AppEmptyState(
              icon: Icons.notifications_none,
              title: 'No Notifications',
              message: 'You\'re completely caught up! Service updates will appear here.',
            )
          : ListView.separated(
              padding: const EdgeInsets.all(AppDimensions.base),
              itemCount: notifications.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
              itemBuilder: (context, index) {
                final notif = notifications[index];
                return AppCard(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  color: notif.isRead ? Colors.white : AppColors.primaryContainer.withValues(alpha: 0.35),
                  onTap: () {
                    ref.read(notificationControllerProvider.notifier).markAsRead(notif.id);
                    if (notif.relatedOrderId != null) {
                      final order = ref
                          .read(orderControllerProvider.notifier)
                          .getOrderById(notif.relatedOrderId!);
                      if (order != null) {
                        Navigator.pushNamed(context, RouteNames.orderTracking, arguments: order);
                      }
                    }
                  },
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _getCategoryColor(notif.category).withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          _getCategoryIcon(notif.category),
                          color: _getCategoryColor(notif.category),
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
                                    notif.title,
                                    style: AppTextStyles.label.copyWith(
                                      fontWeight: notif.isRead ? FontWeight.w600 : FontWeight.bold,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                if (!notif.isRead)
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primary,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              notif.message,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              DateFormatter.formatRelative(notif.timestamp),
                              style: AppTextStyles.caption.copyWith(fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'service':
        return Icons.build_circle_outlined;
      case 'technician':
        return Icons.engineering_outlined;
      case 'billing':
        return Icons.receipt_long_outlined;
      case 'booking':
        return Icons.calendar_today_outlined;
      default:
        return Icons.info_outline;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'service':
        return AppColors.primary;
      case 'technician':
        return AppColors.secondary;
      case 'billing':
        return AppColors.success;
      case 'booking':
        return const Color(0xFF8B5CF6);
      default:
        return AppColors.info;
    }
  }
}
