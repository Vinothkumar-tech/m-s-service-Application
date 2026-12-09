import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/constants/app_constants.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/validators/app_validators.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../controllers/auth_controller.dart';

class CustomerLoginScreen extends ConsumerStatefulWidget {
  const CustomerLoginScreen({super.key});

  @override
  ConsumerState<CustomerLoginScreen> createState() => _CustomerLoginScreenState();
}

class _CustomerLoginScreenState extends ConsumerState<CustomerLoginScreen> {
  final _loginFormKey = GlobalKey<FormState>();
  final _registerFormKey = GlobalKey<FormState>();

  bool _isSignUp = false;

  // Login controllers
  final _loginMobileCtrl = TextEditingController(text: AppConstants.demoCustomerPhone);
  final _loginPasswordCtrl = TextEditingController(text: AppConstants.demoPassword);
  bool _obscureLoginPassword = true;

  // Register controllers
  final _regNameCtrl = TextEditingController();
  final _regMobileCtrl = TextEditingController();
  final _regEmailCtrl = TextEditingController();
  final _regPasswordCtrl = TextEditingController();
  final _regAddressCtrl = TextEditingController();
  bool _obscureRegPassword = true;

  @override
  void dispose() {
    _loginMobileCtrl.dispose();
    _loginPasswordCtrl.dispose();
    _regNameCtrl.dispose();
    _regMobileCtrl.dispose();
    _regEmailCtrl.dispose();
    _regPasswordCtrl.dispose();
    _regAddressCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    if (!_loginFormKey.currentState!.validate()) return;

    final success = await ref.read(authControllerProvider.notifier).login(
          _loginMobileCtrl.text.trim(),
          _loginPasswordCtrl.text.trim(),
        );

    if (mounted) {
      if (success) {
        SnackbarHelper.showSuccess(context, 'Login successful! Welcome back.');
        Navigator.pushReplacementNamed(context, RouteNames.shell);
      } else {
        final err = ref.read(authControllerProvider).errorMessage ?? 'Login failed. Invalid credentials.';
        SnackbarHelper.showError(context, err);
      }
    }
  }

  Future<void> _handleRegister() async {
    if (!_registerFormKey.currentState!.validate()) return;

    final success = await ref.read(authControllerProvider.notifier).register(
          name: _regNameCtrl.text.trim(),
          mobile: _regMobileCtrl.text.trim(),
          email: _regEmailCtrl.text.trim(),
          password: _regPasswordCtrl.text.trim(),
          address: _regAddressCtrl.text.trim(),
        );

    if (mounted) {
      if (success) {
        SnackbarHelper.showSuccess(context, 'Account created successfully! Welcome to M.S. Service.');
        Navigator.pushReplacementNamed(context, RouteNames.shell);
      } else {
        final err = ref.read(authControllerProvider).errorMessage ?? 'Registration failed. Try again.';
        SnackbarHelper.showError(context, err);
      }
    }
  }

  Future<void> _handleDemoSignIn() async {
    _loginMobileCtrl.text = AppConstants.demoCustomerPhone;
    _loginPasswordCtrl.text = AppConstants.demoPassword;
    await ref.read(authControllerProvider.notifier).demoLogin();
    if (mounted) {
      Navigator.pushReplacementNamed(context, RouteNames.shell);
    }
  }

  void _showForgotPasswordDialog() {
    final identCtrl = TextEditingController(text: _loginMobileCtrl.text.trim());
    final otpCtrl = TextEditingController();
    final newPwdCtrl = TextEditingController();
    final confirmPwdCtrl = TextEditingController();
    int currentStep = 1; // 1 = Enter Identifier, 2 = Submit OTP, 3 = New Password
    bool isLoading = false;
    bool obscurePwd = true;
    bool obscureConfirm = true;
    String? statusMsg;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (dialogCtx, setDlgState) => AlertDialog(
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
                  style: AppTextStyles.h4,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          content: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // STEP 1: Enter Mobile or Email
                  if (currentStep == 1) ...[
                    const Text(
                      'Enter your registered Customer Mobile or Email address to receive a 6-digit OTP code:',
                      style: AppTextStyles.bodySmall,
                    ),
                    const SizedBox(height: AppDimensions.base),
                    AppTextField(
                      label: 'Mobile Number or Email',
                      controller: identCtrl,
                      hint: 'e.g. 9840123456 or email',
                      prefixIcon: Icons.person_outline,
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
                      child: const Row(
                        children: [
                          Icon(Icons.mark_email_read, color: AppColors.primary, size: 20),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Verification code sent to your registered Gmail address. Please enter the 6-digit code below:',
                              style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppDimensions.base),
                    AppTextField(
                      label: '6-Digit OTP Code',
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
                                  'identifier': identCtrl.text.trim(),
                                  'purpose': 'PASSWORD_RESET',
                                });
                                if (!mounted) return;
                                setDlgState(() {
                                  isLoading = false;
                                  statusMsg = res?['message']?.toString() ?? 'OTP resent to your email.';
                                  otpCtrl.clear();
                                });
                              },
                      ),
                    ),
                  ],

