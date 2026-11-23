import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/mock_data/mock_technicians.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/technician_model.dart';

class TechnicianController extends StateNotifier<List<TechnicianModel>> {
  TechnicianController() : super(List.from(kMockTechnicians)) {
    loadTechnicians();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> loadTechnicians() async {
    _isLoading = true;
    try {
      final data = await ApiClient.instance.get(ApiEndpoints.technicians);
      if (data is List && data.isNotEmpty) {
        final records = data.map((json) {
          return TechnicianModel.fromJson(json as Map<String, dynamic>);
        }).toList();
        state = records;
        debugPrint('[TechnicianController] Loaded ${records.length} technicians from MySQL database');
      }
    } catch (e) {
      debugPrint('[TechnicianController] loadTechnicians error: $e');
    } finally {
      _isLoading = false;
    }
  }

  Future<bool> addTechnician(TechnicianModel technician, {String? password}) async {
    // 1. Optimistic UI update
    state = [technician, ...state];

    // 2. Persist directly to MySQL database
    try {
      final payload = {
        'name': technician.name,
        'mobile': technician.mobile,
        'email': technician.email,
        'qualification': technician.qualification,
        'specialties': technician.specialties,
        'status': technician.status,
        if (password != null && password.isNotEmpty) 'password': password,
      };
      final res = await ApiClient.instance.post(ApiEndpoints.technicians, payload);
      if (res != null && res is Map<String, dynamic>) {
        final saved = TechnicianModel.fromJson(res);
        state = state.map((t) => t.id == technician.id ? saved : t).toList();
        debugPrint('[TechnicianController] Saved to MySQL database with ID: ${saved.id}');
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[TechnicianController] addTechnician error: $e');
      return false;
    }
  }

  Future<bool> updateTechnician(TechnicianModel updated) async {
    state = state.map((t) => t.id == updated.id ? updated : t).toList();
    try {
      final payload = {
        'name': updated.name,
        'mobile': updated.mobile,
        'email': updated.email,
        'qualification': updated.qualification,
        'status': updated.status,
      };
      final res = await ApiClient.instance.put('${ApiEndpoints.technicians}${updated.id}/', payload);
      return res != null;
    } catch (e) {
      debugPrint('[TechnicianController] updateTechnician error: $e');
      return false;
    }
  }

  Future<bool> toggleStatus(String id) async {
    final tech = state.firstWhere((t) => t.id == id, orElse: () => state.first);
    final newStatus = tech.status == 'Active' ? 'Inactive' : 'Active';

    state = state.map((t) {
      if (t.id == id) {
        return t.copyWith(status: newStatus);
      }
      return t;
    }).toList();

    try {
      final res = await ApiClient.instance.patch('${ApiEndpoints.technicians}$id/', {
        'status': newStatus,
      });
      return res != null;
    } catch (e) {
      debugPrint('[TechnicianController] toggleStatus error: $e');
      return false;
    }
  }

  Future<bool> clearDemoTechnicians() async {
    try {
      await ApiClient.instance.post('/admin/clear-demo-data/', {'type': 'technicians'});
      state = state.where((t) => !t.name.toLowerCase().contains('demo') && !t.name.toLowerCase().contains('test')).toList();
      await loadTechnicians();
      return true;
    } catch (e) {
      debugPrint('[TechnicianController] clearDemo error: $e');
      return false;
    }
  }

  Future<bool> deleteTechnician(String id) async {
    state = state.where((t) => t.id != id).toList();
    try {
      return await ApiClient.instance.delete('${ApiEndpoints.technicians}$id/');
    } catch (e) {
      debugPrint('[TechnicianController] deleteTechnician error: $e');
      return false;
    }
  }

  List<TechnicianModel> get activeTechnicians =>
      state.where((t) => t.status == 'Active').toList();

  List<TechnicianModel> search(String query) {
    if (query.trim().isEmpty) return state;
    final lower = query.toLowerCase();
    return state.where((t) {
      return t.name.toLowerCase().contains(lower) ||
          t.mobile.contains(lower) ||
          t.role.toLowerCase().contains(lower) ||
          t.specialties.any((s) => s.toLowerCase().contains(lower));
    }).toList();
  }
}

final technicianControllerProvider =
    StateNotifierProvider<TechnicianController, List<TechnicianModel>>((ref) {
  return TechnicianController();
});
