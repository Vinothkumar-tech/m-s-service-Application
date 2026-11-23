enum ServiceCategory {
  ac('AC Service & Repair'),
  ro('RO Water Purifier'),
  washingMachine('Washing Machine'),
  refrigerator('Refrigerator Care'),
  kitchen('Kitchen Appliances');

  final String title;
  const ServiceCategory(this.title);
}

enum OrderStatus {
  pending('Request Submitted'),
  approved('Approved by Admin'),
  assigned('Technician Assigned'),
  onTheWay('Technician On The Way'),
  inProgress('Service In Progress'),
  spareRequired('Spare Parts Awaiting'),
  completed('Service Completed'),
  billPending('Bill Generated'),
  paid('Paid & Closed'),
  closed('Closed'),
  cancelled('Cancelled');

  final String label;
  const OrderStatus(this.label);
}
