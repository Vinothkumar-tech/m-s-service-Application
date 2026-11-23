import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/notification_model.dart';
import '../../../core/mock_data/mock_customer_notifs.dart';

final notificationControllerProvider =
    StateNotifierProvider<NotificationController, List<NotificationModel>>((ref) {
  return NotificationController();
});

final unreadCustomerNotificationCountProvider = Provider<int>((ref) {
  final notifs = ref.watch(notificationControllerProvider);
  return notifs.where((n) => !n.isRead).length;
});

class NotificationController extends StateNotifier<List<NotificationModel>> {
  NotificationController() : super(kMockCustomerNotifications);

  void markAsRead(String id) {
    state = state.map((n) {
      if (n.id == id) {
        return n.copyWith(isRead: true);
      }
      return n;
    }).toList();
  }

  void markAllAsRead() {
    state = state.map((n) => n.copyWith(isRead: true)).toList();
  }

  void addNotification(NotificationModel notification) {
    state = [notification, ...state];
  }

  void clearAll() {
    state = [];
  }
}
