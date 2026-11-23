import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/constants/app_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/services/push_notification_service.dart';
import '../models/customer_user_model.dart';

class AuthState {
  final CustomerUserModel? user;
  final bool isAuthenticated;
  final bool isLoading;
  final String? errorMessage;

  const AuthState({
    this.user,
    this.isAuthenticated = false,
    this.isLoading = false,
    this.errorMessage,
  });

  AuthState copyWith({
    CustomerUserModel? user,
    bool? isAuthenticated,
    bool? isLoading,
    String? errorMessage,
  }) {
    return AuthState(
      user: user ?? this.user,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

final authControllerProvider = StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController();
});

class AuthController extends StateNotifier<AuthState> {
  AuthController() : super(const AuthState());

  Future<void> demoLogin() async {
    state = state.copyWith(isLoading: true);
    // 1. Sync with backend MySQL database so customer appears in Admin immediately
    try {
      final res = await ApiClient.instance.post(ApiEndpoints.customerLogin, {
        'mobile': AppConstants.demoCustomerPhone,
        'password': AppConstants.demoPassword,
        'name': AppConstants.demoCustomerName,
        'address': AppConstants.demoDefaultAddress,
      });

      if (res != null && res is Map<String, dynamic> && res['customer'] != null) {
        final cust = res['customer'];
        if (res['access'] != null) {
          ApiClient.instance.setAuthToken(res['access'].toString());
        }
        state = AuthState(
          isAuthenticated: true,
          isLoading: false,
          user: CustomerUserModel(
            id: cust['id']?.toString() ?? 'CUST-${cust['customerId']}',
            name: cust['name']?.toString() ?? AppConstants.demoCustomerName,
            email: cust['email']?.toString() ?? AppConstants.demoCustomerEmail,
            mobile: cust['mobile']?.toString() ?? AppConstants.demoCustomerPhone,
            defaultAddress: cust['address']?.toString() ?? AppConstants.demoDefaultAddress,
            savedAddresses: [
              cust['address']?.toString() ?? AppConstants.demoDefaultAddress,
              'Tech Park Tower 2, Whitefield, Bangalore - 560066 (Office)',
              'No. 18, 4th Cross, Gandhi Nagar, Adyar, Chennai - 600020 (Parents)',
            ],
            memberSince: DateTime.now().subtract(const Duration(days: 340)),
          ),
        );
        if (PushNotificationService.fcmToken != null) {
          PushNotificationService.syncTokenWithBackend(
            PushNotificationService.fcmToken!,
            customerName: cust['name']?.toString() ?? AppConstants.demoCustomerName,
          );
        }
        return;
      }
    } catch (e) {
      debugPrint('[AuthController] demoLogin backend sync error: $e');
    }

    // 2. Offline fallback
    state = AuthState(
      isAuthenticated: true,
      isLoading: false,
      user: CustomerUserModel(
        id: AppConstants.demoCustomerId,
        name: AppConstants.demoCustomerName,
        email: AppConstants.demoCustomerEmail,
        mobile: AppConstants.demoCustomerPhone,
        defaultAddress: AppConstants.demoDefaultAddress,
        savedAddresses: [
          AppConstants.demoDefaultAddress,
          'Tech Park Tower 2, Whitefield, Bangalore - 560066 (Office)',
          'No. 18, 4th Cross, Gandhi Nagar, Adyar, Chennai - 600020 (Parents)',
        ],
        memberSince: DateTime.now().subtract(const Duration(days: 340)),
      ),
    );
  }

