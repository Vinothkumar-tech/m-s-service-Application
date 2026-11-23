class NotificationModel {
  final String id;
  final String title;
  final String message;
  final String category; // 'Service', 'Booking', 'Payment', 'Complaint', 'General'
  final DateTime timestamp;
  final bool isRead;
  final String? relatedEntityId;
  final String? relatedEntityType;

  const NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.timestamp,
    this.isRead = false,
    this.relatedEntityId,
    this.relatedEntityType,
  });

  NotificationModel copyWith({
    String? id,
    String? title,
    String? message,
    String? category,
    DateTime? timestamp,
    bool? isRead,
    String? relatedEntityId,
    String? relatedEntityType,
  }) {
    return NotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      category: category ?? this.category,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      relatedEntityId: relatedEntityId ?? this.relatedEntityId,
      relatedEntityType: relatedEntityType ?? this.relatedEntityType,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'message': message,
      'category': category,
      'timestamp': timestamp.toIso8601String(),
      'isRead': isRead,
      'relatedEntityId': relatedEntityId,
      'relatedEntityType': relatedEntityType,
    };
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedTimestamp;
    try {
      parsedTimestamp = DateTime.parse(json['timestamp']?.toString() ?? DateTime.now().toIso8601String());
    } catch (_) {
      parsedTimestamp = DateTime.now();
    }

    return NotificationModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      category: json['category']?.toString() ?? 'General',
      timestamp: parsedTimestamp,
      isRead: json['is_read'] == true || json['isRead'] == true,
      relatedEntityId: json['relatedEntityId']?.toString(),
      relatedEntityType: json['relatedEntityType']?.toString(),
    );
  }
}
