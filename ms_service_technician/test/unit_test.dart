import 'package:flutter_test/flutter_test.dart';
import 'package:ms_service_technician/app/constants/app_constants.dart';
import 'package:ms_service_technician/app/constants/app_enums.dart';
import 'package:ms_service_technician/features/attendance/controllers/attendance_controller.dart';
import 'package:ms_service_technician/features/authentication/controllers/auth_controller.dart';
import 'package:ms_service_technician/features/earnings/controllers/salary_controller.dart';
import 'package:ms_service_technician/features/jobs/controllers/job_controller.dart';
import 'package:ms_service_technician/features/jobs/models/job_model.dart';
import 'package:ms_service_technician/features/notifications/controllers/notification_controller.dart';

void main() {
  group('TechnicianAuthController Tests', () {
    test('Technician demo login sets authenticated technician user', () {
      final controller = TechnicianAuthController();
      controller.loginAsDemo();

      expect(controller.state.isAuthenticated, isTrue);
      expect(controller.state.technician?.id, equals(AppConstants.demoTechnicianId));
      expect(controller.state.technician?.name, equals(AppConstants.demoTechnicianName));
      expect(controller.state.technician?.dutyStatus, equals(DutyStatus.onDuty));
    });

    test('Password shorter than 4 characters fails login', () async {
      final controller = TechnicianAuthController();
      final success = await controller.login('TECH-101', '12');

      expect(success, isFalse);
      expect(controller.state.isAuthenticated, isFalse);
      expect(controller.state.errorMessage, isNotNull);
    });

    test('Duty status toggle updates technician state', () {
      final controller = TechnicianAuthController();
      controller.loginAsDemo();
      controller.updateDutyStatus(DutyStatus.onBreak);

      expect(controller.state.technician?.dutyStatus, equals(DutyStatus.onBreak));

      controller.updateDutyStatus(DutyStatus.offDuty);
      expect(controller.state.technician?.dutyStatus, equals(DutyStatus.offDuty));
    });

    test('Logout clears session', () {
      final controller = TechnicianAuthController();
      controller.loginAsDemo();
      expect(controller.state.isAuthenticated, isTrue);

      controller.logout();
      expect(controller.state.isAuthenticated, isFalse);
      expect(controller.state.technician, isNull);
    });
  });

  group('JobController Lifecycle Tests', () {
    test('Start travel transitions job to On The Way', () {
      final controller = JobController();
      final initialJob = controller.state.firstWhere((j) => j.status == 'Assigned');

      controller.startTravel(initialJob.id);
      final updated = controller.state.firstWhere((j) => j.id == initialJob.id);

      expect(updated.status, equals('On The Way'));
    });

    test('Start work transitions job to In Progress', () {
      final controller = JobController();
      final job = controller.state.first;

      controller.startWork(job.id);
      final updated = controller.state.firstWhere((j) => j.id == job.id);

      expect(updated.status, equals('In Progress'));
    });

    test('Adding spare parts recalculates total amount correctly', () {
      final controller = JobController();
      final job = controller.state.first;
      final initialTotal = job.totalAmount;

      const newPart = SparePartModel(name: 'Test Filter', quantity: 2, unitPrice: 300.0);
      controller.addSparePart(job.id, newPart);

      final updated = controller.state.firstWhere((j) => j.id == job.id);
      expect(updated.totalAmount, equals(initialTotal + 600.0));
      expect(updated.spareParts.any((p) => p.name == 'Test Filter'), isTrue);
    });

    test('Completing job sets Completed status and records payment', () {
      final controller = JobController();
      final job = controller.state.first;

      controller.completeJob(
        jobId: job.id,
        paymentMode: 'Cash',
        isPaid: true,
        finalNotes: 'Refrigerant pressure steady at 120 PSI.',
      );

      final updated = controller.state.firstWhere((j) => j.id == job.id);
      expect(updated.status, equals('Completed'));
      expect(updated.paymentStatus, equals('Paid'));
      expect(updated.paymentMode, equals('Cash'));
      expect(updated.completedAt, isNotNull);
    });
  });

  group('Attendance & Salary Controller Tests', () {
    test('Punch in and punch out updates shift state', () {
      final controller = AttendanceController();
      controller.punchIn('Chennai Field Office');

      expect(controller.isPunchedIn, isTrue);
      expect(controller.todayRecord?.checkIn, isNotNull);

      controller.punchOut();
      expect(controller.isPunchedIn, isFalse);
      expect(controller.todayRecord?.checkOut, isNotNull);
    });

    test('Apply leave adds entry to attendance log', () {
      final controller = AttendanceController();
      final initialCount = controller.state.length;

      controller.applyLeave(
        date: DateTime.now().add(const Duration(days: 3)),
        leaveType: 'Casual Leave',
        reason: 'Family function',
      );

      expect(controller.state.length, equals(initialCount + 1));
    });

    test('Salary calculation and net payable verification', () {
      final controller = SalaryController();
      final currentSalary = controller.currentMonthSalary;

      expect(currentSalary.netSalary, greaterThan(20000));
      expect(currentSalary.basicSalary, equals(22000));
      expect(currentSalary.totalEarnings, equals(
        currentSalary.basicSalary +
        currentSalary.foodAllowance +
        currentSalary.petrolAllowance +
        currentSalary.outsideWorkAllowance +
        currentSalary.overtimeAmount +
        currentSalary.performanceBonus
      ));
    });

    test('Notification marking as read updates state', () {
      final controller = NotificationController();
      final unreadId = controller.state.firstWhere((n) => !n.isRead).id;

      controller.markAsRead(unreadId);
      final readItem = controller.state.firstWhere((n) => n.id == unreadId);

      expect(readItem.isRead, isTrue);
    });
  });
}
