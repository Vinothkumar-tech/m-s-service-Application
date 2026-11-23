class SparePartModel {
  final String name;
  final int quantity;
  final double unitPrice;

  const SparePartModel({
    required this.name,
    required this.quantity,
    required this.unitPrice,
  });

  double get totalPrice => quantity * unitPrice;

  SparePartModel copyWith({
    String? name,
    int? quantity,
    double? unitPrice,
  }) {
    return SparePartModel(
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
    );
  }
}

class ServiceModel {
  final String id;
  final String customerId;
  final String customerName;
  final String customerMobile;
  final String customerAddress;
  final String serviceType;
  final String description;
  final String status;
  final String? technicianId;
  final String? technicianName;
  final DateTime scheduledDate;
  final String scheduledTime;
  final DateTime createdAt;
  final List<SparePartModel> spareParts;
  final double serviceCharge;
  final String technicianNotes;
  final double? feedbackRating;
  final String? feedbackComment;
  final String? billId;

  const ServiceModel({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.customerMobile,
    required this.customerAddress,
    required this.serviceType,
    required this.description,
    required this.status,
    this.technicianId,
    this.technicianName,
    required this.scheduledDate,
    required this.scheduledTime,
    required this.createdAt,
    this.spareParts = const [],
    this.serviceCharge = 499.0,
    this.technicianNotes = '',
    this.feedbackRating,
    this.feedbackComment,
    this.billId,
  });

  double get sparePartsTotal {
    return spareParts.fold(0.0, (sum, item) => sum + item.totalPrice);
  }

  double get grandTotal => serviceCharge + sparePartsTotal;

  ServiceModel copyWith({
    String? id,
    String? customerId,
    String? customerName,
    String? customerMobile,
    String? customerAddress,
    String? serviceType,
    String? description,
    String? status,
    String? technicianId,
    String? technicianName,
    DateTime? scheduledDate,
    String? scheduledTime,
    DateTime? createdAt,
    List<SparePartModel>? spareParts,
    double? serviceCharge,
    String? technicianNotes,
    double? feedbackRating,
    String? feedbackComment,
    String? billId,
  }) {
    return ServiceModel(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerMobile: customerMobile ?? this.customerMobile,
      customerAddress: customerAddress ?? this.customerAddress,
      serviceType: serviceType ?? this.serviceType,
      description: description ?? this.description,
      status: status ?? this.status,
      technicianId: technicianId ?? this.technicianId,
      technicianName: technicianName ?? this.technicianName,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      createdAt: createdAt ?? this.createdAt,
      spareParts: spareParts ?? this.spareParts,
      serviceCharge: serviceCharge ?? this.serviceCharge,
      technicianNotes: technicianNotes ?? this.technicianNotes,
      feedbackRating: feedbackRating ?? this.feedbackRating,
      feedbackComment: feedbackComment ?? this.feedbackComment,
      billId: billId ?? this.billId,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customerId': customerId,
      'customerName': customerName,
      'customerMobile': customerMobile,
      'customerAddress': customerAddress,
      'serviceType': serviceType,
      'description': description,
      'status': status,
      'technicianId': technicianId,
      'technicianName': technicianName,
      'scheduledDate': scheduledDate.toIso8601String().split('T').first,
      'scheduledTime': scheduledTime,
      'createdAt': createdAt.toIso8601String(),
      'serviceCharge': serviceCharge,
      'technicianNotes': technicianNotes,
      'feedbackRating': feedbackRating,
      'feedbackComment': feedbackComment,
      'billId': billId,
    };
  }

  factory ServiceModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedScheduledDate;
    try {
      parsedScheduledDate = DateTime.parse(json['scheduledDate']?.toString() ?? json['serviceDate']?.toString() ?? DateTime.now().toIso8601String());
    } catch (_) {
      parsedScheduledDate = DateTime.now();
    }

    DateTime parsedCreatedAt;
    try {
      parsedCreatedAt = DateTime.parse(json['createdAt']?.toString() ?? DateTime.now().toIso8601String());
    } catch (_) {
      parsedCreatedAt = DateTime.now();
    }

    return ServiceModel(
      id: json['id']?.toString() ?? '',
      customerId: json['customerId']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? 'Customer',
      customerMobile: json['customerMobile']?.toString() ?? '',
      customerAddress: json['customerAddress']?.toString() ?? '',
      serviceType: json['serviceType']?.toString() ?? 'General Appliance Service',
      description: json['description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Pending',
      technicianId: json['technicianId']?.toString(),
      technicianName: json['technicianName']?.toString(),
      scheduledDate: parsedScheduledDate,
      scheduledTime: json['scheduledTime']?.toString() ?? '10:00 AM',
      createdAt: parsedCreatedAt,
      serviceCharge: (json['serviceCharge'] as num?)?.toDouble() ?? 499.0,
      technicianNotes: json['technicianNotes']?.toString() ?? '',
      feedbackRating: (json['feedbackRating'] as num?)?.toDouble(),
      feedbackComment: json['feedbackComment']?.toString(),
      billId: json['billId']?.toString(),
    );
  }
}
