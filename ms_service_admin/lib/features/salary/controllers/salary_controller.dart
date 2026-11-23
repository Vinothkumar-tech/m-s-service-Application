import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/mock_data/mock_salary.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/salary_model.dart';

class SalaryController extends StateNotifier<List<SalaryModel>> {
  SalaryController() : super(List.from(kMockSalaryList)) {
    loadSalaries();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> loadSalaries() async {
    _isLoading = true;
    try {
      final data = await ApiClient.instance.get(ApiEndpoints.salary);
      if (data is List && data.isNotEmpty) {
        final records = data.map((json) {
          return SalaryModel.fromJson(json as Map<String, dynamic>);
        }).toList();
        state = records;
        debugPrint('[SalaryController] Loaded ${records.length} salary records from MySQL');
      }
    } catch (e) {
      debugPrint('[SalaryController] loadSalaries error: $e');
    } finally {
      _isLoading = false;
    }
  }

  Future<bool> markAsPaid(String salaryId) async {
    state = state.map((s) {
      if (s.id == salaryId) {
        return s.copyWith(
          paymentStatus: 'Paid',
          paidDate: DateTime.now(),
        );
      }
      return s;
    }).toList();

    try {
      final res = await ApiClient.instance.post('${ApiEndpoints.salary}$salaryId/pay/', {});
      return res != null;
    } catch (e) {
      debugPrint('[SalaryController] markAsPaid error: $e');
      return false;
    }
  }

  Future<bool> addSalary(SalaryModel salary) async {
    state = [salary, ...state];
    try {
      final res = await ApiClient.instance.post(ApiEndpoints.salary, salary.toJson());
      if (res != null && res is Map<String, dynamic>) {
        final saved = SalaryModel.fromJson(res);
        state = state.map((s) => s.id == salary.id ? saved : s).toList();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[SalaryController] addSalary error: $e');
      return false;
    }
  }
}

final salaryControllerProvider =
    StateNotifierProvider<SalaryController, List<SalaryModel>>((ref) {
  return SalaryController();
});
