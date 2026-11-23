import 'package:flutter/material.dart';

class ServiceCatalogItem {
  final String id;
  final String title;
  final String category;
  final String description;
  final double startingPrice;
  final String duration;
  final IconData icon;
  final Color themeColor;
  final List<String> commonIssues;
  final List<String> includes;

  const ServiceCatalogItem({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    required this.startingPrice,
    required this.duration,
    required this.icon,
    required this.themeColor,
    required this.commonIssues,
    required this.includes,
  });
}

final List<ServiceCatalogItem> kServiceCatalog = [
  const ServiceCatalogItem(
    id: 'CAT-AC',
    title: 'AC Service & Repair',
    category: 'AC',
    description: 'Deep foam jet cleaning, refrigerant check, leak detection & compressor diagnostic.',
    startingPrice: 599.0,
    duration: '45 - 60 mins',
    icon: Icons.ac_unit,
    themeColor: Color(0xFF0284C7),
    commonIssues: [
      'AC not cooling adequately',
      'Water leaking from indoor unit',
      'Gas leakage / Refill required',
      'Strange vibration or loud noise',
      'Power trip when turning on AC',
      'Annual routine maintenance / deep jet wash',
    ],
    includes: [
      'High-pressure indoor coil jet wash',
      'Outdoor condenser fins wash',
      'Gas pressure & amp check',
      'Drain pipe flush & anti-bacterial rinse',
      '30-Day Post Service Warranty',
    ],
  ),
  const ServiceCatalogItem(
    id: 'CAT-RO',
    title: 'RO Water Purifier',
    category: 'RO',
    description: 'Filter replacement, membrane flushing, TDS meter check & water leakage fix.',
    startingPrice: 399.0,
    duration: '30 - 45 mins',
    icon: Icons.water_drop,
    themeColor: Color(0xFF0D9488),
    commonIssues: [
      'Water taste or foul odor',
      'Continuous water dripping from drain',
      'Motor pump vibrating or not turning on',
      'Low water flow / tank filling slow',
      'Periodic filter cartridge replacement',
      'TDS level calibration test',
    ],
    includes: [
      'Sediment & carbon pre-filter inspection',
      'Pump pressure & booster test',
      'TDS & pH balance calibration',
      'Tubing leak proofing',
      'Genuine certified filter replacements',
    ],
  ),
  const ServiceCatalogItem(
    id: 'CAT-WM',
    title: 'Washing Machine',
    category: 'Washing Machine',
    description: 'Front & Top load repair, drum vibration, drainage pump & error code fixing.',
    startingPrice: 499.0,
    duration: '45 - 75 mins',
    icon: Icons.local_laundry_service,
    themeColor: Color(0xFF6366F1),
    commonIssues: [
      'Drum not spinning / vibrating loudly',
      'Water not draining properly',
      'Error code on digital display',
      'Water inlet continuous overflow',
      'Door lock / latch jam',
      'Severe wash cycle agitation noise',
    ],
    includes: [
      'Motor belt & pulley alignment',
      'Drain filter and pump de-clogging',
      'Inlet solenoid valve test',
      'Shock absorber inspection',
      'PCB circuit health scan',
    ],
  ),
  const ServiceCatalogItem(
    id: 'CAT-REF',
    title: 'Refrigerator Care',
    category: 'Refrigerator',
    description: 'Single/Double door frost free repair, cooling coil, thermostat & gas top-up.',
    startingPrice: 499.0,
    duration: '45 - 60 mins',
    icon: Icons.kitchen,
    themeColor: Color(0xFFD97706),
    commonIssues: [
      'Freezer working but fridge not cooling',
      'Excess ice frost buildup',
      'Compressor clicking sound without start',
      'Water pooling inside vegetable tray',
      'Door seal rubber loose / torn',
      'Cooling thermostat irregular temperature',
    ],
    includes: [
      'Compressor relay and overload check',
      'Evaporator fan motor testing',
      'Defrost timer & bimetal sensor check',
      'Condenser coil cleaning',
      'Gas pressure level check',
    ],
  ),
  const ServiceCatalogItem(
    id: 'CAT-MIC',
    title: 'Microwave & Oven',
    category: 'Kitchen Appliances',
    description: 'Magnetron repair, turntable motor, touch membrane panel & heating fix.',
    startingPrice: 349.0,
    duration: '30 - 45 mins',
    icon: Icons.microwave,
    themeColor: Color(0xFFEA580C),
    commonIssues: [
      'Microwave turns on but does not heat',
      'Glass plate turntable not rotating',
      'Touchpad keypad buttons unresponsive',
      'Sparking inside cooking chamber',
      'Fuse keeps blowing on power on',
    ],
    includes: [
      'High-voltage capacitor discharge safety test',
      'Magnetron radiation test',
      'Interlock door switch replacement',
      'Cavity clean and mica sheet check',
    ],
  ),
];
