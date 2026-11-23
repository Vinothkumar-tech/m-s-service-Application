import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/mock_data/mock_complaints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/complaint_model.dart';

class ComplaintController extends StateNotifier<List<ComplaintModel>> {
  ComplaintController() : super(List.from(kMockComplaints)) {
    loadComplaints();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> loadComplaints() async {
    _isLoading = true;
    try {
      final data = await ApiClient.instance.get(ApiEndpoints.complaints);
      if (data is List && data.isNotEmpty) {
        final records = data.map((json) {
          return ComplaintModel.fromJson(json as Map<String, dynamic>);
        }).toList();
        state = records;
        debugPrint('[ComplaintController] Loaded ${records.length} complaints from MySQL');
      }
    } catch (e) {
      debugPrint('[ComplaintController] loadComplaints error: $e');
    } finally {
      _isLoading = false;
    }
  }

  Future<bool> assignTechnician(String complaintId, String techId, String techName) async {
    state = state.map((c) {
      if (c.id == complaintId) {
        return c.copyWith(
          technicianId: techId,
          technicianName: techName,
          status: 'Assigned',
        );
      }
      return c;
    }).toList();

    try {
      final res = await ApiClient.instance.post(
        '${ApiEndpoints.complaints}$complaintId/assign/',
        {'technicianId': techId, 'remarks': 'Assigned by admin'},
      );
      return res != null;
    } catch (e) {
      debugPrint('[ComplaintController] assignTechnician error: $e');
      return false;
    }
  }

  Future<bool> respondToComplaint(String complaintId, String responseText) async {
    state = state.map((c) {
      if (c.id == complaintId) {
        return c.copyWith(
          response: responseText,
          status: c.status == 'Open' ? 'In Review' : c.status,
        );
      }
      return c;
    }).toList();

    try {
      final res = await ApiClient.instance.post(
        '${ApiEndpoints.complaints}$complaintId/respond/',
        {'response': responseText},
      );
      return res != null;
    } catch (e) {
      debugPrint('[ComplaintController] respondToComplaint error: $e');
      return false;
    }
  }

  Future<bool> resolveComplaint(String complaintId, String resolutionText) async {
    state = state.map((c) {
      if (c.id == complaintId) {
        return c.copyWith(
          resolution: resolutionText,
          resolvedAt: DateTime.now(),
          status: 'Resolved',
        );
      }
      return c;
    }).toList();

    try {
      final res = await ApiClient.instance.post(
        '${ApiEndpoints.complaints}$complaintId/resolve/',
        {'resolution': resolutionText},
      );
      return res != null;
    } catch (e) {
      debugPrint('[ComplaintController] resolveComplaint error: $e');
      return false;
    }
  }

  Future<bool> closeComplaint(String complaintId) async {
    state = state.map((c) {
      if (c.id == complaintId) {
        return c.copyWith(status: 'Closed');
      }
      return c;
    }).toList();

    try {
      final res = await ApiClient.instance.post(
        '${ApiEndpoints.complaints}$complaintId/close/',
        {},
      );
      return res != null;
    } catch (e) {
      debugPrint('[ComplaintController] closeComplaint error: $e');
      return false;
    }
  }

  List<ComplaintModel> search(String query) {
    if (query.trim().isEmpty) return state;
    final lower = query.toLowerCase();
    return state.where((c) {
      return c.id.toLowerCase().contains(lower) ||
          c.customerName.toLowerCase().contains(lower) ||
          c.complaintType.toLowerCase().contains(lower) ||
          c.description.toLowerCase().contains(lower) ||
          (c.technicianName?.toLowerCase().contains(lower) ?? false) ||
          c.status.toLowerCase().contains(lower);
    }).toList();
  }
}

final complaintControllerProvider =
    StateNotifierProvider<ComplaintController, List<ComplaintModel>>((ref) {
  return ComplaintController();
});
