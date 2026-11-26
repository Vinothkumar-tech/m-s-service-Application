class NotificationModel {
  final String id;
  final String title;
  final String message;
  final String category;
  final DateTime timestamp;
  final bool isRead;
  final String? relatedOrderId;

  const NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.timestamp,
    this.isRead = false,
    this.relatedOrderId,
  });

  NotificationModel copyWith({
    String? id,
    String? title,
    String? message,
    String? category,
    DateTime? timestamp,
    bool? isRead,
    String? relatedOrderId,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      category: category ?? this.category,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      relatedOrderId: relatedOrderId ?? this.relatedOrderId,
    );
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id']?.toString() ?? json['notification_id']?.toString() ?? 'NOTIF-${DateTime.now().millisecondsSinceEpoch}',
      title: json['title']?.toString() ?? 'Notification',
      message: json['message']?.toString() ?? '',
      category: json['notification_type']?.toString() ?? json['category']?.toString() ?? 'Service',
      timestamp: json['created_at'] != null ? (DateTime.tryParse(json['created_at'].toString())?.toLocal() ?? DateTime.now()) : DateTime.now(),
      isRead: json['is_read'] == true,
      relatedOrderId: json['complaint_id']?.toString(),
    );
  }
}
