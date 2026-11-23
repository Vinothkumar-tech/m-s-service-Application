import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/constants/app_constants.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/theme_controller.dart';
import '../../../app/theme/theme_model.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/validators/app_validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../controllers/auth_controller.dart';

class AdminLoginScreen extends ConsumerStatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  ConsumerState<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends ConsumerState<AdminLoginScreen> {
  // Tab state: 0 = Sign In, 1 = Sign Up / Register
  int _selectedTabIndex = 0;

  // Sign In controllers
  final _signInFormKey = GlobalKey<FormState>();
  final _emailController = TextEditingController(text: 'admin@msservice.in');
  final _passwordController = TextEditingController(text: 'admin123');
  bool _rememberMe = true;
  bool _loginPasswordObscured = true;

  // Sign Up / Register controllers
  final _signUpFormKey = GlobalKey<FormState>();
  final _regNameController = TextEditingController();
  final _regEmailController = TextEditingController();
  final _regMobileController = TextEditingController();
  final _regPasswordController = TextEditingController();
  final _regConfirmPasswordController = TextEditingController();
  String _selectedRole = 'Admin';
  bool _regPasswordObscured = true;
  bool _regConfirmObscured = true;

  // MySQL Connection Status
  Map<String, dynamic>? _dbStatus;
  bool _isCheckingDb = false;

