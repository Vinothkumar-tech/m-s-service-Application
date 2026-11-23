import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/constants/app_constants.dart';
import '../../../app/constants/app_enums.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/services/push_notification_service.dart';
import '../models/technician_user_model.dart';

class TechnicianAuthState {
  final TechnicianUserModel? technician;
  final bool isAuthenticated;
  final bool isLoading;
  final String? errorMessage;

  const TechnicianAuthState({
    this.technician,
    this.isAuthenticated = false,
    this.isLoading = false,
    this.errorMessage,
  });

  TechnicianAuthState copyWith({
    TechnicianUserModel? technician,
    bool? isAuthenticated,
    bool? isLoading,
    String? errorMessage,
  }) {
    return TechnicianAuthState(
      technician: technician ?? this.technician,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: errorMessage,
    );
  }
}

final authControllerProvider =
    StateNotifierProvider<TechnicianAuthController, TechnicianAuthState>((ref) {
  return TechnicianAuthController();
});

class TechnicianAuthController extends StateNotifier<TechnicianAuthState> {
  TechnicianAuthController() : super(const TechnicianAuthState());

  static final TechnicianUserModel demoTechnician = TechnicianUserModel(
    id: AppConstants.demoTechnicianId,
    name: AppConstants.demoTechnicianName,
    email: AppConstants.demoTechnicianEmail,
    mobile: AppConstants.demoTechnicianPhone,
    role: AppConstants.demoTechnicianRole,
    address: '14, Anna Main Rd, KK Nagar, Chennai - 600078',
    qualification: 'Diploma in Refrigeration & Air Conditioning (RAC)',
    experienceYears: 6,
    rating: 4.9,
    completedJobs: 342,
    activeJobs: 3,
    dutyStatus: DutyStatus.onDuty,
    joinedDate: '12 Jan 2021',
    avatarUrl: 'https://images.unsplash.com/photo-1540569014015-19a7be504e3a?w=150',
  );

  Future<bool> login(String technicianIdOrPhone, String password) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    if (technicianIdOrPhone.trim().isEmpty || password.trim().isEmpty) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Please enter Technician ID/Phone and password',
      );
      return false;
    }

    if (password.length < 4) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Password must be at least 4 characters',
      );
      return false;
    }

    try {
      // 1. Try real backend login
      final res = await ApiClient.instance.post(ApiEndpoints.login, {
        'technicianIdOrPhone': technicianIdOrPhone.trim(),
        'password': password.trim(),
      });

      if (res != null && res is Map<String, dynamic> && res.containsKey('technician')) {
        if (res.containsKey('token')) {
          ApiClient.instance.setAuthToken(res['token'].toString());
        }
        final user = TechnicianUserModel.fromJson(res['technician'] as Map<String, dynamic>);
        state = state.copyWith(
          technician: user,
          isAuthenticated: true,
          isLoading: false,
        );
        if (PushNotificationService.fcmToken != null) {
          PushNotificationService.syncTokenWithBackend(
            PushNotificationService.fcmToken!,
            technicianName: user.name,
          );
        }
        return true;
      } else if (res != null && res is Map<String, dynamic> && res.containsKey('error')) {
        state = state.copyWith(
          isLoading: false,
          isAuthenticated: false,
          errorMessage: res['error'].toString(),
        );
        return false;
      } else if (res == null) {
        state = state.copyWith(
          isLoading: false,
          isAuthenticated: false,
          errorMessage: 'Could not connect to backend server at ${ApiEndpoints.baseUrl}. Please ensure Django backend is running.',
        );
        return false;
      }
    } catch (e) {
      debugPrint('[AuthController] Backend login attempt: $e');
      state = state.copyWith(
        isLoading: false,
        isAuthenticated: false,
        errorMessage: 'Cannot connect to backend server at ${ApiEndpoints.baseUrl}. Please ensure Django backend is running.',
      );
      return false;
    }

    state = state.copyWith(
      isLoading: false,
      isAuthenticated: false,
      errorMessage: 'Invalid credentials. Please enter a valid Technician ID/Phone and strong password.',
    );
    return false;
  }

  Future<bool> register({
    required String name,
    required String mobile,
    required String email,
    required String password,
    String qualification = 'Appliance Service Specialist',
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final res = await ApiClient.instance.post(ApiEndpoints.register, {
        'name': name,
        'mobile': mobile,
        'email': email,
        'password': password,
        'qualification': qualification,
      });

      if (res != null && res is Map<String, dynamic> && res.containsKey('technician')) {
        if (res.containsKey('token')) {
          ApiClient.instance.setAuthToken(res['token'].toString());
        }
        final user = TechnicianUserModel.fromJson(res['technician'] as Map<String, dynamic>);
        state = state.copyWith(
          technician: user,
          isAuthenticated: true,
          isLoading: false,
          errorMessage: null,
        );
        if (PushNotificationService.fcmToken != null) {
          PushNotificationService.syncTokenWithBackend(
            PushNotificationService.fcmToken!,
            technicianName: user.name,
          );
        }
        return true;
      } else if (res != null && res is Map<String, dynamic> && res.containsKey('error')) {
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
      errorMessage: 'Failed to create technician account. Please check server connection.',
    );
    return false;
  }

  Future<bool> setStrongPassword({
    required String technicianIdOrPhone,
    required String newPassword,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final res = await ApiClient.instance.post(ApiEndpoints.setPassword, {
        'technicianIdOrPhone': technicianIdOrPhone,
        'newPassword': newPassword,
      });

      if (res != null && res is Map<String, dynamic> && res['status'] == 'success') {
        state = state.copyWith(isLoading: false, errorMessage: null);
        return true;
      } else if (res != null && res is Map<String, dynamic> && res.containsKey('error')) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: res['error'].toString(),
        );
        return false;
      }
    } catch (e) {
      debugPrint('[AuthController] setStrongPassword error: $e');
    }

    state = state.copyWith(
      isLoading: false,
      errorMessage: 'Failed to update password. Please check your credentials.',
    );
    return false;
  }

  void loginAsDemo() {
    state = state.copyWith(
      technician: demoTechnician,
      isAuthenticated: true,
      isLoading: false,
      errorMessage: null,
    );
    if (PushNotificationService.fcmToken != null) {
      PushNotificationService.syncTokenWithBackend(
        PushNotificationService.fcmToken!,
        technicianName: demoTechnician.name,
      );
    }
  }

  Future<void> updateDutyStatus(DutyStatus status) async {
    if (state.technician != null) {
      state = state.copyWith(
        technician: state.technician!.copyWith(dutyStatus: status),
      );

      try {
        await ApiClient.instance.patch(ApiEndpoints.dutyStatus, {
          'dutyStatus': status.name,
        });
      } catch (e) {
        debugPrint('[AuthController] updateDutyStatus error: $e');
      }
    }
  }

  Future<void> updateProfile({
    required String name,
    required String mobile,
    required String address,
  }) async {
    if (state.technician != null) {
      state = state.copyWith(
        technician: state.technician!.copyWith(
          name: name,
          mobile: mobile,
          address: address,
        ),
      );

      try {
        await ApiClient.instance.patch(ApiEndpoints.profile, {
          'name': name,
          'mobile': mobile,
          'address': address,
        });
      } catch (e) {
        debugPrint('[AuthController] updateProfile error: $e');
      }
    }
  }

  void logout() {
    ApiClient.instance.clearAuthToken();
    state = const TechnicianAuthState();
  }
}
