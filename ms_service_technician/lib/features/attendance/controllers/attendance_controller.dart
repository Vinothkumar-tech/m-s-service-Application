import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/mock_data/mock_technician_attendance.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/attendance_model.dart';

final attendanceControllerProvider =
    StateNotifierProvider<AttendanceController, List<AttendanceModel>>((ref) {
  return AttendanceController();
});

class AttendanceController extends StateNotifier<List<AttendanceModel>> {
  AttendanceController() : super(MockTechnicianAttendance.initialAttendance) {
    loadAttendance();
  }

  Future<void> loadAttendance() async {
    try {
      final res = await ApiClient.instance.get(ApiEndpoints.attendance);
      if (res != null && res is List && res.isNotEmpty) {
        final parsed = res
            .map((item) => AttendanceModel.fromJson(item as Map<String, dynamic>))
            .toList();
        state = parsed;
        debugPrint('[AttendanceController] Loaded ${parsed.length} records.');
      }
    } catch (e) {
      debugPrint('[AttendanceController] loadAttendance error: $e');
    }
  }

  AttendanceModel? get todayRecord {
    final now = DateTime.now();
    try {
      return state.firstWhere(
        (a) =>
            a.date.year == now.year &&
            a.date.month == now.month &&
            a.date.day == now.day,
      );
    } catch (_) {
      return null;
    }
  }

  bool get isPunchedIn {
    final today = todayRecord;
    return today != null && today.checkIn != null && today.checkOut == null;
  }

  Future<void> punchIn(String location) async {
    final now = DateTime.now();
    final timeStr = DateFormat('hh:mm a').format(now);
    final today = todayRecord;

    if (today != null) {
      state = [
        for (final item in state)
          if (item.id == today.id)
            item.copyWith(
              checkIn: timeStr,
              location: location,
              status: 'Present',
              workHours: 'In Progress',
            )
          else
            item,
      ];
    } else {
      final newRecord = AttendanceModel(
        id: 'ATT-${DateFormat('yyyy-MM-dd').format(now)}',
        date: now,
        status: 'Present',
        checkIn: timeStr,
        location: location,
        workHours: 'In Progress',
        notes: 'Mobile GPS punch-in verified.',
      );
      state = [newRecord, ...state];
    }

    try {
      await ApiClient.instance.post(ApiEndpoints.punchIn, {
        'location': location,
      });
    } catch (e) {
      debugPrint('[AttendanceController] punchIn error: $e');
    }
  }

  Future<void> punchOut() async {
    final now = DateTime.now();
    final timeStr = DateFormat('hh:mm a').format(now);
    final today = todayRecord;

    if (today != null) {
      state = [
        for (final item in state)
          if (item.id == today.id)
            item.copyWith(
              checkOut: timeStr,
              workHours: '8h 45m',
              notes: 'Daily shift completed.',
            )
          else
            item,
      ];
    }

    try {
      await ApiClient.instance.post(ApiEndpoints.punchOut, {});
    } catch (e) {
      debugPrint('[AttendanceController] punchOut error: $e');
    }
  }

  Future<void> applyLeave({
    required DateTime date,
    required String leaveType,
    required String reason,
  }) async {
    final newLeave = AttendanceModel(
      id: 'LEV-${DateFormat('yyyy-MM-dd').format(date)}',
      date: date,
      status: leaveType,
      notes: reason,
    );
    state = [newLeave, ...state];

    try {
      await ApiClient.instance.post(ApiEndpoints.applyLeave, {
        'date': DateFormat('yyyy-MM-dd').format(date),
        'leaveType': leaveType,
        'reason': reason,
      });
    } catch (e) {
      debugPrint('[AttendanceController] applyLeave error: $e');
    }
  }
}
