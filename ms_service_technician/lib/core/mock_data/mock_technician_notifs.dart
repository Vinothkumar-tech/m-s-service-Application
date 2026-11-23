import '../../features/notifications/models/notification_model.dart';

class MockTechnicianNotifications {
  static final List<TechnicianNotificationModel> initialNotifications = [
    TechnicianNotificationModel(
      id: 'NOTIF-001',
      title: 'New Service Job Assigned',
      message: 'New front-load washing machine job allocated at Adyar (JOB-2003). Time: 04:30 PM.',
      category: 'Job',
      timestamp: DateTime.now().subtract(const Duration(hours: 1)),
      relatedJobId: 'JOB-2003',
    ),
    TechnicianNotificationModel(
      id: 'NOTIF-002',
      title: 'Customer Address Note Updated',
      message: 'Rajesh Sharma updated landmark: Near Anna Nagar Tower Park Gate 2.',
      category: 'Job',
      timestamp: DateTime.now().subtract(const Duration(hours: 2)),
      relatedJobId: 'JOB-2001',
    ),
    TechnicianNotificationModel(
      id: 'NOTIF-003',
      title: 'August 2026 Salary Disbursed',
      message: 'Net salary ₹27,450 successfully credited to your registered HDFC Bank account.',
      category: 'Salary',
      timestamp: DateTime.now().subtract(const Duration(days: 23)),
      isRead: true,
    ),
    TechnicianNotificationModel(
      id: 'NOTIF-004',
      title: 'Admin Tool Safety Bulletin',
      message: 'All field engineers must verify insulated screwdriver & refrigerant pressure gauge calibration this week.',
      category: 'Admin Announcement',
      timestamp: DateTime.now().subtract(const Duration(days: 3)),
      isRead: true,
    ),
  ];
}
