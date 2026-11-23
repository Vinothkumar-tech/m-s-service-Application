class StockItemModel {
  final int id;
  final int stockId;
  final int sparepartId;
  final String partName;
  final String partNumber;
  final String category;
  final double unitPrice;
  final int quantity;
  final int minimumQuantity;
  final String status; // 'In Stock', 'Low Stock', 'Out of Stock'
  final DateTime? lastUpdated;

  const StockItemModel({
    required this.id,
    required this.stockId,
    required this.sparepartId,
    required this.partName,
    required this.partNumber,
    required this.category,
    required this.unitPrice,
    required this.quantity,
    this.minimumQuantity = 5,
    required this.status,
    this.lastUpdated,
  });

  bool get isLowStock => quantity <= minimumQuantity && quantity > 0;
  bool get isOutOfStock => quantity <= 0;

  StockItemModel copyWith({
    int? id,
    int? stockId,
    int? sparepartId,
    String? partName,
    String? partNumber,
    String? category,
    double? unitPrice,
    int? quantity,
    int? minimumQuantity,
    String? status,
    DateTime? lastUpdated,
  }) {
    final newQty = quantity ?? this.quantity;
    final minQ = minimumQuantity ?? this.minimumQuantity;
    final newStatus = status ??
        (newQty <= 0
            ? 'Out of Stock'
            : (newQty <= minQ ? 'Low Stock' : 'In Stock'));

    return StockItemModel(
      id: id ?? this.id,
      stockId: stockId ?? this.stockId,
      sparepartId: sparepartId ?? this.sparepartId,
      partName: partName ?? this.partName,
      partNumber: partNumber ?? this.partNumber,
      category: category ?? this.category,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: newQty,
      minimumQuantity: minQ,
      status: newStatus,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'stockId': stockId,
      'sparepartId': sparepartId,
      'partName': partName,
      'partNumber': partNumber,
      'category': category,
      'unitPrice': unitPrice,
      'quantity': quantity,
      'minimumQuantity': minimumQuantity,
      'status': status,
      'lastUpdated': lastUpdated?.toIso8601String(),
    };
  }

  factory StockItemModel.fromJson(Map<String, dynamic> json) {
    final qty = (json['quantity'] as num?)?.toInt() ?? 0;
    final minQty = (json['minimumQuantity'] as num?)?.toInt() ??
        (json['minimum_quantity'] as num?)?.toInt() ??
        5;

    String computedStatus = json['status']?.toString() ?? '';
    if (computedStatus.isEmpty) {
      if (qty <= 0) {
        computedStatus = 'Out of Stock';
      } else if (qty <= minQty) {
        computedStatus = 'Low Stock';
      } else {
        computedStatus = 'In Stock';
      }
    }

    DateTime? updated;
    if (json['lastUpdated'] != null || json['last_updated'] != null) {
      try {
        updated = DateTime.parse(
            (json['lastUpdated'] ?? json['last_updated']).toString());
      } catch (_) {}
    }

    return StockItemModel(
      id: (json['id'] as num?)?.toInt() ?? (json['stock_id'] as num?)?.toInt() ?? 1,
      stockId: (json['stockId'] as num?)?.toInt() ?? (json['stock_id'] as num?)?.toInt() ?? 1,
      sparepartId: (json['sparepartId'] as num?)?.toInt() ??
          (json['sparepart'] as num?)?.toInt() ??
          1,
      partName: json['partName']?.toString() ??
          json['part_name']?.toString() ??
          'Spare Component',
      partNumber: json['partNumber']?.toString() ??
          json['part_number']?.toString() ??
          'SP-001',
      category: json['category']?.toString() ??
          json['category_name']?.toString() ??
          'General',
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ??
          (json['unit_price'] as num?)?.toDouble() ??
          0.0,
      quantity: qty,
      minimumQuantity: minQty,
      status: computedStatus,
      lastUpdated: updated ?? DateTime.now(),
    );
  }
}

class SupplierModel {
  final int id;
  final String supplierId;
  final String supplierName;
  final String contactPerson;
  final String mobile;
  final String email;
  final String address;

  const SupplierModel({
    required this.id,
    required this.supplierId,
    required this.supplierName,
    this.contactPerson = '',
    required this.mobile,
    this.email = '',
    this.address = '',
  });

  SupplierModel copyWith({
    int? id,
    String? supplierId,
    String? supplierName,
    String? contactPerson,
    String? mobile,
    String? email,
    String? address,
  }) {
    return SupplierModel(
      id: id ?? this.id,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      contactPerson: contactPerson ?? this.contactPerson,
      mobile: mobile ?? this.mobile,
      email: email ?? this.email,
      address: address ?? this.address,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'supplierId': supplierId,
      'supplierName': supplierName,
      'contactPerson': contactPerson,
      'mobile': mobile,
      'email': email,
      'address': address,
    };
  }

