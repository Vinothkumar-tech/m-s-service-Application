class CustomerModel {
  final String id;
  final String name;
  final String mobile;
  final String email;
  final String address;
  final String city;
  final String serviceType;
  final String status; // 'Active', 'Inactive'
  final String complaintType;
  final String complaintDescription;
  final DateTime serviceDate;
  final DateTime createdAt;
  final int totalServices;
  final double pendingBills;
  final double feedbackRating;

  const CustomerModel({
    required this.id,
    required this.name,
    required this.mobile,
    required this.email,
    required this.address,
    required this.city,
    required this.serviceType,
    required this.status,
    required this.complaintType,
    required this.complaintDescription,
    required this.serviceDate,
    required this.createdAt,
    this.totalServices = 1,
    this.pendingBills = 0.0,
    this.feedbackRating = 5.0,
  });

  CustomerModel copyWith({
    String? id,
    String? name,
    String? mobile,
    String? email,
    String? address,
    String? city,
    String? serviceType,
    String? status,
    String? complaintType,
    String? complaintDescription,
    DateTime? serviceDate,
    DateTime? createdAt,
    int? totalServices,
    double? pendingBills,
    double? feedbackRating,
  }) {
    return CustomerModel(
      id: id ?? this.id,
      name: name ?? this.name,
      mobile: mobile ?? this.mobile,
      email: email ?? this.email,
      address: address ?? this.address,
      city: city ?? this.city,
      serviceType: serviceType ?? this.serviceType,
      status: status ?? this.status,
      complaintType: complaintType ?? this.complaintType,
      complaintDescription: complaintDescription ?? this.complaintDescription,
      serviceDate: serviceDate ?? this.serviceDate,
      createdAt: createdAt ?? this.createdAt,
      totalServices: totalServices ?? this.totalServices,
      pendingBills: pendingBills ?? this.pendingBills,
      feedbackRating: feedbackRating ?? this.feedbackRating,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'mobile': mobile,
      'email': email,
      'address': address,
      'city': city,
      'serviceType': serviceType,
      'status': status,
      'complaintType': complaintType,
      'complaintDescription': complaintDescription,
      'serviceDate': serviceDate.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'totalServices': totalServices,
      'pendingBills': pendingBills,
      'feedbackRating': feedbackRating,
    };
  }

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedServiceDate;
    try {
      parsedServiceDate = DateTime.parse(json['serviceDate']?.toString() ?? DateTime.now().toIso8601String());
    } catch (_) {
      parsedServiceDate = DateTime.now();
    }

    DateTime parsedCreatedAt;
    try {
      parsedCreatedAt = DateTime.parse(json['createdAt']?.toString() ?? DateTime.now().toIso8601String());
    } catch (_) {
      parsedCreatedAt = DateTime.now();
    }

    return CustomerModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      mobile: json['mobile']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      city: json['city']?.toString() ?? 'Madurai',
      serviceType: json['serviceType']?.toString() ?? 'General Appliance Service',
      status: json['status']?.toString() ?? 'Active',
      complaintType: json['complaintType']?.toString() ?? 'General Inspection',
      complaintDescription: json['complaintDescription']?.toString() ?? 'Routine checkup',
      serviceDate: parsedServiceDate,
      createdAt: parsedCreatedAt,
      totalServices: (json['totalServices'] as num?)?.toInt() ?? 1,
      pendingBills: (json['pendingBills'] as num?)?.toDouble() ?? 0.0,
      feedbackRating: (json['feedbackRating'] as num?)?.toDouble() ?? 5.0,
    );
  }
}
