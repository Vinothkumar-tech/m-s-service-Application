import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/mock_data/mock_bills.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/bill_model.dart';

import '../../stock/controllers/stock_controller.dart';

class BillingController extends StateNotifier<List<BillModel>> {
  final Ref? _ref;

  BillingController([this._ref]) : super(List.from(kMockBills)) {
    loadBills();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> loadBills() async {
    _isLoading = true;
    try {
      final data = await ApiClient.instance.get(ApiEndpoints.bills);
      if (data is List && data.isNotEmpty) {
        final records = data.map((json) {
          return BillModel.fromJson(json as Map<String, dynamic>);
        }).toList();
        state = records;
        debugPrint('[BillingController] Loaded ${records.length} bills from MySQL');
      }
    } catch (e) {
      debugPrint('[BillingController] loadBills error: $e');
    } finally {
      _isLoading = false;
    }
  }

  Future<bool> markAsPaid({
    required String billId,
    required String paymentMethod,
  }) async {
    state = state.map((b) {
      if (b.id == billId) {
        return b.copyWith(
          paymentStatus: 'Paid',
          paymentMethod: paymentMethod,
          paidAt: DateTime.now(),
        );
      }
      return b;
    }).toList();

    try {
      final res = await ApiClient.instance.post(
        '${ApiEndpoints.bills}$billId/payment/',
        {'paymentMethod': paymentMethod},
      );
      return res != null;
    } catch (e) {
      debugPrint('[BillingController] markAsPaid error: $e');
      return false;
    }
  }

  Future<bool> processRefund({
    required String billId,
  }) async {
    state = state.map((b) {
      if (b.id == billId) {
        return b.copyWith(paymentStatus: 'Refunded');
      }
      return b;
    }).toList();

    try {
      final res = await ApiClient.instance.patch(
        '${ApiEndpoints.bills}$billId/',
        {'paymentStatus': 'Refunded'},
      );
      return res != null;
    } catch (_) {
      return false;
    }
  }

  /// Add bill and automatically deduct Store stock ("purchase / store minus aaganum")
  Future<bool> addBill(BillModel bill) async {
    state = [bill, ...state];

    // Instantly minus stock locally for live responsive UI
    if (_ref != null) {
      for (final sp in bill.spareParts) {
        _ref.read(stockControllerProvider.notifier).deductStockForBill(
          partName: sp.name,
          quantity: sp.quantity,
        );
      }
    }

    try {
      final payload = {
        'id': bill.id,
        'serviceId': bill.serviceId,
        'customerId': bill.customerId,
        'customerName': bill.customerName,
        'customerMobile': bill.customerMobile,
        'customerAddress': bill.customerAddress,
        'technicianId': bill.technicianId,
        'technicianName': bill.technicianName,
        'serviceType': bill.serviceType,
        'serviceCharge': bill.serviceCharge,
        'spareParts': bill.spareParts.map((p) => {
          'name': p.name,
          'quantity': p.quantity,
          'unitPrice': p.unitPrice,
        }).toList(),
        'discount': bill.discount,
        'taxPercentage': bill.taxPercentage,
        'paymentStatus': bill.paymentStatus,
        'paymentMethod': bill.paymentMethod,
      };
      final res = await ApiClient.instance.post(ApiEndpoints.bills, payload);
      if (res != null && res is Map<String, dynamic>) {
        final saved = BillModel.fromJson(res);
        state = state.map((b) => b.id == bill.id ? saved : b).toList();
        // Also refresh stock list from backend to sync MySQL quantities
        _ref?.read(stockControllerProvider.notifier).loadStocks();
        return true;
      }
      return true;
    } catch (e) {
      debugPrint('[BillingController] addBill error: $e');
      return true;
    }
  }

  /// Update / Edit an existing bill and sync modifications to MySQL backend
  Future<bool> updateBill(BillModel bill) async {
    // 1. Optimistically update local state immediately
    state = state.map((b) => b.id == bill.id ? bill : b).toList();

    try {
      final payload = {
        'id': bill.id,
        'serviceId': bill.serviceId,
        'customerId': bill.customerId,
        'customerName': bill.customerName,
        'customerMobile': bill.customerMobile,
        'customerAddress': bill.customerAddress,
        'technicianId': bill.technicianId,
        'technicianName': bill.technicianName,
        'serviceType': bill.serviceType,
        'serviceCharge': bill.serviceCharge,
        'spareParts': bill.spareParts.map((p) => {
          'name': p.name,
          'quantity': p.quantity,
          'unitPrice': p.unitPrice,
        }).toList(),
        'discount': bill.discount,
        'taxPercentage': bill.taxPercentage,
        'paymentStatus': bill.paymentStatus,
        'paymentMethod': bill.paymentMethod,
      };

      final res = await ApiClient.instance.patch(
        '${ApiEndpoints.bills}${bill.id}/',
        payload,
      );

      if (res != null && res is Map<String, dynamic>) {
        final saved = BillModel.fromJson(res);
        state = state.map((b) => b.id == bill.id ? saved : b).toList();
        _ref?.read(stockControllerProvider.notifier).loadStocks();
        debugPrint('[BillingController] Bill #${bill.id} updated successfully in MySQL');
        return true;
      }
      return true;
    } catch (e) {
      debugPrint('[BillingController] updateBill error: $e');
      return false;
    }
  }

  List<BillModel> search(String query) {
    if (query.trim().isEmpty) return state;
    final lower = query.toLowerCase();
    return state.where((b) {
      return b.id.toLowerCase().contains(lower) ||
          b.customerName.toLowerCase().contains(lower) ||
          b.serviceType.toLowerCase().contains(lower) ||
          b.technicianName.toLowerCase().contains(lower) ||
          b.paymentStatus.toLowerCase().contains(lower);
    }).toList();
  }
}

final billingControllerProvider =
    StateNotifierProvider<BillingController, List<BillModel>>((ref) {
  return BillingController(ref);
});
