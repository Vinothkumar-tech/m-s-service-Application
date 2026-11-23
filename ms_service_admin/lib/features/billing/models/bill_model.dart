import '../../services/models/service_model.dart';

class BillModel {
  final String id;
  final String serviceId;
  final String customerId;
  final String customerName;
  final String customerMobile;
  final String customerAddress;
  final String technicianId;
  final String technicianName;
  final String serviceType;
  final double serviceCharge;
  final List<SparePartModel> spareParts;
  final double discount;
  final double taxPercentage;
  final String paymentStatus; // 'Paid', 'Pending', 'Partially Paid', 'Refunded'
  final String paymentMethod;
  final DateTime invoiceDate;
  final DateTime? paidAt;

  const BillModel({
    required this.id,
    required this.serviceId,
    required this.customerId,
    required this.customerName,
    required this.customerMobile,
    required this.customerAddress,
    required this.technicianId,
    required this.technicianName,
    required this.serviceType,
    required this.serviceCharge,
    this.spareParts = const [],
    this.discount = 0.0,
    this.taxPercentage = 18.0,
    required this.paymentStatus,
    this.paymentMethod = 'UPI / QR Code',
    required this.invoiceDate,
    this.paidAt,
  });

  double get sparePartsTotal {
    return spareParts.fold(0.0, (sum, part) => sum + part.totalPrice);
  }

  double get subTotal {
    final raw = (serviceCharge + sparePartsTotal) - discount;
    return raw > 0 ? raw : 0.0;
  }

  double get taxAmount {
    return (subTotal * taxPercentage) / 100;
  }

  double get totalAmount {
    return subTotal + taxAmount;
  }

  BillModel copyWith({
    String? id,
    String? serviceId,
    String? customerId,
    String? customerName,
    String? customerMobile,
    String? customerAddress,
    String? technicianId,
    String? technicianName,
    String? serviceType,
    double? serviceCharge,
    List<SparePartModel>? spareParts,
    double? discount,
    double? taxPercentage,
    String? paymentStatus,
    String? paymentMethod,
    DateTime? invoiceDate,
    DateTime? paidAt,
  }) {
    return BillModel(
      id: id ?? this.id,
      serviceId: serviceId ?? this.serviceId,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerMobile: customerMobile ?? this.customerMobile,
      customerAddress: customerAddress ?? this.customerAddress,
      technicianId: technicianId ?? this.technicianId,
      technicianName: technicianName ?? this.technicianName,
      serviceType: serviceType ?? this.serviceType,
      serviceCharge: serviceCharge ?? this.serviceCharge,
      spareParts: spareParts ?? this.spareParts,
      discount: discount ?? this.discount,
      taxPercentage: taxPercentage ?? this.taxPercentage,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      paidAt: paidAt ?? this.paidAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'serviceId': serviceId,
      'customerId': customerId,
      'customerName': customerName,
      'customerMobile': customerMobile,
      'customerAddress': customerAddress,
      'technicianId': technicianId,
      'technicianName': technicianName,
      'serviceType': serviceType,
      'serviceCharge': serviceCharge,
      'discount': discount,
      'taxPercentage': taxPercentage,
      'paymentStatus': paymentStatus,
      'paymentMethod': paymentMethod,
      'invoiceDate': invoiceDate.toIso8601String().split('T').first,
      'paidAt': paidAt?.toIso8601String(),
    };
  }

  factory BillModel.fromJson(Map<String, dynamic> json) {
    DateTime parsedInvoiceDate;
    try {
      parsedInvoiceDate = DateTime.parse(json['invoiceDate']?.toString() ?? DateTime.now().toIso8601String());
    } catch (_) {
      parsedInvoiceDate = DateTime.now();
    }

    DateTime? parsedPaidAt;
    if (json['paidAt'] != null) {
      try {
        parsedPaidAt = DateTime.parse(json['paidAt'].toString());
      } catch (_) {}
    }

    List<SparePartModel> parts = [];
    if (json['spareParts'] is List) {
      for (final p in json['spareParts']) {
        if (p is Map<String, dynamic>) {
          parts.add(SparePartModel(
            name: p['name']?.toString() ?? 'Part',
            quantity: (p['quantity'] as num?)?.toInt() ?? 1,
            unitPrice: (p['unitPrice'] as num?)?.toDouble() ?? 0.0,
          ));
        }
      }
    }

    return BillModel(
      id: json['id']?.toString() ?? '',
      serviceId: json['serviceId']?.toString() ?? '',
      customerId: json['customerId']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? 'Customer',
      customerMobile: json['customerMobile']?.toString() ?? '',
      customerAddress: json['customerAddress']?.toString() ?? '',
      technicianId: json['technicianId']?.toString() ?? '',
      technicianName: json['technicianName']?.toString() ?? 'Technician',
      serviceType: json['serviceType']?.toString() ?? 'Appliance Service',
      serviceCharge: (json['serviceCharge'] as num?)?.toDouble() ?? 499.0,
      spareParts: parts,
      discount: (json['discount'] as num?)?.toDouble() ?? 0.0,
      taxPercentage: (json['taxPercentage'] as num?)?.toDouble() ?? 18.0,
      paymentStatus: json['paymentStatus']?.toString() ?? 'Pending',
      paymentMethod: json['paymentMethod']?.toString() ?? 'UPI / QR Code',
      invoiceDate: parsedInvoiceDate,
      paidAt: parsedPaidAt,
    );
  }
}
