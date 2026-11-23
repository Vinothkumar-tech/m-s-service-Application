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

  factory SparePartModel.fromJson(Map<String, dynamic> json) {
    return SparePartModel(
      name: json['name']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'quantity': quantity,
      'unitPrice': unitPrice,
    };
  }
}

class JobModel {
  final String id;
  final String customerId;
  final String customerName;
  final String customerPhone;
  final String customerAddress;
  final String serviceType;
  final String complaintDescription;
  final String status;
  final DateTime scheduledDate;
  final String scheduledTime;
  final double serviceCharge;
  final List<SparePartModel> spareParts;
  final String technicianNotes;
  final String paymentMode;
  final String paymentStatus;
  final DateTime? completedAt;
  final bool serviceOtpRequired;
  final DateTime? serviceOtpExpiresAt;
  final bool isServiceOtpVerified;
  final DateTime? workStartedAt;
  final DateTime? workCompletedAt;
  final int workDurationSeconds;

  const JobModel({
    required this.id,
    this.customerId = '',
    required this.customerName,
    required this.customerPhone,
    required this.customerAddress,
    required this.serviceType,
    required this.complaintDescription,
    required this.status,
    required this.scheduledDate,
    required this.scheduledTime,
    required this.serviceCharge,
    this.spareParts = const [],
    this.technicianNotes = '',
    this.paymentMode = 'Pending',
    this.paymentStatus = 'Pending',
    this.completedAt,
    this.serviceOtpRequired = false,
    this.serviceOtpExpiresAt,
    this.isServiceOtpVerified = false,
    this.workStartedAt,
    this.workCompletedAt,
    this.workDurationSeconds = 0,
  });

  double get sparePartsTotal =>
      spareParts.fold(0.0, (sum, part) => sum + part.totalPrice);

  double get totalAmount => serviceCharge + sparePartsTotal;

  JobModel copyWith({
    String? id,
    String? customerId,
    String? customerName,
    String? customerPhone,
    String? customerAddress,
    String? serviceType,
    String? complaintDescription,
    String? status,
    DateTime? scheduledDate,
    String? scheduledTime,
    double? serviceCharge,
    List<SparePartModel>? spareParts,
    String? technicianNotes,
    String? paymentMode,
    String? paymentStatus,
    DateTime? completedAt,
    bool? serviceOtpRequired,
    DateTime? serviceOtpExpiresAt,
    bool? isServiceOtpVerified,
    DateTime? workStartedAt,
    DateTime? workCompletedAt,
    int? workDurationSeconds,
  }) {
    return JobModel(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      customerAddress: customerAddress ?? this.customerAddress,
      serviceType: serviceType ?? this.serviceType,
      complaintDescription: complaintDescription ?? this.complaintDescription,
      status: status ?? this.status,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      serviceCharge: serviceCharge ?? this.serviceCharge,
      spareParts: spareParts ?? this.spareParts,
      technicianNotes: technicianNotes ?? this.technicianNotes,
      paymentMode: paymentMode ?? this.paymentMode,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      completedAt: completedAt ?? this.completedAt,
      serviceOtpRequired: serviceOtpRequired ?? this.serviceOtpRequired,
      serviceOtpExpiresAt: serviceOtpExpiresAt ?? this.serviceOtpExpiresAt,
      isServiceOtpVerified: isServiceOtpVerified ?? this.isServiceOtpVerified,
      workStartedAt: workStartedAt ?? this.workStartedAt,
      workCompletedAt: workCompletedAt ?? this.workCompletedAt,
      workDurationSeconds: workDurationSeconds ?? this.workDurationSeconds,
    );
  }

  factory JobModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val is DateTime) return val;
      if (val is String && val.isNotEmpty) {
        return DateTime.tryParse(val) ?? DateTime.now();
      }
      return DateTime.now();
    }

    DateTime? parseNullableDate(dynamic val) {
      if (val == null) return null;
      if (val is DateTime) return val;
      if (val is String && val.isNotEmpty) {
        return DateTime.tryParse(val)?.toLocal();
      }
      return null;
    }

    final rawSpares = json['spareParts'];
    final List<SparePartModel> parsedSpares = [];
    if (rawSpares is List) {
      for (final sp in rawSpares) {
        if (sp is Map<String, dynamic>) {
          parsedSpares.add(SparePartModel.fromJson(sp));
        }
      }
    }

    return JobModel(
      id: json['id']?.toString() ?? '',
      customerId: json['customerId']?.toString() ?? json['customer_id']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? 'Customer',
      customerPhone: json['customerPhone']?.toString() ?? '',
      customerAddress: json['customerAddress']?.toString() ?? 'Address not specified',
      serviceType: json['serviceType']?.toString() ?? 'General Appliance Service',
      complaintDescription: json['complaintDescription']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Assigned',
      scheduledDate: parseDate(json['scheduledDate']),
      scheduledTime: json['scheduledTime']?.toString() ?? '10:30 AM',
      serviceCharge: (json['serviceCharge'] as num?)?.toDouble() ?? 650.0,
      spareParts: parsedSpares,
      technicianNotes: json['technicianNotes']?.toString() ?? '',
      paymentMode: json['paymentMode']?.toString() ?? 'Pending',
      paymentStatus: json['paymentStatus']?.toString() ?? 'Pending',
      completedAt: json['completedAt'] != null ? parseDate(json['completedAt']) : null,
      serviceOtpRequired: json['serviceOtpRequired'] == true || json['service_otp_required'] == true,
      serviceOtpExpiresAt: parseNullableDate(json['serviceOtpExpiresAt'] ?? json['service_otp_expires_at']),
      isServiceOtpVerified: json['isServiceOtpVerified'] == true || json['is_service_otp_verified'] == true,
      workStartedAt: parseNullableDate(json['workStartedAt'] ?? json['work_started_at']),
      workCompletedAt: parseNullableDate(json['workCompletedAt'] ?? json['work_completed_at']),
      workDurationSeconds: (json['workDurationSeconds'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customerId': customerId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'customerAddress': customerAddress,
      'serviceType': serviceType,
      'complaintDescription': complaintDescription,
      'status': status,
      'scheduledDate': scheduledDate.toIso8601String(),
      'scheduledTime': scheduledTime,
      'serviceCharge': serviceCharge,
      'spareParts': spareParts.map((s) => s.toJson()).toList(),
      'technicianNotes': technicianNotes,
      'paymentMode': paymentMode,
      'paymentStatus': paymentStatus,
      'completedAt': completedAt?.toIso8601String(),
      'serviceOtpRequired': serviceOtpRequired,
      'serviceOtpExpiresAt': serviceOtpExpiresAt?.toIso8601String(),
      'isServiceOtpVerified': isServiceOtpVerified,
      'workStartedAt': workStartedAt?.toIso8601String(),
      'workCompletedAt': workCompletedAt?.toIso8601String(),
      'workDurationSeconds': workDurationSeconds,
    };
  }
}
