import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/mock_data/mock_technician_salary.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/salary_model.dart';

final salaryControllerProvider =
    StateNotifierProvider<SalaryController, List<TechnicianSalaryModel>>((ref) {
  return SalaryController();
});

class SalaryController extends StateNotifier<List<TechnicianSalaryModel>> {
  SalaryController() : super(MockTechnicianSalary.salaryHistory) {
    loadSalary();
  }

  TechnicianSalaryModel get currentMonthSalary => state.first;

  Future<void> loadSalary() async {
    try {
      final res = await ApiClient.instance.get(ApiEndpoints.salary);
      if (res != null && res is List && res.isNotEmpty) {
        final parsed = res
            .map((item) => TechnicianSalaryModel.fromJson(item as Map<String, dynamic>))
            .toList();
        state = parsed;
        debugPrint('[SalaryController] Loaded ${parsed.length} salary records from backend.');
      }
    } catch (e) {
      debugPrint('[SalaryController] loadSalary error: $e');
    }
  }
}
