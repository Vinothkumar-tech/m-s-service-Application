import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/mock_data/mock_attendance.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/attendance_model.dart';

class AttendanceController extends StateNotifier<List<AttendanceModel>> {
  AttendanceController() : super(List.from(kMockAttendance)) {
    loadAttendance();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> loadAttendance() async {
    _isLoading = true;
    try {
      final data = await ApiClient.instance.get(ApiEndpoints.attendance);
      if (data is List && data.isNotEmpty) {
        final records = data.map((json) {
          return AttendanceModel.fromJson(json as Map<String, dynamic>);
        }).toList();
        state = records;
        debugPrint('[AttendanceController] Loaded ${records.length} records from MySQL database');
      }
    } catch (e) {
      debugPrint('[AttendanceController] loadAttendance error: $e');
    } finally {
      _isLoading = false;
    }
  }

  Future<bool> updateStatus(String id, String newStatus) async {
    // 1. Optimistic UI update
    state = state.map((a) {
      if (a.id == id) {
        return a.copyWith(status: newStatus);
      }
      return a;
    }).toList();

    // 2. Persist to MySQL database
    try {
      final res = await ApiClient.instance.patch('${ApiEndpoints.attendance}$id/', {
        'status': newStatus,
      });
      return res != null;
    } catch (e) {
      debugPrint('[AttendanceController] updateStatus error: $e');
      return false;
    }
  }

  Future<bool> addRecord(AttendanceModel record) async {
    // 1. Optimistic UI update
    state = [record, ...state];

    // 2. Persist directly to MySQL database
    try {
      final payload = record.toJson();
      final res = await ApiClient.instance.post(ApiEndpoints.attendance, payload);
      if (res != null && res is Map<String, dynamic>) {
        final savedRecord = AttendanceModel.fromJson(res);
        // Replace temporary record with actual database record (having MySQL auto-increment ID)
        state = state.map((a) => (a.id == record.id || a.technicianId == record.technicianId && a.date == record.date) ? savedRecord : a).toList();
        debugPrint('[AttendanceController] Saved to MySQL database with ID: ${savedRecord.id}');
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[AttendanceController] addRecord database error: $e');
      return false;
    }
  }
}

final attendanceControllerProvider =
    StateNotifierProvider<AttendanceController, List<AttendanceModel>>((ref) {
  return AttendanceController();
});

class AttendanceSummaryController extends StateNotifier<MonthlyAttendanceSummary> {
  AttendanceSummaryController() : super(kMockMonthlyAttendanceSummary) {
    loadSummary();
  }

  Future<void> loadSummary() async {
    try {
      final data = await ApiClient.instance.get(ApiEndpoints.attendanceSummary);
      if (data != null && data is Map<String, dynamic>) {
        state = MonthlyAttendanceSummary.fromJson(data);
      }
    } catch (e) {
      debugPrint('[AttendanceSummaryController] loadSummary error: $e');
    }
  }
}

final monthlyAttendanceSummaryProvider =
    StateNotifierProvider<AttendanceSummaryController, MonthlyAttendanceSummary>((ref) {
  return AttendanceSummaryController();
});
