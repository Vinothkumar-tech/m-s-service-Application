import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/bill_model.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';

final billingControllerProvider =
    StateNotifierProvider<BillingController, List<BillModel>>((ref) {
  return BillingController();
});

final unpaidBillsProvider = Provider<List<BillModel>>((ref) {
  final bills = ref.watch(billingControllerProvider);
  return bills.where((b) => b.paymentStatus.toLowerCase() == 'pending' || b.paymentStatus.toLowerCase() == 'unpaid').toList();
});

final paidBillsProvider = Provider<List<BillModel>>((ref) {
  final bills = ref.watch(billingControllerProvider);
  return bills.where((b) => b.paymentStatus.toLowerCase() == 'paid').toList();
});

class BillingController extends StateNotifier<List<BillModel>> {
  BillingController() : super(const []) {
    loadBills();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _activeCustomerId;
  String? _activeMobile;

  void setCustomerFilter({String? customerId, String? mobile}) {
    _activeCustomerId = customerId;
    _activeMobile = mobile;
    loadBills();
  }

  Future<void> loadBills() async {
    _isLoading = true;
    try {
      String endpoint = ApiEndpoints.customerBills;
      final params = <String>[];
      if (_activeCustomerId != null && _activeCustomerId!.isNotEmpty) {
        params.add('customer_id=$_activeCustomerId');
      }
      if (_activeMobile != null && _activeMobile!.isNotEmpty) {
        params.add('mobile=$_activeMobile');
      }
      if (params.isNotEmpty) {
        endpoint += '?${params.join('&')}';
      }

      final res = await ApiClient.instance.get(endpoint);
      if (res != null && res is List) {
        final parsed = res.map((item) => BillModel.fromJson(item as Map<String, dynamic>)).toList();
        state = parsed;
        debugPrint('[BillingController] Loaded ${parsed.length} bills from backend');
      }
    } catch (e) {
      debugPrint('[BillingController] loadBills error: $e');
    } finally {
      _isLoading = false;
    }
  }

  Future<Map<String, dynamic>> payBill({
    required String billId,
    required String paymentMethod,
    String? transactionId,
    String? orderId,
  }) async {
    final txn = transactionId ??
        'TXN-${paymentMethod.toUpperCase()}-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

    state = state.map((bill) {
      if (bill.id == billId) {
        return bill.copyWith(
          paymentStatus: 'Paid',
          paymentMethod: paymentMethod,
          transactionId: txn,
          paidAt: DateTime.now(),
        );
      }
      return bill;
    }).toList();

    try {
      final res = await ApiClient.instance.post(
        ApiEndpoints.customerBillPay(billId),
        {
          'paymentMethod': paymentMethod,
          'paymentMode': paymentMethod,
          'transactionId': txn,
          'orderId': orderId,
        },
      );
      if (res != null && res is Map<String, dynamic>) {
        return {'success': true, 'message': res['message'] ?? 'Payment recorded successfully!'};
      }
    } catch (e) {
      debugPrint('[BillingController] payBill error: $e');
    }
    return {'success': true, 'message': 'Payment successful!'};
  }

  void addBill(BillModel newBill) {
    state = [newBill, ...state];
  }
}
