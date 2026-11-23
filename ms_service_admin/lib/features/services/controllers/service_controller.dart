import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/mock_data/mock_services.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/service_model.dart';

class ServiceController extends StateNotifier<List<ServiceModel>> {
  ServiceController() : super(List.from(kMockServices)) {
    loadServices();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> loadServices() async {
    _isLoading = true;
    try {
      final data = await ApiClient.instance.get(ApiEndpoints.services);
      if (data is List && data.isNotEmpty) {
        final records = data.map((json) {
          return ServiceModel.fromJson(json as Map<String, dynamic>);
        }).toList();
        state = records;
        debugPrint('[ServiceController] Loaded ${records.length} services from MySQL');
      }
    } catch (e) {
      debugPrint('[ServiceController] loadServices error: $e');
    } finally {
      _isLoading = false;
    }
  }

  Future<bool> addService(ServiceModel service) async {
    state = [service, ...state];
    try {
      final payload = {
        'customerName': service.customerName,
        'customerMobile': service.customerMobile,
        'serviceType': service.serviceType,
        'description': service.description,
        'status': service.status,
      };
      final res = await ApiClient.instance.post(ApiEndpoints.services, payload);
      if (res != null && res is Map<String, dynamic>) {
        final saved = ServiceModel.fromJson(res);
        state = state.map((s) => s.id == service.id ? saved : s).toList();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[ServiceController] addService error: $e');
      return false;
    }
  }

  Future<bool> updateStatus(String serviceId, String newStatus) async {
    state = state.map((s) {
      if (s.id == serviceId) {
        return s.copyWith(status: newStatus);
      }
      return s;
    }).toList();

    try {
      final res = await ApiClient.instance.patch(
        '${ApiEndpoints.services}$serviceId/',
        {'status': newStatus},
      );
      return res != null;
    } catch (e) {
      debugPrint('[ServiceController] updateStatus error: $e');
      return false;
    }
  }

  void approveService(String serviceId) {
    updateStatus(serviceId, 'Approved');
  }

  void rejectService(String serviceId) {
    updateStatus(serviceId, 'Cancelled');
  }

  void assignTechnician({
    required String serviceId,
    required String technicianId,
    required String technicianName,
    DateTime? scheduledDate,
    String? scheduledTime,
  }) {
    state = state.map((s) {
      if (s.id == serviceId) {
        return s.copyWith(
          technicianId: technicianId,
          technicianName: technicianName,
          status: 'Assigned',
          scheduledDate: scheduledDate ?? s.scheduledDate,
          scheduledTime: scheduledTime ?? s.scheduledTime,
        );
      }
      return s;
    }).toList();

    ApiClient.instance.post('${ApiEndpoints.complaints}$serviceId/assign/', {
      'technicianId': technicianId,
    });
  }

  Future<bool> addSparePart(String serviceId, SparePartModel sparePart) async {
    state = state.map((s) {
      if (s.id == serviceId) {
        final updatedSpares = [...s.spareParts, sparePart];
        return s.copyWith(
          spareParts: updatedSpares,
          status: 'Spare Required',
        );
      }
      return s;
    }).toList();

    try {
      final res = await ApiClient.instance.post(
        '${ApiEndpoints.services}$serviceId/spares/',
        {
          'name': sparePart.name,
          'quantity': sparePart.quantity,
          'unitPrice': sparePart.unitPrice,
        },
      );
      return res != null;
    } catch (e) {
      debugPrint('[ServiceController] addSparePart error: $e');
      return false;
    }
  }

  Future<bool> updateTechnicianNotes(String serviceId, String notes) async {
    state = state.map((s) {
      if (s.id == serviceId) {
        return s.copyWith(technicianNotes: notes);
      }
      return s;
    }).toList();

    try {
      final res = await ApiClient.instance.patch(
        '${ApiEndpoints.services}$serviceId/',
        {'technicianNotes': notes},
      );
      return res != null;
    } catch (e) {
      debugPrint('[ServiceController] updateTechnicianNotes error: $e');
      return false;
    }
  }

  void closeService(String serviceId) {
    updateStatus(serviceId, 'Closed');
    ApiClient.instance.post('${ApiEndpoints.complaints}$serviceId/close/', {});
  }

  List<ServiceModel> search(String query) {
    if (query.trim().isEmpty) return state;
    final lower = query.toLowerCase();
    return state.where((s) {
      return s.id.toLowerCase().contains(lower) ||
          s.customerName.toLowerCase().contains(lower) ||
          s.serviceType.toLowerCase().contains(lower) ||
          (s.technicianName?.toLowerCase().contains(lower) ?? false) ||
          s.status.toLowerCase().contains(lower);
    }).toList();
  }
}

final serviceControllerProvider =
    StateNotifierProvider<ServiceController, List<ServiceModel>>((ref) {
  return ServiceController();
});
