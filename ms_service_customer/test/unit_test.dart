import 'package:flutter_test/flutter_test.dart';
import 'package:ms_service_customer/app/constants/app_constants.dart';
import 'package:ms_service_customer/core/utils/currency_formatter.dart';
import 'package:ms_service_customer/core/utils/date_formatter.dart';
import 'package:ms_service_customer/core/validators/app_validators.dart';
import 'package:ms_service_customer/features/authentication/controllers/auth_controller.dart';
import 'package:ms_service_customer/features/orders/controllers/order_controller.dart';
import 'package:ms_service_customer/features/orders/models/order_model.dart';
import 'package:ms_service_customer/features/billing/controllers/billing_controller.dart';
import 'package:ms_service_customer/features/notifications/controllers/notification_controller.dart';
import 'package:ms_service_customer/features/notifications/models/notification_model.dart';

void main() {
  group('CurrencyFormatter Tests', () {
    test('formats integers with rupee symbol correctly', () {
      expect(CurrencyFormatter.format(599), '₹599');
      expect(CurrencyFormatter.format(1500), '₹1,500');
    });

    test('formats compact amounts', () {
      expect(CurrencyFormatter.formatCompact(1500), '₹1.5k');
      expect(CurrencyFormatter.formatCompact(250000), '₹2.5L');
    });
  });

  group('DateFormatter Tests', () {
    test('formats dates correctly', () {
      final date = DateTime(2026, 9, 24, 10, 30);
      expect(DateFormatter.formatDate(date), '24 Sep 2026');
      expect(DateFormatter.formatShortDate(date), '24 Sep');
    });
  });

  group('AppValidators Tests', () {
    test('validates 10-digit mobile numbers', () {
      expect(AppValidators.mobile('9840123456'), isNull);
      expect(AppValidators.mobile('98401'), isNotNull);
      expect(AppValidators.mobile(''), isNotNull);
    });

    test('validates required fields', () {
      expect(AppValidators.requiredField('Valid text', 'Field'), isNull);
      expect(AppValidators.requiredField('', 'Field'), isNotNull);
    });
  });

  group('AuthController Tests', () {
    test('starts with demo customer logged in', () {
      final controller = AuthController();
      expect(controller.state.isAuthenticated, isTrue);
      expect(controller.state.user?.name, AppConstants.demoCustomerName);
      expect(controller.state.user?.id, AppConstants.demoCustomerId);
    });

    test('updates default address', () {
      final controller = AuthController();
      controller.updateDefaultAddress('New Address, Chennai');
      expect(controller.state.user?.defaultAddress, 'New Address, Chennai');
      expect(controller.state.user?.savedAddresses.contains('New Address, Chennai'), isTrue);
    });

    test('logout clears user state', () {
      final controller = AuthController();
      controller.logout();
      expect(controller.state.isAuthenticated, isFalse);
    });
  });

  group('OrderController Tests', () {
    test('initializes with mock customer orders', () {
      final controller = OrderController();
      expect(controller.state.isNotEmpty, isTrue);
    });

    test('adds new order to the list', () {
      final controller = OrderController();
      final initialCount = controller.state.length;
      final newOrder = OrderModel(
        id: 'MS-TEST-01',
        customerId: AppConstants.demoCustomerId,
        customerName: AppConstants.demoCustomerName,
        customerMobile: AppConstants.demoCustomerPhone,
        customerAddress: AppConstants.demoDefaultAddress,
        serviceType: 'AC Service & Repair',
        description: 'Test booking',
        status: 'Request Submitted',
        scheduledDate: DateTime.now(),
        scheduledTime: '10:00 AM',
        createdAt: DateTime.now(),
      );
      controller.addOrder(newOrder);
      expect(controller.state.length, initialCount + 1);
      expect(controller.state.first.id, 'MS-TEST-01');
    });

    test('cancels order by updating status', () {
      final controller = OrderController();
      final firstId = controller.state.first.id;
      controller.cancelOrder(firstId);
      final updated = controller.getOrderById(firstId);
      expect(updated?.status, 'Cancelled');
    });
  });

  group('BillingController Tests', () {
    test('pays pending bill and records transaction', () {
      final controller = BillingController();
      controller.payBill(
        billId: 'INV-901',
        paymentMethod: 'UPI / Google Pay',
        transactionId: 'TXN-12345',
      );
      final paidBill = controller.state.firstWhere((b) => b.id == 'INV-901');
      expect(paidBill.paymentStatus, 'Paid');
      expect(paidBill.transactionId, 'TXN-12345');
    });
  });

  group('NotificationController Tests', () {
    test('marks notification as read', () {
      final controller = NotificationController();
      controller.addNotification(
        NotificationModel(
          id: 'TEST-N1',
          title: 'Test',
          message: 'Test message',
          category: 'Service',
          timestamp: DateTime.now(),
          isRead: false,
        ),
      );
      controller.markAsRead('TEST-N1');
      final notif = controller.state.firstWhere((n) => n.id == 'TEST-N1');
      expect(notif.isRead, isTrue);
    });
  });
}
