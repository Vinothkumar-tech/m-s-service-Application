class BookingModel {
  final String id;
  final String customerId;
  final String customerName;
  final String customerMobile;
  final String serviceType;
  final String? technicianId;
  final String? technicianName;
  final DateTime bookingDate;
  final String bookingTime;
  final String status; // 'Confirmed', 'Pending', 'Rescheduled', 'Cancelled', 'Completed', 'In Progress'
  final String address;
  final String notes;

  const BookingModel({
    required this.id,
    required this.customerId,
    required this.customerName,
    required this.customerMobile,
    required this.serviceType,
    this.technicianId,
    this.technicianName,
    required this.bookingDate,
    required this.bookingTime,
    required this.status,
    required this.address,
    this.notes = '',
  });

  BookingModel copyWith({
    String? id,
    String? customerId,
    String? customerName,
    String? customerMobile,
    String? serviceType,
    String? technicianId,
    String? technicianName,
    DateTime? bookingDate,
    String? bookingTime,
    String? status,
    String? address,
    String? notes,
  }) {
    return BookingModel(
      id: id ?? this.id,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerMobile: customerMobile ?? this.customerMobile,
      serviceType: serviceType ?? this.serviceType,
      technicianId: technicianId ?? this.technicianId,
      technicianName: technicianName ?? this.technicianName,
      bookingDate: bookingDate ?? this.bookingDate,
      bookingTime: bookingTime ?? this.bookingTime,
      status: status ?? this.status,
      address: address ?? this.address,
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'customerId': customerId,
      'customerName': customerName,
      'customerMobile': customerMobile,
      'serviceType': serviceType,
      'technicianId': technicianId,
      'technicianName': technicianName,
      'bookingDate': bookingDate.toIso8601String().split('T').first,
      'bookingTime': bookingTime,
      'status': status,
      'address': address,
      'notes': notes,
    };
  }

  factory BookingModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedDate;
    try {
      parsedDate = DateTime.parse(json['bookingDate']?.toString() ?? json['scheduledDate']?.toString() ?? DateTime.now().toIso8601String());
    } catch (_) {
      parsedDate = DateTime.now();
    }

    return BookingModel(
      id: json['id']?.toString() ?? '',
      customerId: json['customerId']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? 'Customer',
      customerMobile: json['customerMobile']?.toString() ?? '',
      serviceType: json['serviceType']?.toString() ?? 'General Appliance Service',
      technicianId: json['technicianId']?.toString(),
      technicianName: json['technicianName']?.toString(),
      bookingDate: parsedDate,
      bookingTime: json['bookingTime']?.toString() ?? json['scheduledTime']?.toString() ?? '10:00 AM',
      status: json['status']?.toString() ?? 'Confirmed',
      address: json['address']?.toString() ?? json['customerAddress']?.toString() ?? '',
      notes: json['notes']?.toString() ?? '',
    );
  }
}