  Future<bool> login(String mobile, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    final cleanMobile = mobile.replaceAll(RegExp(r'[\s-]'), '');

    // 1. Authenticate with backend MySQL database
    try {
      final res = await ApiClient.instance.post(ApiEndpoints.customerLogin, {
        'mobile': cleanMobile,
        'password': password,
      });

      if (res != null && res is Map<String, dynamic> && res['customer'] != null) {
        final cust = res['customer'];
        if (res['access'] != null) {
          ApiClient.instance.setAuthToken(res['access'].toString());
        }
        state = AuthState(
          isAuthenticated: true,
          isLoading: false,
          user: CustomerUserModel(
            id: cust['id']?.toString() ?? 'CUST-${cust['customerId']}',
            name: cust['name']?.toString() ?? 'Valued Customer',
            email: cust['email']?.toString() ?? '',
            mobile: cust['mobile']?.toString() ?? cleanMobile,
            defaultAddress: cust['address']?.toString() ?? 'Bangalore',
            savedAddresses: [cust['address']?.toString() ?? 'Bangalore'],
            memberSince: DateTime.now(),
          ),
        );
        if (PushNotificationService.fcmToken != null) {
          PushNotificationService.syncTokenWithBackend(
            PushNotificationService.fcmToken!,
            customerName: cust['name']?.toString() ?? 'Valued Customer',
          );
        }
        return true;
      } else if (res != null && res is Map<String, dynamic> && res['error'] != null) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: res['error'].toString(),
        );
        return false;
      }
    } catch (e) {
      debugPrint('[AuthController] Backend login error: $e');
    }

    // 2. Demo fallback if offline
    if (cleanMobile == AppConstants.demoCustomerPhone && password == AppConstants.demoPassword) {
      demoLogin();
      return true;
    }

    state = state.copyWith(
      isLoading: false,
      errorMessage: 'Invalid mobile or password. Please verify your credentials.',
    );
    return false;
  }

  Future<bool> register({
    required String name,
    required String mobile,
    required String email,
    required String password,
    String? address,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final res = await ApiClient.instance.post(ApiEndpoints.customerRegister, {
        'name': name.trim(),
        'mobile': mobile.trim(),
        'email': email.trim(),
        'password': password,
        'address': address?.trim() ?? '',
      });

      if (res != null && res is Map<String, dynamic> && res['customer'] != null) {
        final cust = res['customer'];
        if (res['access'] != null) {
          ApiClient.instance.setAuthToken(res['access'].toString());
        }
        state = AuthState(
          isAuthenticated: true,
          isLoading: false,
          user: CustomerUserModel(
            id: cust['id']?.toString() ?? 'CUST-${cust['customerId']}',
            name: cust['name']?.toString() ?? name,
            email: cust['email']?.toString() ?? email,
            mobile: cust['mobile']?.toString() ?? mobile,
            defaultAddress: cust['address']?.toString() ?? (address ?? 'Bangalore'),
            savedAddresses: [cust['address']?.toString() ?? (address ?? 'Bangalore')],
            memberSince: DateTime.now(),
          ),
        );
        if (PushNotificationService.fcmToken != null) {
          PushNotificationService.syncTokenWithBackend(
            PushNotificationService.fcmToken!,
            customerName: cust['name']?.toString() ?? name,
          );
        }
        return true;
      } else if (res != null && res is Map<String, dynamic> && res['error'] != null) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: res['error'].toString(),
        );
        return false;
      }
    } catch (e) {
      debugPrint('[AuthController] register error: $e');
    }

    state = state.copyWith(
      isLoading: false,
      errorMessage: 'Registration failed. Please check network connection.',
    );
    return false;
  }

  void updateProfile({required String name, required String email, required String mobile}) {
    if (state.user != null) {
      state = state.copyWith(
        user: state.user!.copyWith(name: name, email: email, mobile: mobile),
      );
    }
  }

  void updateDefaultAddress(String newAddress) {
    if (state.user != null) {
      final updatedSaved = List<String>.from(state.user!.savedAddresses);
      if (!updatedSaved.contains(newAddress)) {
        updatedSaved.insert(0, newAddress);
      }
      state = state.copyWith(
        user: state.user!.copyWith(
          defaultAddress: newAddress,
          savedAddresses: updatedSaved,
        ),
      );
    }
  }

  void addSavedAddress(String address) {
    if (state.user != null) {
      final updatedSaved = List<String>.from(state.user!.savedAddresses);
      if (!updatedSaved.contains(address)) {
        updatedSaved.add(address);
        state = state.copyWith(
          user: state.user!.copyWith(savedAddresses: updatedSaved),
        );
      }
    }
  }

  void logout() {
    state = const AuthState(isAuthenticated: false);
  }
}
