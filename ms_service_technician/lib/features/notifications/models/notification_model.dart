class TechnicianNotificationModel {
  final String id;
  final String title;
  final String message;
  final String category; // Job, Salary, Attendance, Admin Announcement
  final DateTime timestamp;
  final bool isRead;
  final String? relatedJobId;

  const TechnicianNotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.timestamp,
    this.isRead = false,
    this.relatedJobId,
  });

  TechnicianNotificationModel copyWith({
    String? id,
    String? title,
    String? message,
    String? category,
    DateTime? timestamp,
    bool? isRead,
    String? relatedJobId,
  }) {
    return TechnicianNotificationModel(
      id: id ?? this.id,
      title: title ?? this.title,
      message: message ?? this.message,
      category: category ?? this.category,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      relatedJobId: relatedJobId ?? this.relatedJobId,
    );
  }

  factory TechnicianNotificationModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val is DateTime) return val;
      if (val is String && val.isNotEmpty) {
        return DateTime.tryParse(val) ?? DateTime.now();
      }
      return DateTime.now();
    }

    return TechnicianNotificationModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      category: json['category']?.toString() ?? 'Job',
      timestamp: parseDate(json['timestamp']),
      isRead: json['isRead'] == true,
      relatedJobId: json['relatedJobId']?.toString(),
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
      'relatedJobId': relatedJobId,
    };
  }
}
