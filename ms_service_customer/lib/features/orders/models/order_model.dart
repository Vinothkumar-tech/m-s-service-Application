class SparePartItem {
  final String name;
  final int quantity;
  final double unitPrice;

  const SparePartItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
  });

  double get totalPrice => quantity * unitPrice;

  factory SparePartItem.fromJson(Map<String, dynamic> json) {
    return SparePartItem(
      name: json['name']?.toString() ?? 'Spare Part',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ??
          (json['unit_price'] as num?)?.toDouble() ??
          0.0,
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

class OrderModel {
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
  final String? technicianPhone;
  final double? technicianRating;
  final DateTime scheduledDate;
  final String scheduledTime;
  final DateTime createdAt;
  final double serviceCharge;
  final List<SparePartItem> spareParts;
  final String? technicianNotes;
  final double? customerRating;
  final String? customerFeedback;
  final String? billId;
  final String? serviceOtp;
  final bool isServiceOtpVerified;
  final DateTime? serviceOtpExpiresAt;
  final DateTime? workStartedAt;
  final DateTime? workCompletedAt;
  final int workDurationSeconds;
  final String paymentStatus;
  final String? paymentMethod;
  final String? transactionId;

  const OrderModel({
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
    this.technicianPhone,
    this.technicianRating,
    required this.scheduledDate,
    required this.scheduledTime,
    required this.createdAt,
    this.serviceCharge = 399.0,
    this.spareParts = const [],
    this.technicianNotes,
    this.customerRating,
    this.customerFeedback,
    this.billId,
    this.serviceOtp,
    this.isServiceOtpVerified = false,
    this.serviceOtpExpiresAt,
    this.workStartedAt,
    this.workCompletedAt,
    this.workDurationSeconds = 0,
    this.paymentStatus = 'Pending',
    this.paymentMethod,
    this.transactionId,
  });

  bool get isPaid =>
      paymentStatus.toLowerCase() == 'paid' || status.toLowerCase() == 'paid';

  double get sparesTotal => spareParts.fold(0.0, (sum, item) => sum + item.totalPrice);
  double get subTotal => serviceCharge + sparesTotal;
  double get taxAmount => (subTotal * 0.18);
  double get grandTotal => subTotal + taxAmount;

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    final rawSpares = json['spareParts'];
    List<SparePartItem> parsedSpares = [];
    if (rawSpares is List) {
      parsedSpares = rawSpares.map((p) => SparePartItem.fromJson(p as Map<String, dynamic>)).toList();
    }

    DateTime parseDate(dynamic val) {
      if (val is String && val.isNotEmpty) {
        return DateTime.tryParse(val) ?? DateTime.now();
      }
      return DateTime.now();
    }

    return OrderModel(
      id: json['id']?.toString() ?? 'MS-${json['complaint_id'] ?? json['complaintId'] ?? DateTime.now().millisecondsSinceEpoch}',
      customerId: json['customerId']?.toString() ?? json['customer_id']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? json['customer_name']?.toString() ?? 'Valued Customer',
      customerMobile: json['customerMobile']?.toString() ?? json['customer_mobile']?.toString() ?? json['mobile']?.toString() ?? '',
      customerAddress: json['customerAddress']?.toString() ?? json['customer_address']?.toString() ?? json['address']?.toString() ?? 'Chennai',
      serviceType: json['serviceType']?.toString() ?? json['service_type']?.toString() ?? json['complaintType']?.toString() ?? 'Appliance Service',
      description: json['description']?.toString() ?? json['complaint_description']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Request Submitted',
      technicianId: json['technicianId']?.toString() ?? json['technician_id']?.toString(),
      technicianName: json['technicianName']?.toString() ?? json['technician_name']?.toString(),
      technicianPhone: json['technicianPhone']?.toString() ?? json['technician_mobile']?.toString() ?? '9845012399',
      technicianRating: (json['technicianRating'] as num?)?.toDouble() ?? (json['feedbackRating'] as num?)?.toDouble() ?? 4.85,
      scheduledDate: parseDate(json['scheduledDate'] ?? json['serviceDate'] ?? json['complaint_date']),
      scheduledTime: json['scheduledTime']?.toString() ?? '10:00 AM - 01:00 PM',
      createdAt: parseDate(json['createdAt'] ?? json['created_at'] ?? json['complaint_date']),
      serviceCharge: (json['serviceCharge'] as num?)?.toDouble() ?? (json['base_charge'] as num?)?.toDouble() ?? 399.0,
      spareParts: parsedSpares,
      technicianNotes: json['technicianNotes']?.toString() ?? json['resolution']?.toString(),
      customerRating: (json['customerRating'] as num?)?.toDouble() ?? (json['feedbackRating'] as num?)?.toDouble(),
      customerFeedback: json['customerFeedback']?.toString(),
      billId: json['billId']?.toString() ?? json['invoiceNumber']?.toString(),
      serviceOtp: json['serviceOtp']?.toString() ?? json['service_otp']?.toString() ?? json['otp']?.toString(),
      isServiceOtpVerified: json['isServiceOtpVerified'] == true || json['is_service_otp_verified'] == true,
      serviceOtpExpiresAt: json['serviceOtpExpiresAt'] != null || json['service_otp_expires_at'] != null
          ? DateTime.tryParse((json['serviceOtpExpiresAt'] ?? json['service_otp_expires_at']).toString())?.toLocal()
          : null,
      workStartedAt: json['workStartedAt'] != null || json['work_started_at'] != null
          ? DateTime.tryParse((json['workStartedAt'] ?? json['work_started_at']).toString())?.toLocal()
          : null,
      workCompletedAt: json['workCompletedAt'] != null || json['work_completed_at'] != null
          ? DateTime.tryParse((json['workCompletedAt'] ?? json['work_completed_at']).toString())?.toLocal()
          : null,
      workDurationSeconds: (json['workDurationSeconds'] as num?)?.toInt() ?? 0,
      paymentStatus: json['paymentStatus']?.toString() ??
          (json['status']?.toString().toLowerCase() == 'paid' ? 'Paid' : 'Pending'),
      paymentMethod: json['paymentMethod']?.toString(),
      transactionId: json['transactionId']?.toString(),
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
      'technicianPhone': technicianPhone,
      'technicianRating': technicianRating,
      'scheduledDate': scheduledDate.toIso8601String(),
      'scheduledTime': scheduledTime,
      'createdAt': createdAt.toIso8601String(),
      'serviceCharge': serviceCharge,
      'spareParts': spareParts.map((p) => p.toJson()).toList(),
      'technicianNotes': technicianNotes,
      'customerRating': customerRating,
      'customerFeedback': customerFeedback,
      'billId': billId,
      'serviceOtp': serviceOtp,
      'isServiceOtpVerified': isServiceOtpVerified,
      'serviceOtpExpiresAt': serviceOtpExpiresAt?.toIso8601String(),
      'workStartedAt': workStartedAt?.toIso8601String(),
      'workCompletedAt': workCompletedAt?.toIso8601String(),
      'workDurationSeconds': workDurationSeconds,
      'paymentStatus': paymentStatus,
      'paymentMethod': paymentMethod,
      'transactionId': transactionId,
    };
  }

  OrderModel copyWith({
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
    String? technicianPhone,
    double? technicianRating,
    DateTime? scheduledDate,
    String? scheduledTime,
    DateTime? createdAt,
    double? serviceCharge,
    List<SparePartItem>? spareParts,
    String? technicianNotes,
    double? customerRating,
    String? customerFeedback,
    String? billId,
    String? serviceOtp,
    bool? isServiceOtpVerified,
    DateTime? serviceOtpExpiresAt,
    DateTime? workStartedAt,
    DateTime? workCompletedAt,
    int? workDurationSeconds,
    String? paymentStatus,
    String? paymentMethod,
    String? transactionId,
  }) {
    return OrderModel(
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
      technicianPhone: technicianPhone ?? this.technicianPhone,
      technicianRating: technicianRating ?? this.technicianRating,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      scheduledTime: scheduledTime ?? this.scheduledTime,
      createdAt: createdAt ?? this.createdAt,
      serviceCharge: serviceCharge ?? this.serviceCharge,
      spareParts: spareParts ?? this.spareParts,
      technicianNotes: technicianNotes ?? this.technicianNotes,
      customerRating: customerRating ?? this.customerRating,
      customerFeedback: customerFeedback ?? this.customerFeedback,
      billId: billId ?? this.billId,
      serviceOtp: serviceOtp ?? this.serviceOtp,
      isServiceOtpVerified: isServiceOtpVerified ?? this.isServiceOtpVerified,
      serviceOtpExpiresAt: serviceOtpExpiresAt ?? this.serviceOtpExpiresAt,
      workStartedAt: workStartedAt ?? this.workStartedAt,
      workCompletedAt: workCompletedAt ?? this.workCompletedAt,
      workDurationSeconds: workDurationSeconds ?? this.workDurationSeconds,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      transactionId: transactionId ?? this.transactionId,
    );
  }
}
