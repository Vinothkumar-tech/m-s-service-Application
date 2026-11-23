import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/mock_data/mock_technician_notifs.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/notification_model.dart';

final unreadNotificationCountProvider = Provider<int>((ref) {
  final notifs = ref.watch(notificationControllerProvider);
  return notifs.where((n) => !n.isRead).length;
});

final notificationControllerProvider =
    StateNotifierProvider<NotificationController, List<TechnicianNotificationModel>>((ref) {
  return NotificationController();
});

class NotificationController extends StateNotifier<List<TechnicianNotificationModel>> {
  NotificationController() : super(MockTechnicianNotifications.initialNotifications) {
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    try {
      final res = await ApiClient.instance.get(ApiEndpoints.notifications);
      if (res != null && res is List && res.isNotEmpty) {
        final parsed = res
            .map((item) => TechnicianNotificationModel.fromJson(item as Map<String, dynamic>))
            .toList();
        state = parsed;
        debugPrint('[NotificationController] Loaded ${parsed.length} notifications from backend.');
      }
    } catch (e) {
      debugPrint('[NotificationController] loadNotifications error: $e');
    }
  }

  Future<void> markAsRead(String notifId) async {
    state = [
      for (final n in state)
        if (n.id == notifId) n.copyWith(isRead: true) else n,
    ];

    try {
      await ApiClient.instance.post('${ApiEndpoints.notifications}$notifId/mark-read/', {});
    } catch (e) {
      debugPrint('[NotificationController] markAsRead error: $e');
    }
  }

  Future<void> markAllAsRead() async {
    state = [
      for (final n in state) n.copyWith(isRead: true),
    ];

    try {
      await ApiClient.instance.post('${ApiEndpoints.notifications}mark-all-read/', {});
    } catch (e) {
      debugPrint('[NotificationController] markAllAsRead error: $e');
    }
  }

  void addNotification({
    required String title,
    required String message,
    required String category,
    String? relatedJobId,
  }) {
    final newNotif = TechnicianNotificationModel(
      id: 'NOTIF-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      message: message,
      category: category,
      timestamp: DateTime.now(),
      isRead: false,
      relatedJobId: relatedJobId,
    );
    state = [newNotif, ...state];
  }
}
