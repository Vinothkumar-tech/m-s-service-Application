import '../../features/notifications/models/notification_model.dart';

final List<NotificationModel> kMockCustomerNotifications = [
  NotificationModel(
    id: 'NOTIF-301',
    title: 'Service In Progress',
    message: 'Technician Suresh Kumar has commenced AC Deep Foam Wash at your premises.',
    category: 'Service',
    timestamp: DateTime.now().subtract(const Duration(minutes: 45)),
    isRead: false,
    relatedOrderId: 'MS-1021',
  ),
  NotificationModel(
    id: 'NOTIF-302',
    title: 'Technician Reached Location',
    message: 'Suresh Kumar has arrived for your AC Service & Repair appointment.',
    category: 'Technician',
    timestamp: DateTime.now().subtract(const Duration(hours: 1, minutes: 15)),
    isRead: false,
    relatedOrderId: 'MS-1021',
  ),
  NotificationModel(
    id: 'NOTIF-303',
    title: 'Technician Assigned',
    message: 'Technician Suresh Kumar (4.8 ★) has been assigned to your order MS-1021.',
    category: 'Booking',
    timestamp: DateTime.now().subtract(const Duration(hours: 2, minutes: 30)),
    isRead: true,
    relatedOrderId: 'MS-1021',
  ),
  NotificationModel(
    id: 'NOTIF-304',
    title: 'Payment Received',
    message: 'Payment of ₹2,357 for RO Water Purifier (INV-882) was received successfully via UPI.',
    category: 'Billing',
    timestamp: DateTime.now().subtract(const Duration(days: 5)),
    isRead: true,
    relatedOrderId: 'MS-1018',
  ),
  NotificationModel(
    id: 'NOTIF-305',
    title: 'Seasonal AC Maintenance Tip',
    message: 'Summer heat is rising! Ensure outdoor condenser is shaded for 20% higher power efficiency.',
    category: 'Tips',
    timestamp: DateTime.now().subtract(const Duration(days: 8)),
    isRead: true,
  ),
];