  @override
  void initState() {
    super.initState();
    _checkDbStatus();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _regNameController.dispose();
    _regEmailController.dispose();
    _regMobileController.dispose();
    _regPasswordController.dispose();
    _regConfirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _checkDbStatus() async {
    setState(() => _isCheckingDb = true);
    try {
      final status = await ApiClient.instance.checkConnection();
      if (mounted) {
        setState(() {
          _dbStatus = status;
          _isCheckingDb = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _dbStatus = {'connected': false, 'database': 'Disconnected'};
          _isCheckingDb = false;
        });
      }
    }
  }

  void _handleLogin() async {
    if (!_signInFormKey.currentState!.validate()) return;

    final success = await ref.read(authControllerProvider.notifier).login(
          mobileOrEmail: _emailController.text.trim(),
          password: _passwordController.text.trim(),
        );

    if (success && mounted) {
      SnackbarHelper.showSuccess(context, 'Signed in successfully • Logged to MySQL Database');
      Navigator.of(context).pushReplacementNamed(RouteNames.adminShell);
    } else if (mounted) {
      final error = ref.read(authControllerProvider).errorMessage ?? 'Login failed. Please check credentials or backend status.';
      SnackbarHelper.showError(context, error);
    }
  }

  void _handleRegister() async {
    if (!_signUpFormKey.currentState!.validate()) return;

    final password = _regPasswordController.text.trim();
    final confirm = _regConfirmPasswordController.text.trim();

    if (password != confirm) {
      SnackbarHelper.showError(context, 'Passwords do not match');
      return;
    }

    final success = await ref.read(authControllerProvider.notifier).register(
          name: _regNameController.text.trim(),
          email: _regEmailController.text.trim(),
          mobile: _regMobileController.text.trim(),
          password: password,
          role: _selectedRole,
        );

    if (success && mounted) {
      SnackbarHelper.showSuccess(
        context,
        'Admin account created & saved to MySQL database successfully!',
      );
      Navigator.of(context).pushReplacementNamed(RouteNames.adminShell);
    } else if (mounted) {
      final error = ref.read(authControllerProvider).errorMessage ?? 'Registration failed';
      SnackbarHelper.showError(context, error);
    }
  }

  void _handleDemoLogin() async {
    final success = await ref.read(authControllerProvider.notifier).loginAsAdmin();
    if (success && mounted) {
      SnackbarHelper.showSuccess(context, 'Signed in as Administrator • MySQL Database Session Active');
      Navigator.of(context).pushReplacementNamed(RouteNames.adminShell);
    } else if (mounted) {
      final error = ref.read(authControllerProvider).errorMessage ?? 'Demo Sign-In failed';
      SnackbarHelper.showError(context, error);
    }
  }

  void _showForgotPasswordDialog() {
    final emailCtrl = TextEditingController(text: _emailController.text.trim().isNotEmpty ? _emailController.text.trim() : 'dvinothkumardme@gmail.com');
    final otpCtrl = TextEditingController();
    final newPwdCtrl = TextEditingController();
    final confirmPwdCtrl = TextEditingController();
    int currentStep = 1; // 1 = Enter Email, 2 = Submit OTP, 3 = Create New Password
    bool isLoading = false;
    String? statusMsg;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDlgState) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
          ),
          title: Row(
            children: [
              Icon(
                currentStep == 1 ? Icons.lock_reset : (currentStep == 2 ? Icons.pin : Icons.check_circle_outline),
                color: AppColors.primary,
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: Text(
                  currentStep == 1
                      ? 'Forgot Password (Step 1/3)'
                      : (currentStep == 2 ? 'Submit OTP (Step 2/3)' : 'Create New Password (Step 3/3)'),
                  style: AppTextStyles.h3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // STEP 1: Enter Email
                  if (currentStep == 1) ...[
                    const Text(
                      'Enter your registered Admin email to receive a 6-digit OTP verification code:',
                      style: AppTextStyles.bodyMedium,
                    ),
                    const SizedBox(height: AppDimensions.base),
                    AppTextField(
                      label: 'Admin Email',
                      controller: emailCtrl,
                      hint: 'dvinothkumardme@gmail.com',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),
                  ],

                  // STEP 2: Enter & Submit OTP
                  if (currentStep == 2) ...[
                    Container(
                      padding: const EdgeInsets.all(AppDimensions.sm),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.mark_email_read, color: AppColors.primary, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'OTP has been sent to ${emailCtrl.text.trim()}. Please enter the 6-digit code below:',
                              style: AppTextStyles.caption.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppDimensions.base),
                    AppTextField(
                      label: 'Enter 6-Digit OTP Code',
                      controller: otpCtrl,
                      hint: 'e.g. 583921',
                      prefixIcon: Icons.pin_outlined,
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: AppDimensions.xs),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        icon: const Icon(Icons.refresh, size: 14),
                        label: const Text('Resend OTP', style: TextStyle(fontSize: 12)),
                        onPressed: isLoading
                            ? null
                            : () async {
                                setDlgState(() {
                                  isLoading = true;
                                  statusMsg = 'Resending OTP...';
                                });
                                final res = await ApiClient.instance.post(ApiEndpoints.sendOtp, {
                                  'email': emailCtrl.text.trim(),
                                  'purpose': 'PASSWORD_RESET',
                                });
                                if (!context.mounted) return;
                                setDlgState(() {
                                  isLoading = false;
                                  statusMsg = res?['message']?.toString() ?? 'OTP resent to your email.';
                                  otpCtrl.clear();
                                });
                              },
                      ),
                    ),
                  ],

                  // STEP 3: Create New Password Page
                  if (currentStep == 3) ...[
                    Container(
                      padding: const EdgeInsets.all(AppDimensions.sm),
                      decoration: BoxDecoration(
                        color: AppColors.successLight.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.check_circle, color: AppColors.success, size: 20),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'OTP Verified Successfully! Please create your new strong password.',
                              style: TextStyle(color: AppColors.success, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppDimensions.base),
                    AppTextField(
                      label: 'New Strong Password',
                      controller: newPwdCtrl,
                      hint: 'e.g. Admin@2026',
                      isPassword: true,
                      prefixIcon: Icons.lock_outline,
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    AppTextField(
                      label: 'Confirm New Password',
                      controller: confirmPwdCtrl,
                      hint: 'Re-enter your new password',
                      isPassword: true,
                      prefixIcon: Icons.lock_reset,
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: const Text(
                        'Rules: 8+ characters, uppercase, lowercase, number, special character.',
                        style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
                      ),
                    ),
                  ],

                  // Status Message Banner
                  if (statusMsg != null) ...[
                    const SizedBox(height: AppDimensions.sm),
                    Text(
                      statusMsg!,
                      style: TextStyle(
                        color: statusMsg!.toLowerCase().contains('success') || statusMsg!.toLowerCase().contains('sent')
                            ? AppColors.success
                            : AppColors.error,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            // Cancel button on Step 1, Back button on Step 2 or 3
            TextButton(
              onPressed: isLoading
                  ? null
                  : () {
                      if (currentStep == 1) {
                        Navigator.pop(ctx);
                      } else {
                        setDlgState(() {
                          currentStep--;
                          statusMsg = null;
                        });
                      }
                    },
              child: Text(currentStep == 1 ? 'Cancel' : 'Back'),
            ),

            // STEP 1 BUTTON: Send OTP
            if (currentStep == 1)
              ElevatedButton.icon(
                icon: isLoading
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send, size: 16),
                label: Text(isLoading ? 'Sending OTP...' : 'Send OTP to Email'),
                onPressed: isLoading
                    ? null
                    : () async {
                        final email = emailCtrl.text.trim();
                        if (email.isEmpty || !email.contains('@')) {
                          setDlgState(() => statusMsg = 'Please enter a valid email address');
                          return;
                        }
                        setDlgState(() {
                          isLoading = true;
                          statusMsg = null;
                        });
                        try {
                          final res = await ApiClient.instance.post(ApiEndpoints.sendOtp, {
                            'email': email,
                            'purpose': 'PASSWORD_RESET',
                          });
                          if (res != null && (res['status'] == 'success' || res['status'] == 'notice')) {
                            setDlgState(() {
                              currentStep = 2; // Move to Step 2: Submit OTP box
                              isLoading = false;
                              statusMsg = res['message']?.toString() ?? 'OTP sent to your email. Please check your inbox.';
                              otpCtrl.clear(); // OTP box remains blank for user to enter from email
                            });
                          } else {
                            setDlgState(() {
                              isLoading = false;
                              statusMsg = res?['error']?.toString() ?? 'Failed to send OTP. Please check server.';
                            });
                          }
                        } catch (e) {
                          setDlgState(() {
                            isLoading = false;
                            statusMsg = 'Connection error: $e';
                          });
                        }
                      },
              ),

            // STEP 2 BUTTON: Submit OTP & Next
            if (currentStep == 2)
              ElevatedButton.icon(
                icon: isLoading
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.arrow_forward, size: 16),
                label: Text(isLoading ? 'Verifying...' : 'Next (Verify OTP) ➔'),
                onPressed: isLoading
                    ? null
                    : () async {
                        final otp = otpCtrl.text.trim();
                        if (otp.length < 4) {
                          setDlgState(() => statusMsg = 'Please enter the 6-digit OTP code');
                          return;
                        }
                        setDlgState(() {
                          isLoading = true;
                          statusMsg = null;
                        });
                        try {
                          final res = await ApiClient.instance.post(ApiEndpoints.verifyOtp, {
                            'email': emailCtrl.text.trim(),
                            'otp': otp,
                            'purpose': 'PASSWORD_RESET',
                          });
                          if (res != null && (res['verified'] == true || res['status'] == 'success')) {
                            setDlgState(() {
                              currentStep = 3; // Move to Step 3: Create New Password page!
                              isLoading = false;
                              statusMsg = 'OTP verified! Now create your new password.';
                            });
                          } else {
                            setDlgState(() {
                              isLoading = false;
                              statusMsg = res?['error']?.toString() ?? 'Invalid OTP code. Please check and re-enter.';
                            });
                          }
                        } catch (e) {
                          setDlgState(() {
                            isLoading = false;
                            statusMsg = 'Error: $e';
                          });
                        }
                      },
              ),

            // STEP 3 BUTTON: Save New Password
            if (currentStep == 3)
              ElevatedButton.icon(
                icon: isLoading
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.check_circle, size: 16),
                label: Text(isLoading ? 'Saving...' : 'Save New Password'),
                onPressed: isLoading
                    ? null
                    : () async {
                        final pwd = newPwdCtrl.text.trim();
                        final confirm = confirmPwdCtrl.text.trim();
                        if (pwd.length < 6) {
                          setDlgState(() => statusMsg = 'Password must be at least 6 characters');
                          return;
                        }
                        if (pwd != confirm) {
                          setDlgState(() => statusMsg = 'Passwords do not match');
                          return;
                        }
                        setDlgState(() {
                          isLoading = true;
                          statusMsg = null;
                        });
                        try {
                          final res = await ApiClient.instance.post(ApiEndpoints.resetPasswordOtp, {
                            'email': emailCtrl.text.trim(),
                            'otp': otpCtrl.text.trim(),
                            'newPassword': pwd,
                          });
                          if (res != null && res['status'] == 'success') {
                            Navigator.pop(ctx);
                            final loginEmail = emailCtrl.text.trim();
                            _emailController.text = loginEmail;
                            _passwordController.text = pwd;

                            // Automatically log in and open the app shell!
                            final loginSuccess = await ref.read(authControllerProvider.notifier).login(
                                  mobileOrEmail: loginEmail,
                                  password: pwd,
                                );
                            if (loginSuccess && mounted) {
                              SnackbarHelper.showSuccess(context, 'Password updated & saved in database! Welcome to Admin Portal.');
                              Navigator.of(context).pushReplacementNamed(RouteNames.adminShell);
                            } else if (mounted) {
                              SnackbarHelper.showSuccess(context, 'Password stored in database! Tap Sign In to enter.');
                            }
                          } else {
                            setDlgState(() {
                              isLoading = false;
                              statusMsg = res?['error']?.toString() ?? 'Failed to update password.';
                            });
                          }
                        } catch (e) {
                          setDlgState(() {
                            isLoading = false;
                            statusMsg = 'Connection error: $e';
                          });
                        }
                      },
              ),
          ],
        ),
      ),
    );
  }

  void _showThemeSelectorSheet(BuildContext context, AppThemeOption activeTheme) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusXl)),
        ),
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    Text('App Color Theme', style: AppTextStyles.h3),
                    SizedBox(height: 2),
                    Text('Select professional branding palette', style: AppTextStyles.caption),
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(ctx),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: AppDimensions.sm),
            ...AppThemeOptions.all.map((theme) {
              final isSelected = theme.id == activeTheme.id;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppDimensions.sm),
                child: InkWell(
                  onTap: () {
                    ref.read(themeControllerProvider.notifier).selectTheme(theme);
                    Navigator.pop(ctx);
                  },
                  borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? theme.primaryContainer.withValues(alpha: 0.45) : Colors.white,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      border: Border.all(
                        color: isSelected ? theme.primary : AppColors.border,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: theme.primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(
                            child: Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: theme.secondary,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.md),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                theme.name,
                                style: AppTextStyles.subtitle2.copyWith(
                                  color: isSelected ? theme.primary : AppColors.textPrimary,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                ),
                              ),
                              Text(theme.description, style: AppTextStyles.caption),
                            ],
                          ),
                        ),
                        if (isSelected)
                          Icon(Icons.check_circle, color: theme.primary, size: 22),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: AppDimensions.base),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final currentTheme = ref.watch(themeControllerProvider);
    final isDbConnected = _dbStatus?['connected'] == true;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.xl,
              vertical: AppDimensions.base,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 540),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top Row: App Theme Picker Button & DB Status (Responsive Wrap)
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      // Database Status Pill
                      InkWell(
                        onTap: _checkDbStatus,
                        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: isDbConnected ? const Color(0xFFE8F5E9) : const Color(0xFFFFEBEE),
                            borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                            border: Border.all(
                              color: isDbConnected ? const Color(0xFF4CAF50) : const Color(0xFFE57373),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: isDbConnected ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _isCheckingDb
                                    ? 'Checking MySQL...'
                                    : (isDbConnected ? 'MySQL Connected' : 'MySQL Offline'),
                                style: AppTextStyles.caption.copyWith(
                                  color: isDbConnected ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(
                                Icons.refresh,
                                size: 12,
                                color: isDbConnected ? const Color(0xFF2E7D32) : const Color(0xFFC62828),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Theme Selector
                      InkWell(
                        onTap: () => _showThemeSelectorSheet(context, currentTheme),
                        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                            border: Border.all(color: currentTheme.primary.withValues(alpha: 0.3)),
                            boxShadow: const [
                              BoxShadow(color: Color(0x0A000000), blurRadius: 4, offset: Offset(0, 2)),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: currentTheme.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                currentTheme.name.replaceAll('MS ', ''),
                                style: AppTextStyles.caption.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.palette_outlined, size: 14, color: currentTheme.primary),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.base),

                  // Brand Logo & Title
                  Center(
                    child: Container(
                      width: 88,
                      height: 88,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
                        boxShadow: [
                          BoxShadow(
                            color: currentTheme.primary.withValues(alpha: 0.15),
                            blurRadius: 18,
                            offset: const Offset(0, 6),
                          ),
                        ],
                        border: Border.all(
                          color: currentTheme.primary.withValues(alpha: 0.2),
                          width: 1.5,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                        child: Image.asset(
                          AppConstants.appLogo,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.base),

                  Text(
                    AppConstants.appName,
                    style: AppTextStyles.h1.copyWith(color: currentTheme.primary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  Text(
                    AppConstants.appTagline,
                    style: AppTextStyles.subtitle2,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDimensions.lg),

                  // Segmented Switcher: [ Sign In ] | [ Sign Up / Register ]
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      border: Border.all(color: AppColors.border),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x06000000),
                          blurRadius: 6,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              setState(() => _selectedTabIndex = 0);
                            },
                            borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _selectedTabIndex == 0 ? currentTheme.primary : Colors.transparent,
                                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                                boxShadow: _selectedTabIndex == 0
                                    ? [
                                        BoxShadow(
                                          color: currentTheme.primary.withValues(alpha: 0.3),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.login,
                                    size: 18,
                                    color: _selectedTabIndex == 0 ? Colors.white : AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Sign In',
                                      style: AppTextStyles.subtitle2.copyWith(
                                        color: _selectedTabIndex == 0 ? Colors.white : AppColors.textSecondary,
                                        fontWeight: _selectedTabIndex == 0 ? FontWeight.bold : FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              setState(() => _selectedTabIndex = 1);
                            },
                            borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: _selectedTabIndex == 1 ? currentTheme.primary : Colors.transparent,
                                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                                boxShadow: _selectedTabIndex == 1
                                    ? [
                                        BoxShadow(
                                          color: currentTheme.primary.withValues(alpha: 0.3),
                                          blurRadius: 8,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.person_add_alt_1,
                                    size: 18,
                                    color: _selectedTabIndex == 1 ? Colors.white : AppColors.textSecondary,
                                  ),
                                  const SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Sign Up',
                                      style: AppTextStyles.subtitle2.copyWith(
                                        color: _selectedTabIndex == 1 ? Colors.white : AppColors.textSecondary,
                                        fontWeight: _selectedTabIndex == 1 ? FontWeight.bold : FontWeight.w600,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppDimensions.base),

                  // Main Form Card (Sign In or Sign Up)
                  AppCard(
                    padding: const EdgeInsets.all(AppDimensions.xl),
                    hasShadow: true,
                    child: _selectedTabIndex == 0
                        ? _buildSignInForm(currentTheme, authState)
                        : _buildSignUpForm(currentTheme, authState),
                  ),

                  const SizedBox(height: AppDimensions.base),

                  // Quick Demo Sign-In (available only in Sign-In view)
                  if (_selectedTabIndex == 0) ...[
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: AppDimensions.md),
                        backgroundColor: Colors.white,
                        side: BorderSide(color: currentTheme.primary.withValues(alpha: 0.3)),
                      ),
                      icon: Icon(Icons.flash_on, size: 18, color: currentTheme.primary),
                      label: Text(
                        'One-Tap Demo Admin Sign-In',
                        style: AppTextStyles.button.copyWith(color: currentTheme.primary),
                        overflow: TextOverflow.ellipsis,
                      ),
                      onPressed: authState.isLoading ? null : _handleDemoLogin,
                    ),
                    const SizedBox(height: AppDimensions.md),
                  ],

                  // Footer info
                  Center(
                    child: Text(
                      'MySQL Database Persistence Active • MS Service v${AppConstants.appVersion}',
                      style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Sign In Form Widget
  Widget _buildSignInForm(AppThemeOption currentTheme, AuthState authState) {
    return Form(
      key: _signInFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: currentTheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: Icon(
                  Icons.admin_panel_settings,
                  color: currentTheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Admin Portal', style: AppTextStyles.h3),
                    Text(
                      'Sign in with authorized administrator credentials',
                      style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.lg),

          // Admin ID / Email Input
          AppTextField(
            label: 'Admin ID / Email',
            hint: 'admin@msservice.in',
            controller: _emailController,
            prefixIcon: Icons.person_outline,
            keyboardType: TextInputType.emailAddress,
            validator: (val) => AppValidators.requiredField(val, 'Admin ID / Email'),
          ),
          const SizedBox(height: AppDimensions.base),

          // Password Input with show/hide toggle
          AppTextField(
            label: 'Password',
            hint: 'Enter your password',
            controller: _passwordController,
            prefixIcon: Icons.lock_outline,
            isPassword: _loginPasswordObscured,
            suffixIcon: IconButton(
              icon: Icon(
                _loginPasswordObscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 20,
                color: AppColors.textSecondary,
              ),
              onPressed: () {
                setState(() => _loginPasswordObscured = !_loginPasswordObscured);
              },
            ),
            validator: (val) => AppValidators.requiredField(val, 'Password'),
          ),
          const SizedBox(height: AppDimensions.md),

          // Remember Me & Forgot Password (Responsive Wrap)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 24,
                    width: 24,
                    child: Checkbox(
                      value: _rememberMe,
                      activeColor: currentTheme.primary,
                      onChanged: (val) {
                        setState(() {
                          _rememberMe = val ?? false;
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: AppDimensions.xs + 2),
                  Text(
                    'Remember me',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              InkWell(
                onTap: _showForgotPasswordDialog,
                child: Text(
                  'Forgot Password?',
                  style: AppTextStyles.caption.copyWith(
                    color: currentTheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.xl),

          // Sign In Button
          AppButton(
            label: 'Sign In as Administrator',
            isFullWidth: true,
            isLoading: authState.isLoading,
            icon: Icons.login,
            onPressed: _handleLogin,
          ),
        ],
      ),
    );
  }

  /// Sign Up / Register Form Widget
  Widget _buildSignUpForm(AppThemeOption currentTheme, AuthState authState) {
    return Form(
      key: _signUpFormKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: currentTheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: Icon(
                  Icons.person_add_alt_1,
                  color: currentTheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Admin Registration', style: AppTextStyles.h3),
                    Text(
                      'Register account and persist directly into MySQL database',
                      style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.base),

          // Database notice
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: currentTheme.primaryContainer.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
              border: Border.all(color: currentTheme.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                Icon(Icons.storage, size: 16, color: currentTheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Saves to User_Login & Admin_BasicInfo tables with Audit_Log entry.',
                    style: AppTextStyles.caption.copyWith(
                      color: currentTheme.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.base),

          // Full Name
          AppTextField(
            label: 'Administrator Full Name',
            hint: 'e.g. M. S. Vijayaraghavan',
            controller: _regNameController,
            prefixIcon: Icons.badge_outlined,
            validator: (val) => AppValidators.requiredField(val, 'Administrator Full Name'),
          ),
          const SizedBox(height: AppDimensions.base),

          // Email
          AppTextField(
            label: 'Email Address (Username)',
            hint: 'e.g. admin@msservice.in',
            controller: _regEmailController,
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            validator: (val) => AppValidators.email(val),
          ),
          const SizedBox(height: AppDimensions.base),

          // Mobile Number
          AppTextField(
            label: 'Mobile Number',
            hint: 'e.g. 9845012345',
            controller: _regMobileController,
            prefixIcon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            validator: (val) => AppValidators.mobile(val),
          ),
          const SizedBox(height: AppDimensions.base),

          // Password
          AppTextField(
            label: 'Strong Password',
            hint: 'e.g. Admin@2026',
            controller: _regPasswordController,
            prefixIcon: Icons.lock_outline,
            isPassword: _regPasswordObscured,
            suffixIcon: IconButton(
              icon: Icon(
                _regPasswordObscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 20,
                color: AppColors.textSecondary,
              ),
              onPressed: () {
                setState(() => _regPasswordObscured = !_regPasswordObscured);
              },
            ),
            validator: AppValidators.strongPassword,
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.security, size: 14, color: AppColors.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Requires: 8+ chars, uppercase (A-Z), lowercase (a-z), digit (0-9), special char (!@#\$)',
                    style: AppTextStyles.caption.copyWith(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimensions.base),

          // Confirm Password
          AppTextField(
            label: 'Confirm Password',
            hint: 'Re-enter your password',
            controller: _regConfirmPasswordController,
            prefixIcon: Icons.lock_reset_outlined,
            isPassword: _regConfirmObscured,
            suffixIcon: IconButton(
              icon: Icon(
                _regConfirmObscured ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 20,
                color: AppColors.textSecondary,
              ),
              onPressed: () {
                setState(() => _regConfirmObscured = !_regConfirmObscured);
              },
            ),
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return 'Please confirm your password';
              }
              if (val.trim() != _regPasswordController.text.trim()) {
                return 'Passwords do not match';
              }
              return null;
            },
          ),
          const SizedBox(height: AppDimensions.base),

          // Role selection
          Text('Administrative Role', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Wrap(
            spacing: AppDimensions.sm,
            runSpacing: AppDimensions.xs,
            children: [
              ChoiceChip(
                label: const Text('Administrator'),
                selected: _selectedRole == 'Admin',
                selectedColor: currentTheme.primaryContainer,
                labelStyle: TextStyle(
                  color: _selectedRole == 'Admin' ? currentTheme.primary : AppColors.textPrimary,
                  fontWeight: _selectedRole == 'Admin' ? FontWeight.bold : FontWeight.normal,
                ),
                onSelected: (selected) {
                  if (selected) setState(() => _selectedRole = 'Admin');
                },
              ),
              ChoiceChip(
                label: const Text('Operations Manager'),
                selected: _selectedRole == 'Operations Manager',
                selectedColor: currentTheme.primaryContainer,
                labelStyle: TextStyle(
                  color: _selectedRole == 'Operations Manager' ? currentTheme.primary : AppColors.textPrimary,
                  fontWeight: _selectedRole == 'Operations Manager' ? FontWeight.bold : FontWeight.normal,
                ),
                onSelected: (selected) {
                  if (selected) setState(() => _selectedRole = 'Operations Manager');
                },
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.xl),

          // Submit Button
          AppButton(
            label: 'Create Account & Save to Database',
            isFullWidth: true,
            isLoading: authState.isLoading,
            icon: Icons.person_add_alt_1,
            onPressed: _handleRegister,
          ),
        ],
      ),
    );
  }
}