  factory SupplierModel.fromJson(Map<String, dynamic> json) {
    final rawId = (json['id'] as num?)?.toInt() ??
        (json['supplier_id'] as num?)?.toInt() ??
        1;
    return SupplierModel(
      id: rawId,
      supplierId: json['supplierId']?.toString() ?? 'SUP-$rawId',
      supplierName: json['supplierName']?.toString() ??
          json['supplier_name']?.toString() ??
          'Supplier',
      contactPerson: json['contactPerson']?.toString() ??
          json['contact_person']?.toString() ??
          '',
      mobile: json['mobile']?.toString() ??
          json['mobile_number']?.toString() ??
          '',
      email: json['email']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
    );
  }
}

class PurchaseItemModel {
  final int? id;
  final int? sparepartId;
  final String partName;
  final String partNumber;
  final int quantity;
  final double unitPrice;

  const PurchaseItemModel({
    this.id,
    this.sparepartId,
    required this.partName,
    this.partNumber = '',
    required this.quantity,
    required this.unitPrice,
  });

  double get totalPrice => quantity * unitPrice;

  Map<String, dynamic> toJson() {
    return {
      if (id != null) 'id': id,
      if (sparepartId != null) 'sparepartId': sparepartId,
      'partName': partName,
      'name': partName,
      'partNumber': partNumber,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'unit_price': unitPrice,
    };
  }

  factory PurchaseItemModel.fromJson(Map<String, dynamic> json) {
    return PurchaseItemModel(
      id: (json['id'] as num?)?.toInt(),
      sparepartId: (json['sparepartId'] as num?)?.toInt() ??
          (json['sparepart'] as num?)?.toInt(),
      partName: json['partName']?.toString() ??
          json['name']?.toString() ??
          'Spare Component',
      partNumber: json['partNumber']?.toString() ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ??
          (json['unit_price'] as num?)?.toDouble() ??
          0.0,
    );
  }
}

class PurchaseOrderModel {
  final int id;
  final String purchaseId;
  final int supplierId;
  final String supplierName;
  final String supplierMobile;
  final DateTime purchaseDate;
  final String invoiceNumber;
  final double totalAmount;
  final String status; // 'Received', 'Pending', 'Cancelled'
  final List<PurchaseItemModel> items;

  const PurchaseOrderModel({
    required this.id,
    required this.purchaseId,
    required this.supplierId,
    required this.supplierName,
    this.supplierMobile = '',
    required this.purchaseDate,
    required this.invoiceNumber,
    required this.totalAmount,
    this.status = 'Received',
    this.items = const [],
  });

  int get totalItemsCount => items.fold(0, (sum, it) => sum + it.quantity);

  PurchaseOrderModel copyWith({
    int? id,
    String? purchaseId,
    int? supplierId,
    String? supplierName,
    String? supplierMobile,
    DateTime? purchaseDate,
    String? invoiceNumber,
    double? totalAmount,
    String? status,
    List<PurchaseItemModel>? items,
  }) {
    return PurchaseOrderModel(
      id: id ?? this.id,
      purchaseId: purchaseId ?? this.purchaseId,
      supplierId: supplierId ?? this.supplierId,
      supplierName: supplierName ?? this.supplierName,
      supplierMobile: supplierMobile ?? this.supplierMobile,
      purchaseDate: purchaseDate ?? this.purchaseDate,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      totalAmount: totalAmount ?? this.totalAmount,
      status: status ?? this.status,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'purchaseId': purchaseId,
      'supplierId': supplierId,
      'supplierName': supplierName,
      'supplierMobile': supplierMobile,
      'purchaseDate': purchaseDate.toIso8601String().split('T').first,
      'invoiceNumber': invoiceNumber,
      'totalAmount': totalAmount,
      'status': status,
      'items': items.map((i) => i.toJson()).toList(),
    };
  }

