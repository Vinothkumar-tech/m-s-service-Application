import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../orders/models/order_model.dart';
import '../../../core/mock_data/mock_customer_orders.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';

final orderControllerProvider =
    StateNotifierProvider<OrderController, List<OrderModel>>((ref) {
  return OrderController();
});

final activeOrdersProvider = Provider<List<OrderModel>>((ref) {
  final orders = ref.watch(orderControllerProvider);
  return orders.where((o) => o.status != 'Completed' && o.status != 'Cancelled').toList();
});

final completedOrdersProvider = Provider<List<OrderModel>>((ref) {
  final orders = ref.watch(orderControllerProvider);
  return orders.where((o) => o.status == 'Completed' || o.status == 'Cancelled').toList();
});

class OrderController extends StateNotifier<List<OrderModel>> {
  OrderController() : super(kMockCustomerOrders) {
    loadOrders();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _activeCustomerId;
  String? _activeMobile;

  void setCustomerFilter({String? customerId, String? mobile}) {
    _activeCustomerId = customerId;
    _activeMobile = mobile;
    loadOrders();
  }

  Future<void> loadOrders() async {
    _isLoading = true;
    try {
      String endpoint = ApiEndpoints.customerServices;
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
      if (res != null && res is List && res.isNotEmpty) {
        final parsed = res.map((item) => OrderModel.fromJson(item as Map<String, dynamic>)).toList();
        state = parsed;
        debugPrint('[OrderController] Loaded ${parsed.length} service requests from backend');
      }
    } catch (e) {
      debugPrint('[OrderController] loadOrders error: $e');
    } finally {
      _isLoading = false;
    }
  }

  Future<OrderModel?> addOrder(OrderModel newOrder) async {
    // 1. Optimistic update
    state = [newOrder, ...state];

    // 2. Persist to MySQL database via customer services endpoint
    try {
      final payload = {
        'customerId': newOrder.customerId,
        'customerName': newOrder.customerName,
        'customerMobile': newOrder.customerMobile,
        'customerAddress': newOrder.customerAddress,
        'serviceType': newOrder.serviceType,
        'title': '${newOrder.serviceType} - ${newOrder.description}',
        'description': newOrder.description,
        'scheduledDate': newOrder.scheduledDate.toIso8601String(),
        'scheduledTime': newOrder.scheduledTime,
        'serviceCharge': newOrder.serviceCharge,
      };

      final res = await ApiClient.instance.post(ApiEndpoints.customerServices, payload);
      if (res != null && res is Map<String, dynamic>) {
        final saved = OrderModel.fromJson(res);
        state = state.map((o) => o.id == newOrder.id ? saved : o).toList();
        debugPrint('[OrderController] Complaint registered to backend with ID: ${saved.id}');
        return saved;
      }
    } catch (e) {
      debugPrint('[OrderController] addOrder error: $e');
    }
    return newOrder;
  }

  Future<Map<String, dynamic>> resendServiceOtp(String orderId) async {
    try {
      final res = await ApiClient.instance.post('${ApiEndpoints.customerServices}$orderId/resend-otp/', {});
      if (res != null && res is Map<String, dynamic> && res['status'] == 'success') {
        final newOtp = res['serviceOtp']?.toString();
        final expStr = res['serviceOtpExpiresAt']?.toString();
        final expDt = expStr != null ? DateTime.tryParse(expStr)?.toLocal() : DateTime.now().add(const Duration(minutes: 10));
        state = state.map((o) {
          if (o.id == orderId) {
            return o.copyWith(
              serviceOtp: newOtp ?? o.serviceOtp,
              serviceOtpExpiresAt: expDt,
              isServiceOtpVerified: false,
            );
          }
          return o;
        }).toList();
        return {'success': true, 'message': res['message']?.toString() ?? 'Fresh 10-min OTP generated!'};
      }
      return {'success': false, 'message': 'Could not resend OTP.'};
    } catch (e) {
      debugPrint('[OrderController] resendServiceOtp error: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  void cancelOrder(String orderId) {
    state = state.map((order) {
      if (order.id == orderId) {
        return order.copyWith(status: 'Cancelled');
      }
      return order;
    }).toList();
  }

  void submitRating({
    required String orderId,
    required double rating,
    required String feedback,
  }) {
    state = state.map((order) {
      if (order.id == orderId) {
        return order.copyWith(
          customerRating: rating,
          customerFeedback: feedback,
        );
      }
      return order;
    }).toList();
  }

  Future<Map<String, dynamic>> payOrder({
    required String orderId,
    required String paymentMethod,
    String? transactionId,
  }) async {
    final txn = transactionId ??
        'TXN-${paymentMethod.toUpperCase()}-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

    state = state.map((o) {
      if (o.id == orderId) {
        return o.copyWith(
          status: 'Paid',
          paymentStatus: 'Paid',
          paymentMethod: paymentMethod,
          transactionId: txn,
        );
      }
      return o;
    }).toList();

    try {
      final res = await ApiClient.instance.post(
        ApiEndpoints.customerOrderPay(orderId),
        {
          'paymentMethod': paymentMethod,
          'paymentMode': paymentMethod,
          'transactionId': txn,
        },
      );
      if (res != null && res is Map<String, dynamic>) {
        return {'success': true, 'message': res['message'] ?? 'Payment recorded successfully!'};
      }
    } catch (e) {
      debugPrint('[OrderController] payOrder error: $e');
    }
    return {'success': true, 'message': 'Payment marked as Paid!'};
  }

  void markAsPaid({
    required String orderId,
    required String paymentMethod,
    String? transactionId,
  }) {
    state = state.map((o) {
      if (o.id == orderId) {
        return o.copyWith(
          status: 'Paid',
          paymentStatus: 'Paid',
          paymentMethod: paymentMethod,
          transactionId: transactionId,
        );
      }
      return o;
    }).toList();
  }

  OrderModel? getOrderById(String orderId) {
    try {
      return state.firstWhere((o) => o.id == orderId);
    } catch (_) {
      return null;
    }
  }
}
