import 'package:flutter_test/flutter_test.dart';
import 'package:ms_service_admin/app/theme/theme_controller.dart';
import 'package:ms_service_admin/features/authentication/controllers/auth_controller.dart';
import 'package:ms_service_admin/features/customers/controllers/customer_controller.dart';
import 'package:ms_service_admin/features/customers/models/customer_model.dart';
import 'package:ms_service_admin/features/technicians/controllers/technician_controller.dart';
import 'package:ms_service_admin/features/technicians/models/technician_model.dart';
import 'package:ms_service_admin/features/services/controllers/service_controller.dart';
import 'package:ms_service_admin/features/services/models/service_model.dart';
import 'package:ms_service_admin/features/bookings/controllers/booking_controller.dart';
import 'package:ms_service_admin/features/complaints/controllers/complaint_controller.dart';
import 'package:ms_service_admin/features/billing/controllers/billing_controller.dart';
import 'package:ms_service_admin/features/salary/controllers/salary_controller.dart';
import 'package:ms_service_admin/features/notifications/controllers/notification_controller.dart';

void main() {
  group('AuthController Tests', () {
    test('Admin demo login sets admin user successfully', () {
      final controller = AuthController();
      controller.loginAsAdmin();
      expect(controller.state.isAuthenticated, isTrue);
      expect(controller.state.user?.email, 'admin@msservice.in');
    });

    test('Password shorter than 4 characters fails', () async {
      final controller = AuthController();
      final success = await controller.login(mobileOrEmail: 'admin@msservice.in', password: '12');
      expect(success, isFalse);
      expect(controller.state.isAuthenticated, isFalse);
    });

    test('Logout clears authenticated session', () {
      final controller = AuthController();
      controller.loginAsAdmin();
      expect(controller.state.isAuthenticated, isTrue);
      controller.logout();
      expect(controller.state.isAuthenticated, isFalse);
      expect(controller.state.user, isNull);
    });
  });

  group('CustomerController Tests', () {
    test('Add and delete customer updates state', () {
      final controller = CustomerController();
      final initialCount = controller.state.length;

      final testCust = CustomerModel(
        id: 'CUST-TEST-01',
        name: 'Vikas Gupta',
        mobile: '9876543210',
        email: 'vikas@example.com',
        address: 'Sector 4, HSR Layout',
        city: 'Bengaluru',
        serviceType: 'AC Service',
        status: 'Active',
        complaintType: 'Not Cooling',
        complaintDescription: 'Gas leak',
        serviceDate: DateTime.now(),
        createdAt: DateTime.now(),
      );

      controller.addCustomer(testCust);
      expect(controller.state.length, initialCount + 1);
      expect(controller.state.first.name, 'Vikas Gupta');

      controller.deleteCustomer('CUST-TEST-01');
      expect(controller.state.length, initialCount);
    });
  });

  group('TechnicianController Tests', () {
    test('Toggle status between Active and Inactive', () {
      final controller = TechnicianController();
      final techId = controller.state.first.id;
      final initialStatus = controller.state.first.status;

      controller.toggleStatus(techId);
      final newStatus = controller.state.firstWhere((t) => t.id == techId).status;
      expect(newStatus, initialStatus == 'Active' ? 'Inactive' : 'Active');
    });

    test('Add technician increases technician count', () {
      final controller = TechnicianController();
      final count = controller.state.length;

      final tech = TechnicianModel(
        id: 'TECH-TEST',
        name: 'Manoj Kumar',
        mobile: '9845099887',
        email: 'manoj@msservice.in',
        role: 'Appliance Specialist',
        specialties: ['RO Service'],
        status: 'Active',
        assignedServices: 0,
        completedServices: 10,
        address: 'Whitefield',
        qualification: 'Diploma',
        experience: '2 Years',
        joinDate: DateTime.now(),
      );

      controller.addTechnician(tech);
      expect(controller.state.length, count + 1);
    });
  });

  group('ServiceController Workflow Tests', () {
    test('Transitions from Approved to Assigned to Spare Required to Closed', () {
      final controller = ServiceController();
      final serviceId = controller.state.first.id;

      controller.approveService(serviceId);
      expect(controller.state.firstWhere((s) => s.id == serviceId).status, 'Approved');

      controller.assignTechnician(
        serviceId: serviceId,
        technicianId: 'TECH-101',
        technicianName: 'Suresh Kumar',
      );
      final assigned = controller.state.firstWhere((s) => s.id == serviceId);
      expect(assigned.status, 'Assigned');
      expect(assigned.technicianName, 'Suresh Kumar');

      controller.addSparePart(
        serviceId,
        const SparePartModel(name: 'Gas Valve', quantity: 1, unitPrice: 350.0),
      );
      final withSpare = controller.state.firstWhere((s) => s.id == serviceId);
      expect(withSpare.status, 'Spare Required');
      expect(withSpare.spareParts.any((p) => p.name == 'Gas Valve'), isTrue);

      controller.closeService(serviceId);
      expect(controller.state.firstWhere((s) => s.id == serviceId).status, 'Closed');
    });
  });

  group('BillingController Tests', () {
    test('Mark as Paid updates status and paid timestamp', () {
      final controller = BillingController();
      final billId = controller.state.first.id;

      controller.markAsPaid(billId: billId, paymentMethod: 'UPI / QR Code');
      final bill = controller.state.firstWhere((b) => b.id == billId);
      expect(bill.paymentStatus, 'Paid');
      expect(bill.paymentMethod, 'UPI / QR Code');
      expect(bill.paidAt, isNotNull);
    });

    test('Process refund sets status to Refunded', () {
      final controller = BillingController();
      final billId = controller.state.first.id;

      controller.processRefund(billId: billId);
      final bill = controller.state.firstWhere((b) => b.id == billId);
      expect(bill.paymentStatus, 'Refunded');
    });
  });

  group('Booking & Complaint Tests', () {
    test('Reschedule booking updates date and status', () {
      final controller = BookingController();
      final bookingId = controller.state.first.id;
      final newDate = DateTime.now().add(const Duration(days: 3));

      controller.rescheduleBooking(bookingId, newDate, '04:00 PM');
      final b = controller.state.firstWhere((item) => item.id == bookingId);
      expect(b.status, 'Rescheduled');
      expect(b.bookingTime, '04:00 PM');
    });

    test('Resolve complaint updates resolution and status', () {
      final controller = ComplaintController();
      final cmpId = controller.state.first.id;

      controller.resolveComplaint(cmpId, 'Free revisit provided and issue fixed');
      final c = controller.state.firstWhere((item) => item.id == cmpId);
      expect(c.status, 'Resolved');
      expect(c.resolution, 'Free revisit provided and issue fixed');
    });
  });

  group('Salary and Notification Tests', () {
    test('Disburse salary marks payslip as Paid', () {
      final controller = SalaryController();
      final salaryId = controller.state.first.id;

      controller.markAsPaid(salaryId);
      final s = controller.state.firstWhere((item) => item.id == salaryId);
      expect(s.paymentStatus, 'Paid');
      expect(s.paidDate, isNotNull);
    });

    test('Add broadcast notification increases notification count', () {
      final controller = NotificationController();
      final initialCount = controller.state.length;

      controller.broadcastAnnouncement('Holiday Notice', 'Service center closed on Sunday');
      expect(controller.state.length, initialCount + 1);
      expect(controller.state.first.title.contains('Holiday Notice'), isTrue);
    });

    test('ThemeController switches theme correctly', () {
      final controller = ThemeController();
      controller.selectThemeById('emerald');
      expect(controller.state.id, 'emerald');
    });
  });
}