  factory PurchaseOrderModel.fromJson(Map<String, dynamic> json) {
    DateTime pDate;
    try {
      pDate = DateTime.parse(
          (json['purchaseDate'] ?? json['purchase_date']).toString());
    } catch (_) {
      pDate = DateTime.now();
    }

    final rawId = (json['id'] as num?)?.toInt() ??
        (json['purchase_id'] as num?)?.toInt() ??
        1;

    List<PurchaseItemModel> parsedItems = [];
    if (json['items'] is List) {
      for (final it in json['items']) {
        if (it is Map<String, dynamic>) {
          parsedItems.add(PurchaseItemModel.fromJson(it));
        }
      }
    }

    return PurchaseOrderModel(
      id: rawId,
      purchaseId: json['purchaseId']?.toString() ?? 'PO-${100 + rawId}',
      supplierId: (json['supplierId'] as num?)?.toInt() ??
          (json['supplier'] as num?)?.toInt() ??
          1,
      supplierName: json['supplierName']?.toString() ??
          json['supplier_name']?.toString() ??
          'Supplier',
      supplierMobile: json['supplierMobile']?.toString() ?? '',
      purchaseDate: pDate,
      invoiceNumber: json['invoiceNumber']?.toString() ??
          json['invoice_number']?.toString() ??
          'INV-001',
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ??
          (json['total_amount'] as num?)?.toDouble() ??
          0.0,
      status: json['status']?.toString() ??
          json['purchase_status']?.toString() ??
          'Received',
      items: parsedItems,
    );
  }
}


class TechnicianStockModel {
  final int id;
  final int technicianStockId;
  final int technicianId;
  final String technicianName;
  final String technicianMobile;
  final int sparepartId;
  final String partName;
  final String partNumber;
  final String category;
  final double unitPrice;
  final int quantity;
  final DateTime? lastUpdated;

  const TechnicianStockModel({
    required this.id,
    required this.technicianStockId,
    required this.technicianId,
    required this.technicianName,
    this.technicianMobile = '',
    required this.sparepartId,
    required this.partName,
    required this.partNumber,
    this.category = 'General',
    this.unitPrice = 0.0,
    required this.quantity,
    this.lastUpdated,
  });

  TechnicianStockModel copyWith({
    int? id,
    int? technicianStockId,
    int? technicianId,
    String? technicianName,
    String? technicianMobile,
    int? sparepartId,
    String? partName,
    String? partNumber,
    String? category,
    double? unitPrice,
    int? quantity,
    DateTime? lastUpdated,
  }) {
    return TechnicianStockModel(
      id: id ?? this.id,
      technicianStockId: technicianStockId ?? this.technicianStockId,
      technicianId: technicianId ?? this.technicianId,
      technicianName: technicianName ?? this.technicianName,
      technicianMobile: technicianMobile ?? this.technicianMobile,
      sparepartId: sparepartId ?? this.sparepartId,
      partName: partName ?? this.partName,
      partNumber: partNumber ?? this.partNumber,
      category: category ?? this.category,
      unitPrice: unitPrice ?? this.unitPrice,
      quantity: quantity ?? this.quantity,
      lastUpdated: lastUpdated ?? this.lastUpdated,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'technicianStockId': technicianStockId,
      'technicianId': technicianId,
      'technicianName': technicianName,
      'technicianMobile': technicianMobile,
      'sparepartId': sparepartId,
      'partName': partName,
      'partNumber': partNumber,
      'category': category,
      'unitPrice': unitPrice,
      'quantity': quantity,
      'lastUpdated': lastUpdated?.toIso8601String(),
    };
  }

  factory TechnicianStockModel.fromJson(Map<String, dynamic> json) {
    DateTime? dt;
    if (json['lastUpdated'] != null || json['last_updated'] != null) {
      try {
        dt = DateTime.parse((json['lastUpdated'] ?? json['last_updated']).toString());
      } catch (_) {}
    }

    final rawId = (json['id'] as num?)?.toInt() ??
        (json['technician_stock_id'] as num?)?.toInt() ??
        1;

    return TechnicianStockModel(
      id: rawId,
      technicianStockId: (json['technicianStockId'] as num?)?.toInt() ?? rawId,
      technicianId: (json['technicianId'] as num?)?.toInt() ??
          (json['technician'] as num?)?.toInt() ??
          1,
      technicianName: json['technicianName']?.toString() ??
          json['technician_name']?.toString() ??
          'Technician',
      technicianMobile: json['technicianMobile']?.toString() ?? '',
      sparepartId: (json['sparepartId'] as num?)?.toInt() ??
          (json['sparepart'] as num?)?.toInt() ??
          1,
      partName: json['partName']?.toString() ??
          json['part_name']?.toString() ??
          'Spare Part',
      partNumber: json['partNumber']?.toString() ??
          json['part_number']?.toString() ??
          'SP-001',
      category: json['category']?.toString() ?? 'General',
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ??
          (json['unit_price'] as num?)?.toDouble() ??
          0.0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      lastUpdated: dt ?? DateTime.now(),
    );
  }
}
