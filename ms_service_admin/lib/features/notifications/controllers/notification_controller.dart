import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/mock_data/mock_notifications.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/notification_model.dart';

class NotificationController extends StateNotifier<List<NotificationModel>> {
  NotificationController() : super(List.from(kMockNotifications)) {
    loadNotifications();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> loadNotifications() async {
    _isLoading = true;
    try {
      final data = await ApiClient.instance.get(ApiEndpoints.notifications);
      if (data is List && data.isNotEmpty) {
        final records = data.map((json) {
          return NotificationModel.fromJson(json as Map<String, dynamic>);
        }).toList();
        state = records;
        debugPrint('[NotificationController] Loaded ${records.length} notifications from MySQL');
      }
    } catch (e) {
      debugPrint('[NotificationController] loadNotifications error: $e');
    } finally {
      _isLoading = false;
    }
  }

  Future<bool> markAsRead(String id) async {
    state = state.map((n) {
      if (n.id == id) {
        return n.copyWith(isRead: true);
      }
      return n;
    }).toList();

    try {
      final res = await ApiClient.instance.patch('${ApiEndpoints.notifications}$id/read/', {});
      return res != null;
    } catch (e) {
      debugPrint('[NotificationController] markAsRead error: $e');
      return false;
    }
  }

  void markAllAsRead() {
    state = state.map((n) => n.copyWith(isRead: true)).toList();
    ApiClient.instance.post('${ApiEndpoints.notifications}mark-all-read/', {});
  }

  void addNotification({
    required String title,
    required String message,
    required String category,
    String? relatedEntityId,
    String? relatedEntityType,
  }) {
    final newNotif = NotificationModel(
      id: 'NOTIF-${DateTime.now().millisecondsSinceEpoch}',
      title: title,
      message: message,
      category: category,
      timestamp: DateTime.now(),
      isRead: false,
      relatedEntityId: relatedEntityId,
      relatedEntityType: relatedEntityType,
    );
    state = [newNotif, ...state];
  }

  void broadcastAnnouncement(String title, String message) {
    addNotification(
      title: 'Announcement: $title',
      message: message,
      category: 'General',
    );
  }
}

final notificationControllerProvider =
    StateNotifierProvider<NotificationController, List<NotificationModel>>((ref) {
  return NotificationController();
});

final unreadNotificationCountProvider = Provider<int>((ref) {
  final notifs = ref.watch(notificationControllerProvider);
  return notifs.where((n) => !n.isRead).length;
});
