import '../../orders/models/order_model.dart';

class BillModel {
  final String id;
  final String orderId;
  final String customerId;
  final String customerName;
  final String customerAddress;
  final String serviceType;
  final double serviceCharge;
  final List<SparePartItem> spareParts;
  final double discount;
  final double taxPercentage;
  final String paymentStatus;
  final String? paymentMethod;
  final String? transactionId;
  final DateTime invoiceDate;
  final DateTime? paidAt;

  const BillModel({
    required this.id,
    required this.orderId,
    required this.customerId,
    required this.customerName,
    required this.customerAddress,
    required this.serviceType,
    required this.serviceCharge,
    this.spareParts = const [],
    this.discount = 0.0,
    this.taxPercentage = 18.0,
    required this.paymentStatus,
    this.paymentMethod,
    this.transactionId,
    required this.invoiceDate,
    this.paidAt,
  });

  double get sparePartsTotal =>
      spareParts.fold(0.0, (sum, item) => sum + item.totalPrice);

  double get sparesTotal => sparePartsTotal;

  double get subtotal => serviceCharge + sparePartsTotal - discount;

  double get taxAmount => (subtotal * (taxPercentage / 100));

  double get totalAmount => subtotal + taxAmount;

  double get grandTotal => totalAmount;

  factory BillModel.fromJson(Map<String, dynamic> json) {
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

    final rawStatus = (json['paymentStatus'] ?? json['status'] ?? 'Pending').toString();
    final normalizedStatus = rawStatus.toLowerCase() == 'unpaid' ? 'Pending' : rawStatus;

    return BillModel(
      id: json['id']?.toString() ?? json['invoiceNumber']?.toString() ?? 'INV-${DateTime.now().millisecondsSinceEpoch}',
      orderId: json['orderId']?.toString() ?? json['serviceId']?.toString() ?? 'MS-${json['complaint_id'] ?? '1001'}',
      customerId: json['customerId']?.toString() ?? json['customer_id']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? json['customer_name']?.toString() ?? 'Valued Customer',
      customerAddress: json['customerAddress']?.toString() ?? json['address']?.toString() ?? 'Chennai',
      serviceType: json['serviceType']?.toString() ?? 'Appliance Service & Repair',
      serviceCharge: (json['serviceCharge'] as num?)?.toDouble() ?? 499.0,
      spareParts: parsedSpares,
      discount: (json['discount'] as num?)?.toDouble() ?? (json['discount_amount'] as num?)?.toDouble() ?? 0.0,
      taxPercentage: (json['taxPercentage'] as num?)?.toDouble() ?? 18.0,
      paymentStatus: normalizedStatus,
      paymentMethod: json['paymentMethod']?.toString(),
      transactionId: json['transactionId']?.toString() ?? json['transaction_reference']?.toString(),
      invoiceDate: parseDate(json['invoiceDate'] ?? json['invoice_date']),
      paidAt: json['paidAt'] != null ? parseDate(json['paidAt']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'orderId': orderId,
      'customerId': customerId,
      'customerName': customerName,
      'customerAddress': customerAddress,
      'serviceType': serviceType,
      'serviceCharge': serviceCharge,
      'spareParts': spareParts.map((p) => p.toJson()).toList(),
      'discount': discount,
      'taxPercentage': taxPercentage,
      'paymentStatus': paymentStatus,
      'paymentMethod': paymentMethod,
      'transactionId': transactionId,
      'invoiceDate': invoiceDate.toIso8601String(),
      'paidAt': paidAt?.toIso8601String(),
    };
  }

  BillModel copyWith({
    String? id,
    String? orderId,
    String? customerId,
    String? customerName,
    String? customerAddress,
    String? serviceType,
    double? serviceCharge,
    List<SparePartItem>? spareParts,
    double? discount,
    double? taxPercentage,
    String? paymentStatus,
    String? paymentMethod,
    String? transactionId,
    DateTime? invoiceDate,
    DateTime? paidAt,
  }) {
    return BillModel(
      id: id ?? this.id,
      orderId: orderId ?? this.orderId,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerAddress: customerAddress ?? this.customerAddress,
      serviceType: serviceType ?? this.serviceType,
      serviceCharge: serviceCharge ?? this.serviceCharge,
      spareParts: spareParts ?? this.spareParts,
      discount: discount ?? this.discount,
      taxPercentage: taxPercentage ?? this.taxPercentage,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      transactionId: transactionId ?? this.transactionId,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      paidAt: paidAt ?? this.paidAt,
    );
  }
}
