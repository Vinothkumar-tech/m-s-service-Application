import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_filter_button.dart';
import '../../services/controllers/service_controller.dart';
import '../../services/models/service_model.dart';
import '../controllers/notification_controller.dart';

import 'package:flutter/services.dart';
import '../../../core/services/push_notification_service.dart';

class NotificationScreen extends ConsumerStatefulWidget {
  const NotificationScreen({super.key});

  @override
  ConsumerState<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends ConsumerState<NotificationScreen> {
  String _selectedCategory = 'All';
  final List<String> _categories = ['All', 'Service', 'Booking', 'Payment', 'Complaint', 'General'];

  void _showFcmTokenDialog() {
    final token = PushNotificationService.fcmToken ?? 'FCM Token is initializing... Please retry in a few seconds.';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        ),
        title: const Row(
          children: [
            Icon(Icons.notifications_active, color: AppColors.primary),
            SizedBox(width: AppDimensions.sm),
            Text('FCM Push Notification', style: AppTextStyles.h4),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Use this device token in Firebase Console or Python backend to test push notifications:',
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
                          ? 'MySQL Database: ${PushNotificationService.dbStatusMessage ?? "Saved in FCM_DeviceToken table"}'
                          : 'Database Status: Tap "Sync to Database" below',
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
          OutlinedButton.icon(
            icon: const Icon(Icons.cloud_upload_outlined, size: 16),
            label: const Text('Sync to MySQL Database'),
            onPressed: () async {
              final ok = await PushNotificationService.syncTokenWithBackend(token);
              if (ctx.mounted) {
                Navigator.pop(ctx);
              }
              if (!mounted) return;
              if (ok) {
                SnackbarHelper.showSuccess(context, 'FCM Token saved to MySQL Database!');
              } else {
                SnackbarHelper.showError(context, 'Failed to save token. Check backend.');
              }
            },
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.send_outlined, size: 16),
            label: const Text('Test Notification Banner'),
            onPressed: () {
              PushNotificationService.showTestNotification(
                title: '🔔 MS Service Push Alert',
                body: 'Firebase Cloud Messaging channel is working properly!',
              );
              Navigator.pop(ctx);
              SnackbarHelper.showSuccess(context, 'Test notification displayed!');
            },
          ),
        ],
      ),
    );
  }

  void _showBroadcastDialog() {
    final titleController = TextEditingController();
    final messageController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        ),
        title: const Text('Send Broadcast Announcement', style: AppTextStyles.h3),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: 'Announcement Title *', hintText: 'e.g. Festival Holiday Schedule'),
            ),
            const SizedBox(height: AppDimensions.base),
            TextField(
              controller: messageController,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Message Body *', hintText: 'Enter announcement details for staff and customers...'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final title = titleController.text.trim();
              final msg = messageController.text.trim();
              if (title.isNotEmpty && msg.isNotEmpty) {
                ref.read(notificationControllerProvider.notifier).broadcastAnnouncement(title, msg);
                Navigator.pop(ctx);
                SnackbarHelper.showSuccess(context, 'Broadcast announcement published');
              }
            },
            child: const Text('Broadcast Now'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final notifications = ref.watch(notificationControllerProvider);

    final filtered = _selectedCategory == 'All'
        ? notifications
        : notifications.where((n) => n.category.toLowerCase() == _selectedCategory.toLowerCase()).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Admin Notification Centre'),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_active_outlined),
            tooltip: 'View FCM Token & Test Notification',
            onPressed: _showFcmTokenDialog,
          ),
          IconButton(
            icon: const Icon(Icons.done_all),
            tooltip: 'Mark All as Read',
            onPressed: () {
              ref.read(notificationControllerProvider.notifier).markAllAsRead();
              SnackbarHelper.showSuccess(context, 'All notifications marked as read');
            },
          ),
          IconButton(
            icon: const Icon(Icons.campaign_outlined),
            tooltip: 'Broadcast Announcement',
            onPressed: _showBroadcastDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter Chips
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: AppDimensions.base, vertical: AppDimensions.sm),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _categories.map((cat) {
                  return AppFilterButton(
                    label: cat,
                    isSelected: _selectedCategory == cat,
                    onTap: () {
                      setState(() => _selectedCategory = cat);
                    },
                  );
                }).toList(),
              ),
            ),
          ),
          const Divider(height: 1),

          // Notification List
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
                      final notif = filtered[index];
                      return AppCard(
                        onTap: () async {
                          if (!notif.isRead) {
                            ref.read(notificationControllerProvider.notifier).markAsRead(notif.id);
                          }
                          // Resolve complaint/service ID from notification and navigate to Assign or Detail!
                          final combined = '${notif.relatedEntityId ?? ''} ${notif.title} ${notif.message}';
                          final match = RegExp(r'(?:MS-|CMP-|#)(\d+)').firstMatch(combined);
                          if (match != null || notif.category.toLowerCase() == 'service' || notif.category.toLowerCase() == 'complaint') {
                            await ref.read(serviceControllerProvider.notifier).loadServices();
                            if (!context.mounted) return;
                            final services = ref.read(serviceControllerProvider);
                            ServiceModel? target;
                            if (match != null) {
                              final rawNum = int.tryParse(match.group(1) ?? '');
                              if (rawNum != null) {
                                final msId = rawNum >= 1000 ? 'MS-$rawNum' : 'MS-${1000 + rawNum}';
                                for (final s in services) {
                                  if (s.id == msId || s.id == 'MS-$rawNum' || s.id == '$rawNum') {
                                    target = s;
                                    break;
                                  }
                                }
                              }
                            }
                            if (target != null) {
                              // If no technician assigned yet, open Technician Allocation screen directly!
                              if (target.technicianId == null || target.technicianName == null) {
                                Navigator.pushNamed(context, RouteNames.technicianAssign, arguments: target);
                              } else {
                                Navigator.pushNamed(context, RouteNames.serviceDetail, arguments: target);
                              }
                            } else if (notif.category.toLowerCase() == 'payment' || notif.category.toLowerCase() == 'billing') {
                              Navigator.pushNamed(context, RouteNames.billingList);
                            } else if (services.isNotEmpty) {
                              Navigator.pushNamed(context, RouteNames.serviceList);
                            }
                          } else if (notif.category.toLowerCase() == 'payment' || notif.category.toLowerCase() == 'billing') {
                            Navigator.pushNamed(context, RouteNames.billingList);
                          }
                        },
                        color: notif.isRead ? Colors.white : AppColors.warningLight.withValues(alpha: 0.35),
                        border: Border.all(
                          color: notif.isRead ? AppColors.border : AppColors.warning.withValues(alpha: 0.4),
                          width: notif.isRead ? 1 : 1.5,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _getCategoryColor(notif.category).withValues(alpha: 0.15),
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
                                          style: AppTextStyles.h4.copyWith(
                                            fontWeight: notif.isRead ? FontWeight.w600 : FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        DateFormatter.timeAgo(notif.timestamp),
                                        style: AppTextStyles.caption,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    notif.message,
                                    style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                                  ),
                                  const SizedBox(height: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppColors.surfaceVariant,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      notif.category,
                                      style: TextStyle(
                                        color: _getCategoryColor(notif.category),
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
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
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab_broadcast_notif',
        onPressed: _showBroadcastDialog,
        icon: const Icon(Icons.campaign, color: Colors.white),
        label: const Text('Broadcast Announcement', style: TextStyle(color: Colors.white)),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'service':
        return AppColors.primary;
      case 'booking':
        return AppColors.accent;
      case 'payment':
        return AppColors.success;
      case 'complaint':
        return AppColors.error;
      default:
        return AppColors.secondary;
    }
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'service':
        return Icons.build_circle_outlined;
      case 'booking':
        return Icons.calendar_today_outlined;
      case 'payment':
        return Icons.account_balance_wallet_outlined;
      case 'complaint':
        return Icons.report_problem_outlined;
      default:
        return Icons.campaign_outlined;
    }
  }
}