                  // STEP 3: Create New Password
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
                      hint: 'e.g. Cust#2026',
                      obscureText: obscurePwd,
                      prefixIcon: Icons.lock_outline,
                      suffixIcon: IconButton(
                        icon: Icon(obscurePwd ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                        onPressed: () => setDlgState(() => obscurePwd = !obscurePwd),
                      ),
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    AppTextField(
                      label: 'Confirm New Password',
                      controller: confirmPwdCtrl,
                      hint: 'Re-enter your new password',
                      obscureText: obscureConfirm,
                      prefixIcon: Icons.lock_reset,
                      suffixIcon: IconButton(
                        icon: Icon(obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                        onPressed: () => setDlgState(() => obscureConfirm = !obscureConfirm),
                      ),
                    ),
                  ],

                  if (statusMsg != null) ...[
                    const SizedBox(height: AppDimensions.sm),
                    Text(
                      statusMsg!,
                      style: TextStyle(
                        color: statusMsg!.toLowerCase().contains('success') || statusMsg!.toLowerCase().contains('sent')
                            ? AppColors.success
                            : AppColors.error,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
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

            // Step 1 Button: Send OTP
            if (currentStep == 1)
              ElevatedButton.icon(
                icon: isLoading
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send, size: 16),
                label: Text(isLoading ? 'Sending...' : 'Send OTP to Email'),
                onPressed: isLoading
                    ? null
                    : () async {
                        final id = identCtrl.text.trim();
                        if (id.isEmpty) {
                          setDlgState(() => statusMsg = 'Please enter mobile number or email');
                          return;
                        }
                        setDlgState(() {
                          isLoading = true;
                          statusMsg = null;
                        });
                        try {
                          final res = await ApiClient.instance.post(ApiEndpoints.sendOtp, {
                            'identifier': id,
                            'purpose': 'PASSWORD_RESET',
                          });
                          if (res != null && (res['status'] == 'success' || res['status'] == 'notice')) {
                            setDlgState(() {
                              currentStep = 2; // Move to Step 2
                              isLoading = false;
                              statusMsg = res['message']?.toString() ?? 'OTP sent to your registered email. Please check your inbox.';
                              otpCtrl.clear(); // OTP box remains blank for user to enter from email
                            });
                          } else {
                            setDlgState(() {
                              isLoading = false;
                              statusMsg = res?['error']?.toString() ?? 'Could not send OTP.';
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

            // Step 2 Button: Next (Verify OTP)
            if (currentStep == 2)
              ElevatedButton.icon(
                icon: isLoading
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.arrow_forward, size: 16),
                label: Text(isLoading ? 'Verifying...' : 'Next ➔'),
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
                            'identifier': identCtrl.text.trim(),
                            'otp': otp,
                            'purpose': 'PASSWORD_RESET',
                          });
                          if (res != null && (res['verified'] == true || res['status'] == 'success')) {
                            setDlgState(() {
                              currentStep = 3; // Move to Step 3: New Password!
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

            // Step 3 Button: Save New Password
            if (currentStep == 3)
              ElevatedButton.icon(
                icon: isLoading
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.check, size: 16),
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
                            'identifier': identCtrl.text.trim(),
                            'otp': otpCtrl.text.trim(),
                            'newPassword': pwd,
                          });
                          if (res != null && res['status'] == 'success') {
                            if (ctx.mounted) Navigator.pop(ctx);
                            final loginIdent = identCtrl.text.trim();
                            _loginMobileCtrl.text = loginIdent;
                            _loginPasswordCtrl.text = pwd;

                            // Automatically log in and open the Customer App!
                            final loginSuccess = await ref.read(authControllerProvider.notifier).login(
                                  loginIdent,
                                  pwd,
                                );
                            if (!mounted) return;
                            if (loginSuccess) {
                              SnackbarHelper.showSuccess(context, 'Password updated & saved in database! Welcome back.');
                              Navigator.pushReplacementNamed(context, RouteNames.shell);
                            } else {
                              SnackbarHelper.showSuccess(context, 'Password stored in database! Tap Sign In to enter.');
                            }
                          } else {
                            setDlgState(() {
                              isLoading = false;
                              statusMsg = res?['error']?.toString() ?? 'Failed to reset password.';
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
          ],
        ),
      ),
    );
  }

  Widget _buildPasswordRequirements() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.security, size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                'Strong Password Requirements:',
                style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _buildCheckItem('At least 8 characters long'),
          _buildCheckItem('At least 1 uppercase letter (A-Z)'),
          _buildCheckItem('At least 1 lowercase letter (a-z)'),
          _buildCheckItem('At least 1 numeric digit (0-9)'),
          _buildCheckItem('At least 1 special character (!@#\$%^&*)'),
        ],
      ),
    );
  }

  Widget _buildCheckItem(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          const Icon(Icons.check_circle_outline, size: 14, color: AppColors.success),
          const SizedBox(width: 6),
          Expanded(
            child: Text(text, style: AppTextStyles.caption),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.xl),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // App Branding Header
                  Center(
                    child: Container(
                      width: 76,
                      height: 76,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            blurRadius: 16,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(AppDimensions.md),
                      child: Image.asset(
                        'assets/images/logo.png',
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.home_repair_service,
                          size: 40,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.base),

                  Text(
                    AppConstants.appName,
                    style: AppTextStyles.h1.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDimensions.xs),
                  Text(
                    'Customer Service & Repair Portal',
                    style: AppTextStyles.subtitle1.copyWith(fontWeight: FontWeight.w600),
                    textAlign: TextAlign.center,
                  ),
                  Text(
                    AppConstants.appTagline,
                    style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDimensions.lg),

                  // Segmented Switcher (Sign In vs Register)
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceVariant,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => _isSignUp = false),
                            borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                              decoration: BoxDecoration(
                                color: !_isSignUp ? Colors.white : Colors.transparent,
                                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                                boxShadow: !_isSignUp
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.05),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Sign In',
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.subtitle2.copyWith(
                                    fontWeight: !_isSignUp ? FontWeight.bold : FontWeight.normal,
                                    color: !_isSignUp ? AppColors.primary : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => _isSignUp = true),
                            borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                              decoration: BoxDecoration(
                                color: _isSignUp ? Colors.white : Colors.transparent,
                                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                                boxShadow: _isSignUp
                                    ? [
                                        BoxShadow(
                                          color: Colors.black.withValues(alpha: 0.05),
                                          blurRadius: 4,
                                          offset: const Offset(0, 2),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  'Register (New User)',
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.subtitle2.copyWith(
                                    fontWeight: _isSignUp ? FontWeight.bold : FontWeight.normal,
                                    color: _isSignUp ? AppColors.primary : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimensions.base),

                  // Form Card
                  AppCard(
                    padding: const EdgeInsets.all(AppDimensions.xl),
                    child: !_isSignUp
                        ? Form(
                            key: _loginFormKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text('Sign In to Your Account', style: AppTextStyles.h3),
                                const SizedBox(height: 4),
                                const Text(
                                  'Enter registered mobile & strong password to access portal.',
                                  style: AppTextStyles.caption,
                                ),
                                const SizedBox(height: AppDimensions.lg),

                                AppTextField(
                                  label: 'Mobile Number',
                                  hint: '10-digit mobile number',
                                  controller: _loginMobileCtrl,
                                  keyboardType: TextInputType.phone,
                                  prefixIcon: Icons.phone_android,
                                  validator: AppValidators.mobile,
                                ),
                                const SizedBox(height: AppDimensions.base),

                                AppTextField(
                                  label: 'Strong Password',
                                  hint: '••••••••',
                                  controller: _loginPasswordCtrl,
                                  obscureText: _obscureLoginPassword,
                                  prefixIcon: Icons.lock_outline,
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscureLoginPassword ? Icons.visibility_off : Icons.visibility,
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        setState(() => _obscureLoginPassword = !_obscureLoginPassword),
                                  ),
                                  validator: AppValidators.strongPassword,
                                ),
                                const SizedBox(height: AppDimensions.xs),

                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: _showForgotPasswordDialog,
                                    style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero),
                                    child: const FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'Forgot Password? (Reset with OTP)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                        maxLines: 1,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppDimensions.sm),

                                _buildPasswordRequirements(),
                                const SizedBox(height: AppDimensions.lg),

                                AppButton(
                                  label: 'Sign In',
                                  isLoading: authState.isLoading,
                                  isFullWidth: true,
                                  onPressed: _handleLogin,
                                ),
                                const SizedBox(height: AppDimensions.md),

                                AppButton(
                                  label: '1-Tap Demo Sign-In (Rajesh Sharma)',
                                  variant: AppButtonVariant.outline,
                                  icon: Icons.person_pin,
                                  isFullWidth: true,
                                  onPressed: _handleDemoSignIn,
                                ),
                              ],
                            ),
                          )
                        : Form(
                            key: _registerFormKey,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text('Create Customer Account', style: AppTextStyles.h3),
                                const SizedBox(height: 4),
                                const Text(
                                  'Set up your customer profile with a strong password.',
                                  style: AppTextStyles.caption,
                                ),
                                const SizedBox(height: AppDimensions.lg),

                                AppTextField(
                                  label: 'Full Name',
                                  hint: 'e.g. Ramesh Kumar',
                                  controller: _regNameCtrl,
                                  prefixIcon: Icons.person_outline,
                                  validator: (v) => AppValidators.requiredField(v, 'Full Name'),
                                ),
                                const SizedBox(height: AppDimensions.base),

                                AppTextField(
                                  label: 'Mobile Number',
                                  hint: '10-digit mobile number',
                                  controller: _regMobileCtrl,
                                  keyboardType: TextInputType.phone,
                                  prefixIcon: Icons.phone_android,
                                  validator: AppValidators.mobile,
                                ),
                                const SizedBox(height: AppDimensions.base),

                                AppTextField(
                                  label: 'Email Address',
                                  hint: 'name@example.com',
                                  controller: _regEmailCtrl,
                                  keyboardType: TextInputType.emailAddress,
                                  prefixIcon: Icons.email_outlined,
                                  validator: AppValidators.email,
                                ),
                                const SizedBox(height: AppDimensions.base),

                                AppTextField(
                                  label: 'Service Address',
                                  hint: 'Flat, Street, Area, City',
                                  controller: _regAddressCtrl,
                                  prefixIcon: Icons.location_on_outlined,
                                  validator: (v) => AppValidators.requiredField(v, 'Address'),
                                ),
                                const SizedBox(height: AppDimensions.base),

                                AppTextField(
                                  label: 'Set Strong Password',
                                  hint: 'Min 8 chars with symbols & numbers',
                                  controller: _regPasswordCtrl,
                                  obscureText: _obscureRegPassword,
                                  prefixIcon: Icons.lock_outline,
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _obscureRegPassword ? Icons.visibility_off : Icons.visibility,
                                      size: 20,
                                    ),
                                    onPressed: () =>
                                        setState(() => _obscureRegPassword = !_obscureRegPassword),
                                  ),
                                  validator: AppValidators.strongPassword,
                                ),
                                const SizedBox(height: AppDimensions.xs),

                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: _showForgotPasswordDialog,
                                    style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero),
                                    child: const FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        'Forgot Password? (Reset with OTP)',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                        maxLines: 1,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: AppDimensions.sm),

                                _buildPasswordRequirements(),
                                const SizedBox(height: AppDimensions.lg),

                                AppButton(
                                  label: 'Create Account & Sign In',
                                  isLoading: authState.isLoading,
                                  isFullWidth: true,
                                  onPressed: _handleRegister,
                                ),
                              ],
                            ),
                          ),
                  ),
                  const SizedBox(height: AppDimensions.lg),

                  // Trust Badges
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.verified_user_outlined, size: 16, color: AppColors.secondary),
                      const SizedBox(width: 4),
                      Text('90-Day Warranty', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(width: 16),
                      const Icon(Icons.shield_outlined, size: 16, color: AppColors.primary),
                      const SizedBox(width: 4),
                      Text('Verified Specialists', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
