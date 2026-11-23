class SpareCatalogItem {
  final String id;
  final String name;
  final String category;
  final double unitPrice;
  final int stockAvailable;
  final String unit;

  const SpareCatalogItem({
    required this.id,
    required this.name,
    required this.category,
    required this.unitPrice,
    required this.stockAvailable,
    this.unit = 'Pcs',
  });

  factory SpareCatalogItem.fromJson(Map<String, dynamic> json) {
    return SpareCatalogItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      category: json['category']?.toString() ?? 'General',
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0.0,
      stockAvailable: (json['stockAvailable'] as num?)?.toInt() ?? 20,
      unit: json['unit']?.toString() ?? 'Pcs',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'unitPrice': unitPrice,
      'stockAvailable': stockAvailable,
      'unit': unit,
    };
  }
}

class MockSpareParts {
  static final List<SpareCatalogItem> catalog = [
    const SpareCatalogItem(
      id: 'SPR-001',
      name: 'AC Run Capacitor 45µF',
      category: 'AC Service',
      unitPrice: 650.0,
      stockAvailable: 24,
    ),
    const SpareCatalogItem(
      id: 'SPR-002',
      name: 'R32 Refrigerant Gas (1 Kg)',
      category: 'AC Service',
      unitPrice: 1800.0,
      stockAvailable: 15,
      unit: 'Can',
    ),
    const SpareCatalogItem(
      id: 'SPR-003',
      name: 'Copper Flare Nut 1/2"',
      category: 'AC Service',
      unitPrice: 150.0,
      stockAvailable: 50,
    ),
    const SpareCatalogItem(
      id: 'SPR-004',
      name: 'RO Sediment Filter Cartridge',
      category: 'RO Service',
      unitPrice: 450.0,
      stockAvailable: 40,
    ),
    const SpareCatalogItem(
      id: 'SPR-005',
      name: 'RO Pre-Carbon Filter Block',
      category: 'RO Service',
      unitPrice: 550.0,
      stockAvailable: 35,
    ),
    const SpareCatalogItem(
      id: 'SPR-006',
      name: 'Dow Filmtec RO Membrane 80 GPD',
      category: 'RO Service',
      unitPrice: 2200.0,
      stockAvailable: 18,
    ),
    const SpareCatalogItem(
      id: 'SPR-007',
      name: 'Washing Machine Drain Motor',
      category: 'Washing Machine',
      unitPrice: 950.0,
      stockAvailable: 12,
    ),
    const SpareCatalogItem(
      id: 'SPR-008',
      name: 'Washing Machine Drive Belt V-19',
      category: 'Washing Machine',
      unitPrice: 350.0,
      stockAvailable: 30,
    ),
    const SpareCatalogItem(
      id: 'SPR-009',
      name: 'Refrigerator Defrost Thermostat',
      category: 'Refrigerator',
      unitPrice: 750.0,
      stockAvailable: 16,
    ),
    const SpareCatalogItem(
      id: 'SPR-010',
      name: 'Refrigerator PTC Relay + OLP',
      category: 'Refrigerator',
      unitPrice: 480.0,
      stockAvailable: 25,
    ),
  ];
}
