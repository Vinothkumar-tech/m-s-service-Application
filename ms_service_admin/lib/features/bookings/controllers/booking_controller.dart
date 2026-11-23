import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/mock_data/mock_bookings.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/booking_model.dart';

class BookingController extends StateNotifier<List<BookingModel>> {
  BookingController() : super(List.from(kMockBookings)) {
    loadBookings();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> loadBookings() async {
    _isLoading = true;
    try {
      final data = await ApiClient.instance.get(ApiEndpoints.bookings);
      if (data is List && data.isNotEmpty) {
        final records = data.map((json) {
          return BookingModel.fromJson(json as Map<String, dynamic>);
        }).toList();
        state = records;
        debugPrint('[BookingController] Loaded ${records.length} bookings from MySQL');
      }
    } catch (e) {
      debugPrint('[BookingController] loadBookings error: $e');
    } finally {
      _isLoading = false;
    }
  }

  Future<bool> confirmBooking(String id) async {
    state = state.map((b) => b.id == id ? b.copyWith(status: 'Confirmed') : b).toList();
    try {
      final res = await ApiClient.instance.patch('${ApiEndpoints.services}$id/', {'status': 'Confirmed'});
      return res != null;
    } catch (_) {
      return false;
    }
  }

  Future<bool> rescheduleBooking(String id, DateTime date, String time) async {
    state = state.map((b) {
      if (b.id == id) {
        return b.copyWith(
          bookingDate: date,
          bookingTime: time,
          status: 'Rescheduled',
        );
      }
      return b;
    }).toList();

    try {
      final res = await ApiClient.instance.patch('${ApiEndpoints.services}$id/', {
        'status': 'Rescheduled',
        'scheduledDate': date.toIso8601String(),
        'scheduledTime': time,
      });
      return res != null;
    } catch (_) {
      return false;
    }
  }

  Future<bool> cancelBooking(String id) async {
    state = state.map((b) => b.id == id ? b.copyWith(status: 'Cancelled') : b).toList();
    try {
      final res = await ApiClient.instance.patch('${ApiEndpoints.services}$id/', {'status': 'Cancelled'});
      return res != null;
    } catch (_) {
      return false;
    }
  }

  void assignTechnician(String id, String techId, String techName) {
    state = state.map((b) {
      if (b.id == id) {
        return b.copyWith(
          technicianId: techId,
          technicianName: techName,
          status: 'Confirmed',
        );
      }
      return b;
    }).toList();

    ApiClient.instance.post('${ApiEndpoints.complaints}$id/assign/', {
      'technicianId': techId,
    });
  }

  Future<bool> updateStatus(String id, String status) async {
    state = state.map((b) => b.id == id ? b.copyWith(status: status) : b).toList();
    try {
      final res = await ApiClient.instance.patch('${ApiEndpoints.services}$id/', {'status': status});
      return res != null;
    } catch (_) {
      return false;
    }
  }

  List<BookingModel> search(String query) {
    if (query.trim().isEmpty) return state;
    final lower = query.toLowerCase();
    return state.where((b) {
      return b.id.toLowerCase().contains(lower) ||
          b.customerName.toLowerCase().contains(lower) ||
          b.serviceType.toLowerCase().contains(lower) ||
          (b.technicianName?.toLowerCase().contains(lower) ?? false) ||
          b.status.toLowerCase().contains(lower);
    }).toList();
  }
}

final bookingControllerProvider =
    StateNotifierProvider<BookingController, List<BookingModel>>((ref) {
  return BookingController();
});
