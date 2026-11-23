import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/mock_data/mock_customers.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/customer_model.dart';

class CustomerController extends StateNotifier<List<CustomerModel>> {
  CustomerController() : super(List.from(kMockCustomers)) {
    loadCustomers();
  }

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  Future<void> loadCustomers() async {
    _isLoading = true;
    try {
      final data = await ApiClient.instance.get(ApiEndpoints.customers);
      if (data is List && data.isNotEmpty) {
        final records = data.map((json) {
          return CustomerModel.fromJson(json as Map<String, dynamic>);
        }).toList();
        state = records;
        debugPrint('[CustomerController] Loaded ${records.length} customers from MySQL database');
      }
    } catch (e) {
      debugPrint('[CustomerController] loadCustomers error: $e');
    } finally {
      _isLoading = false;
    }
  }

  Future<bool> addCustomer(CustomerModel customer) async {
    // 1. Optimistic UI update
    state = [customer, ...state];

    // 2. Persist directly to MySQL database
    try {
      final payload = {
        'name': customer.name,
        'mobile': customer.mobile,
        'email': customer.email,
        'address': customer.address,
        'city': customer.city,
        'serviceType': customer.serviceType,
        'status': customer.status,
      };
      final res = await ApiClient.instance.post(ApiEndpoints.customers, payload);
      if (res != null && res is Map<String, dynamic>) {
        final saved = CustomerModel.fromJson(res);
        // Replace optimistic placeholder with database customer
        state = state.map((c) => c.id == customer.id ? saved : c).toList();
        debugPrint('[CustomerController] Customer saved to MySQL with ID: ${saved.id}');
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('[CustomerController] addCustomer error: $e');
      return false;
    }
  }

  Future<bool> updateCustomer(CustomerModel updated) async {
    // 1. Optimistic update
    state = state.map((c) => c.id == updated.id ? updated : c).toList();

    // 2. Persist to MySQL
    try {
      final payload = {
        'name': updated.name,
        'mobile': updated.mobile,
        'email': updated.email,
        'address': updated.address,
        'city': updated.city,
        'status': updated.status,
      };
      final res = await ApiClient.instance.put('${ApiEndpoints.customers}${updated.id}/', payload);
      return res != null;
    } catch (e) {
      debugPrint('[CustomerController] updateCustomer error: $e');
      return false;
    }
  }

  Future<bool> deleteCustomer(String id) async {
    // 1. Optimistic removal
    state = state.where((c) => c.id != id).toList();

    // 2. Delete from MySQL
    try {
      return await ApiClient.instance.delete('${ApiEndpoints.customers}$id/');
    } catch (e) {
      debugPrint('[CustomerController] deleteCustomer error: $e');
      return false;
    }
  }

  Future<bool> clearDemoCustomers() async {
    try {
      await ApiClient.instance.post('/admin/clear-demo-data/', {'type': 'customers'});
      state = state.where((c) => !c.name.toLowerCase().contains('demo') && !c.name.toLowerCase().contains('test')).toList();
      await loadCustomers();
      return true;
    } catch (e) {
      debugPrint('[CustomerController] clearDemoCustomers error: $e');
      return false;
    }
  }

  List<CustomerModel> search(String query) {
    if (query.trim().isEmpty) return state;
    final lower = query.toLowerCase();
    return state.where((c) {
      return c.name.toLowerCase().contains(lower) ||
          c.mobile.contains(lower) ||
          c.serviceType.toLowerCase().contains(lower) ||
          c.city.toLowerCase().contains(lower);
    }).toList();
  }
}

final customerControllerProvider =
    StateNotifierProvider<CustomerController, List<CustomerModel>>((ref) {
  return CustomerController();
});
