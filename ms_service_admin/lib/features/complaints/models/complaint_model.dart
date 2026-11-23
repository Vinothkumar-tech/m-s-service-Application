class ComplaintModel {
  final String id;
  final String customerId;
  final String customerName;
  final String customerMobile;
  final String complaintType;
  final String description;
  final String? technicianId;
  final String? technicianName;
  final String status; // 'Open', 'In Review', 'Assigned', 'Resolved', 'Closed'
  final DateTime createdAt;
  final String? response;
  final String? resolution;
  final DateTime? resolvedAt;

  const ComplaintModel({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.customerMobile,
    required this.complaintType,
    required this.description,
    this.technicianId,
    this.technicianName,
    required this.status,
    required this.createdAt,
    this.response,
    this.resolution,
    this.resolvedAt,
  });

  ComplaintModel copyWith({
    String? id,
    String? customerId,
    String? customerName,
    String? customerMobile,
    String? complaintType,
    String? description,
    String? technicianId,
    String? technicianName,
    String? status,
    DateTime? createdAt,
    String? response,
    String? resolution,
    DateTime? resolvedAt,
  }) {
    return ComplaintModel(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerMobile: customerMobile ?? this.customerMobile,
      complaintType: complaintType ?? this.complaintType,
      description: description ?? this.description,
      technicianId: technicianId ?? this.technicianId,
      technicianName: technicianName ?? this.technicianName,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      response: response ?? this.response,
      resolution: resolution ?? this.resolution,
      resolvedAt: resolvedAt ?? this.resolvedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customerId': customerId,
      'customerName': customerName,
      'customerMobile': customerMobile,
      'complaintType': complaintType,
      'description': description,
      'technicianId': technicianId,
      'technicianName': technicianName,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
      'response': response,
      'resolution': resolution,
      'resolvedAt': resolvedAt?.toIso8601String(),
    };
  }

  factory ComplaintModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedCreatedAt;
    try {
      parsedCreatedAt = DateTime.parse(json['createdAt']?.toString() ?? json['complaint_date']?.toString() ?? DateTime.now().toIso8601String());
    } catch (_) {
      parsedCreatedAt = DateTime.now();
    }

    DateTime? parsedResolvedAt;
    if (json['resolvedAt'] != null) {
      try {
        parsedResolvedAt = DateTime.parse(json['resolvedAt'].toString());
      } catch (_) {}
    }

    return ComplaintModel(
      id: json['id']?.toString() ?? '',
      customerId: json['customerId']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? 'Customer',
      customerMobile: json['customerMobile']?.toString() ?? '',
      complaintType: json['complaintType']?.toString() ?? 'Service Issue',
      description: json['description']?.toString() ?? '',
      technicianId: json['technicianId']?.toString(),
      technicianName: json['technicianName']?.toString(),
      status: json['status']?.toString() ?? 'Open',
      createdAt: parsedCreatedAt,
      response: json['response']?.toString(),
      resolution: json['resolution']?.toString(),
      resolvedAt: parsedResolvedAt,
    );
  }
}
