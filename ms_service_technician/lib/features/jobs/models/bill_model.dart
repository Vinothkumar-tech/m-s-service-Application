import 'job_model.dart';

class BillModel {
  final String id;
  final String jobId;
  final String serviceId;
  final int? complaintId;
  final String customerId;
  final String customerName;
  final String customerMobile;
  final String customerAddress;
  final String technicianId;
  final String technicianName;
  final String technicianMobile;
  final String serviceType;
  final double serviceCharge;
  final List<SparePartModel> spareParts;
  final double discount;
  final double taxPercentage;
  final double taxAmount;
  final double grandTotal;
  final String paymentStatus; // 'Paid', 'Pending', 'Partially Paid'
  final String paymentMethod;
  final DateTime invoiceDate;
  final DateTime? paidAt;
  final bool isDraft;

  const BillModel({
    required this.id,
    required this.jobId,
    this.serviceId = '',
    this.complaintId,
    required this.customerId,
    required this.customerName,
    required this.customerMobile,
    required this.customerAddress,
    required this.technicianId,
    required this.technicianName,
    this.technicianMobile = '',
    required this.serviceType,
    required this.serviceCharge,
    this.spareParts = const [],
    this.discount = 0.0,
    this.taxPercentage = 18.0,
    this.taxAmount = 0.0,
    this.grandTotal = 0.0,
    required this.paymentStatus,
    this.paymentMethod = 'UPI / QR Code',
    required this.invoiceDate,
    this.paidAt,
    this.isDraft = false,
  });

  double get sparePartsTotal =>
      spareParts.fold(0.0, (sum, part) => sum + part.totalPrice);

  double get subTotal {
    final raw = (serviceCharge + sparePartsTotal) - discount;
    return raw > 0 ? raw : 0.0;
  }

  double get calculatedTaxAmount => (subTotal * taxPercentage) / 100;

  double get calculatedGrandTotal => subTotal + calculatedTaxAmount;

  double get totalAmount => grandTotal > 0 ? grandTotal : calculatedGrandTotal;

  BillModel copyWith({
    String? id,
    String? jobId,
    String? serviceId,
    int? complaintId,
    String? customerId,
    String? customerName,
    String? customerMobile,
    String? customerAddress,
    String? technicianId,
    String? technicianName,
    String? technicianMobile,
    String? serviceType,
    double? serviceCharge,
    List<SparePartModel>? spareParts,
    double? discount,
    double? taxPercentage,
    double? taxAmount,
    double? grandTotal,
    String? paymentStatus,
    String? paymentMethod,
    DateTime? invoiceDate,
    DateTime? paidAt,
    bool? isDraft,
  }) {
    return BillModel(
      id: id ?? this.id,
      jobId: jobId ?? this.jobId,
      serviceId: serviceId ?? this.serviceId,
      complaintId: complaintId ?? this.complaintId,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerMobile: customerMobile ?? this.customerMobile,
      customerAddress: customerAddress ?? this.customerAddress,
      technicianId: technicianId ?? this.technicianId,
      technicianName: technicianName ?? this.technicianName,
      technicianMobile: technicianMobile ?? this.technicianMobile,
      serviceType: serviceType ?? this.serviceType,
      serviceCharge: serviceCharge ?? this.serviceCharge,
      spareParts: spareParts ?? this.spareParts,
      discount: discount ?? this.discount,
      taxPercentage: taxPercentage ?? this.taxPercentage,
      taxAmount: taxAmount ?? this.taxAmount,
      grandTotal: grandTotal ?? this.grandTotal,
      paymentStatus: paymentStatus ?? this.paymentStatus,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      invoiceDate: invoiceDate ?? this.invoiceDate,
      paidAt: paidAt ?? this.paidAt,
      isDraft: isDraft ?? this.isDraft,
    );
  }

  factory BillModel.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic val) {
      if (val is DateTime) return val;
      if (val is String && val.isNotEmpty) {
        return DateTime.tryParse(val) ?? DateTime.now();
      }
      return DateTime.now();
    }

    final rawSpares = json['spareParts'];
    final List<SparePartModel> parts = [];
    if (rawSpares is List) {
      for (final sp in rawSpares) {
        if (sp is Map<String, dynamic>) {
          parts.add(SparePartModel.fromJson(sp));
        }
      }
    }

    final sCharge = (json['serviceCharge'] as num?)?.toDouble() ?? 499.0;
    final disc = (json['discount'] as num?)?.toDouble() ?? 0.0;
    final taxPct = (json['taxPercentage'] as num?)?.toDouble() ?? 18.0;
    final sparesSum = parts.fold(0.0, (sum, part) => sum + part.totalPrice);
    final taxable = (sCharge + sparesSum - disc) > 0 ? (sCharge + sparesSum - disc) : 0.0;
    final fallbackTax = (taxable * taxPct) / 100;
    final fallbackTotal = taxable + fallbackTax;
    final taxAmt = (json['taxAmount'] as num?)?.toDouble();
    final gTotal = (json['grandTotal'] as num?)?.toDouble() ??
        (json['totalAmount'] as num?)?.toDouble();

    return BillModel(
      id: json['id']?.toString() ?? json['invoiceNumber']?.toString() ?? '',
      jobId: json['jobId']?.toString() ?? '',
      serviceId: json['serviceId']?.toString() ?? '',
      complaintId: (json['complaintId'] as num?)?.toInt(),
      customerId: json['customerId']?.toString() ?? '',
      customerName: json['customerName']?.toString() ?? 'Valued Customer',
      customerMobile: json['customerMobile']?.toString() ?? '',
      customerAddress: json['customerAddress']?.toString() ?? 'On File',
      technicianId: json['technicianId']?.toString() ?? '',
      technicianName: json['technicianName']?.toString() ?? 'Technician',
      technicianMobile: json['technicianMobile']?.toString() ?? '',
      serviceType: json['serviceType']?.toString() ?? 'Appliance Service',
      serviceCharge: sCharge,
      spareParts: parts,
      discount: disc,
      taxPercentage: taxPct,
      taxAmount: taxAmt ?? fallbackTax,
      grandTotal: gTotal ?? fallbackTotal,
      paymentStatus: json['paymentStatus']?.toString() ?? 'Pending',
      paymentMethod: json['paymentMethod']?.toString() ?? 'UPI / QR Code',
      invoiceDate: parseDate(json['invoiceDate']),
      paidAt: json['paidAt'] != null ? parseDate(json['paidAt']) : null,
      isDraft: json['isDraft'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'invoiceNumber': id,
      'jobId': jobId,
      'serviceId': serviceId,
      'complaintId': complaintId,
      'customerId': customerId,
      'customerName': customerName,
      'customerMobile': customerMobile,
      'customerAddress': customerAddress,
      'technicianId': technicianId,
      'technicianName': technicianName,
      'technicianMobile': technicianMobile,
      'serviceType': serviceType,
      'serviceCharge': serviceCharge,
      'spareParts': spareParts.map((p) => p.toJson()).toList(),
      'discount': discount,
      'taxPercentage': taxPercentage,
      'taxAmount': taxAmount,
      'grandTotal': grandTotal,
      'totalAmount': grandTotal,
      'paymentStatus': paymentStatus,
      'paymentMethod': paymentMethod,
      'invoiceDate': invoiceDate.toIso8601String(),
      'paidAt': paidAt?.toIso8601String(),
      'isDraft': isDraft,
    };
  }
}
