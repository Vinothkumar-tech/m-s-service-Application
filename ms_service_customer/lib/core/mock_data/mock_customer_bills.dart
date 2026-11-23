import '../../app/constants/app_constants.dart';
import '../../features/billing/models/bill_model.dart';
import '../../features/orders/models/order_model.dart';

final List<BillModel> kMockCustomerBills = [
  BillModel(
    id: 'INV-901',
    orderId: 'MS-1021',
    customerId: AppConstants.demoCustomerId,
    customerName: AppConstants.demoCustomerName,
    customerAddress: AppConstants.demoDefaultAddress,
    serviceType: 'AC Service & Repair',
    serviceCharge: 599.0,
    spareParts: const [
      SparePartItem(name: 'R32 Eco Refrigerant Gas (500g)', quantity: 1, unitPrice: 850.0),
      SparePartItem(name: 'Copper Pipe Flare Nut & O-Ring', quantity: 2, unitPrice: 120.0),
    ],
    discount: 100.0,
    taxPercentage: 18.0,
    paymentStatus: 'Pending',
    invoiceDate: DateTime.now(),
  ),
  BillModel(
    id: 'INV-882',
    orderId: 'MS-1018',
    customerId: AppConstants.demoCustomerId,
    customerName: AppConstants.demoCustomerName,
    customerAddress: AppConstants.demoDefaultAddress,
    serviceType: 'RO Water Purifier',
    serviceCharge: 399.0,
    spareParts: const [
      SparePartItem(name: 'Sediment Filter 5 Micron Cartridge', quantity: 1, unitPrice: 450.0),
      SparePartItem(name: 'Activated Carbon Block', quantity: 1, unitPrice: 550.0),
    ],
    discount: 50.0,
    taxPercentage: 18.0,
    paymentStatus: 'Paid',
    paymentMethod: 'UPI / Google Pay',
    transactionId: 'UPI-IND-89302198',
    invoiceDate: DateTime.now().subtract(const Duration(days: 5)),
    paidAt: DateTime.now().subtract(const Duration(days: 5, hours: 2)),
  ),
  BillModel(
    id: 'INV-850',
    orderId: 'MS-1009',
    customerId: AppConstants.demoCustomerId,
    customerName: AppConstants.demoCustomerName,
    customerAddress: AppConstants.demoDefaultAddress,
    serviceType: 'Washing Machine',
    serviceCharge: 499.0,
    spareParts: const [
      SparePartItem(name: 'Heavy-Duty Anti-Vibration Rubber Pads', quantity: 4, unitPrice: 120.0),
    ],
    discount: 0.0,
    taxPercentage: 18.0,
    paymentStatus: 'Paid',
    paymentMethod: 'Credit Card',
    transactionId: 'TXN-HDFC-491029',
    invoiceDate: DateTime.now().subtract(const Duration(days: 22)),
    paidAt: DateTime.now().subtract(const Duration(days: 22, hours: 1)),
  ),
];
