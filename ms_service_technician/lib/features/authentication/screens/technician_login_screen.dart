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

class TechnicianLoginScreen extends ConsumerStatefulWidget {
  const TechnicianLoginScreen({super.key});

  @override
  ConsumerState<TechnicianLoginScreen> createState() => _TechnicianLoginScreenState();
}

class _TechnicianLoginScreenState extends ConsumerState<TechnicianLoginScreen> {
  // Tab: 0 = Sign In, 1 = Sign Up / Set Password
  int _selectedTab = 0;

  // Sign In Form
  final _signInFormKey = GlobalKey<FormState>();
  final _idController = TextEditingController(text: '9845012399');
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _rememberMe = true;

  // Sign Up Form
  final _signUpFormKey = GlobalKey<FormState>();
  final _regNameController = TextEditingController();
  final _regMobileController = TextEditingController();
  final _regEmailController = TextEditingController();
  final _regPasswordController = TextEditingController();
  final _regConfirmController = TextEditingController();
  bool _regObscurePassword = true;
  bool _regConfirmObscure = true;

  @override
  void dispose() {
    _idController.dispose();
    _passwordController.dispose();
    _regNameController.dispose();
    _regMobileController.dispose();
    _regEmailController.dispose();
    _regPasswordController.dispose();
    _regConfirmController.dispose();
    super.dispose();
  }

  void _handleLogin() async {
    if (!_signInFormKey.currentState!.validate()) return;

    final success = await ref.read(authControllerProvider.notifier).login(
          _idController.text.trim(),
          _passwordController.text.trim(),
        );

    if (success && mounted) {
      SnackbarHelper.showSuccess(context, 'Signed in successfully as Field Technician');
      Navigator.pushReplacementNamed(context, RouteNames.home);
    } else if (mounted) {
      final error = ref.read(authControllerProvider).errorMessage ?? 'Login failed. Invalid credentials.';
      SnackbarHelper.showError(context, error);
    }
  }

  void _handleRegister() async {
    if (!_signUpFormKey.currentState!.validate()) return;

    final pwd = _regPasswordController.text.trim();
    final confirm = _regConfirmController.text.trim();
    if (pwd != confirm) {
      SnackbarHelper.showError(context, 'Passwords do not match');
      return;
    }

    final success = await ref.read(authControllerProvider.notifier).register(
          name: _regNameController.text.trim(),
          mobile: _regMobileController.text.trim(),
          email: _regEmailController.text.trim(),
          password: pwd,
        );

    if (success && mounted) {
      SnackbarHelper.showSuccess(
        context,
        'Technician account created with strong password! Logged into Field Portal.',
      );
      Navigator.pushReplacementNamed(context, RouteNames.home);
    } else if (mounted) {
      final error = ref.read(authControllerProvider).errorMessage ?? 'Registration failed';
      SnackbarHelper.showError(context, error);
    }
  }

  void _showSetPasswordDialog() {
    final identController = TextEditingController(text: _idController.text.trim());
    final otpController = TextEditingController();
    final newPwdController = TextEditingController();
    final confirmPwdController = TextEditingController();
    int currentStep = 1; // 1 = Enter Identifier, 2 = Submit OTP, 3 = Create New Password
    bool obscure = true;
    bool obscureConfirm = true;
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
                currentStep == 1 ? Icons.security : (currentStep == 2 ? Icons.pin : Icons.check_circle_outline),
                color: AppColors.primary,
              ),
              const SizedBox(width: AppDimensions.sm),
              Expanded(
                child: Text(
                  currentStep == 1
                      ? 'Set / Reset Password (Step 1/3)'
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
                  // STEP 1: Enter Technician ID / Mobile / Email
                  if (currentStep == 1) ...[
                    const Text(
                      'Enter your Technician ID, Mobile number, or Email to receive a 6-digit OTP:',
                      style: AppTextStyles.bodySmall,
                    ),
                    const SizedBox(height: AppDimensions.base),
                    AppTextField(
                      label: 'Technician ID / Mobile / Email',
                      hint: 'e.g. 9789290690 or email',
                      controller: identController,
                      prefixIcon: Icons.badge_outlined,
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
                          const Icon(Icons.mark_email_read, color: AppColors.primary, size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Verification OTP sent to your registered Gmail address. Enter the 6-digit code below:',
                              style: const TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppDimensions.base),
                    AppTextField(
                      label: '6-Digit Email OTP',
                      hint: 'e.g. 583921',
                      controller: otpController,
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
                                  'identifier': identController.text.trim(),
                                  'purpose': 'PASSWORD_RESET',
                                });
                                if (!context.mounted) return;
                                setDlgState(() {
                                  isLoading = false;
                                  statusMsg = res?['message']?.toString() ?? 'OTP resent to your email.';
                                  otpController.clear();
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
                      hint: 'e.g. Tech#2026',
                      controller: newPwdController,
                      obscureText: obscure,
                      prefixIcon: Icons.lock_outline,
                      suffixIcon: IconButton(
                        icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined, size: 20),
                        onPressed: () => setDlgState(() => obscure = !obscure),
                      ),
                      validator: AppValidators.strongPassword,
                    ),
                    const SizedBox(height: AppDimensions.sm),
                    AppTextField(
                      label: 'Confirm New Password',
                      hint: 'Re-enter your new password',
                      controller: confirmPwdController,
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

            // Step 1 Button: Send Email OTP
            if (currentStep == 1)
              ElevatedButton.icon(
                icon: isLoading
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Icon(Icons.send, size: 16),
                label: Text(isLoading ? 'Sending...' : 'Send Email OTP'),
                onPressed: isLoading
                    ? null
                    : () async {
                        final ident = identController.text.trim();
                        if (ident.isEmpty) {
                          setDlgState(() => statusMsg = 'Please enter Technician ID, Mobile or Email');
                          return;
                        }
                        setDlgState(() {
                          isLoading = true;
                          statusMsg = null;
                        });
                        try {
                          final res = await ApiClient.instance.post(ApiEndpoints.sendOtp, {
                            'identifier': ident,
                            'purpose': 'PASSWORD_RESET',
                          });
                          if (res != null && (res['status'] == 'success' || res['status'] == 'notice')) {
                            setDlgState(() {
                              currentStep = 2; // Move to Step 2
                              isLoading = false;
                              statusMsg = res['message']?.toString() ?? 'OTP sent to your registered email. Please check your inbox.';
                              otpController.clear(); // OTP box remains blank for user to enter from email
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
                            statusMsg = 'Connection error: $e';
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
                        final otp = otpController.text.trim();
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
                            'identifier': identController.text.trim(),
                            'otp': otp,
                            'purpose': 'PASSWORD_RESET',
                          });
                          if (res != null && (res['verified'] == true || res['status'] == 'success')) {
                            setDlgState(() {
                              currentStep = 3; // Move to Step 3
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
                        final pwd = newPwdController.text.trim();
                        final confirm = confirmPwdController.text.trim();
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
                            'identifier': identController.text.trim(),
                            'otp': otpController.text.trim(),
                            'newPassword': pwd,
                          });
                          if (res != null && res['status'] == 'success') {
                            Navigator.pop(ctx);
                            final loginIdent = identController.text.trim();
                            _idController.text = loginIdent;
                            _passwordController.text = pwd;

                            // Automatically log in and open the Field Portal!
                            final loginSuccess = await ref.read(authControllerProvider.notifier).login(
                                  loginIdent,
                                  pwd,
                                );
                            if (loginSuccess && mounted) {
                              SnackbarHelper.showSuccess(context, 'Password updated & saved in database! Welcome to Field Portal.');
                              Navigator.pushReplacementNamed(context, RouteNames.home);
                            } else if (mounted) {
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

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.base,
              vertical: AppDimensions.lg,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Brand Logo & Header
                  Center(
                    child: Container(
                      width: 76,
                      height: 76,
                      padding: const EdgeInsets.all(AppDimensions.md),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: BorderRadius.circular(AppDimensions.radiusXl),
                        boxShadow: [
                          BoxShadow(
                            color: theme.colorScheme.primary.withValues(alpha: 0.25),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.handyman_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Text(
                    AppConstants.appName,
                    style: AppTextStyles.h2.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Field Engineer Duty & Service Portal',
                    style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: AppDimensions.base),

                  // Segmented Switcher: [ Sign In ] | [ Register / Set Password ]
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                      border: Border.all(color: AppColors.border),
                    ),
                    padding: const EdgeInsets.all(4),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => _selectedTab = 0),
                            borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                              decoration: BoxDecoration(
                                color: _selectedTab == 0 ? theme.colorScheme.primary : Colors.transparent,
                                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.login,
                                      size: 16,
                                      color: _selectedTab == 0 ? Colors.white : AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Sign In',
                                      style: TextStyle(
                                        color: _selectedTab == 0 ? Colors.white : AppColors.textSecondary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: InkWell(
                            onTap: () => setState(() => _selectedTab = 1),
                            borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                              decoration: BoxDecoration(
                                color: _selectedTab == 1 ? theme.colorScheme.primary : Colors.transparent,
                                borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.person_add_alt_1,
                                      size: 16,
                                      color: _selectedTab == 1 ? Colors.white : AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      'Sign Up (New Tech)',
                                      style: TextStyle(
                                        color: _selectedTab == 1 ? Colors.white : AppColors.textSecondary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimensions.base),

                  // Auth Card
                  AppCard(
                    padding: const EdgeInsets.all(AppDimensions.lg),
                    hasShadow: true,
                    child: _selectedTab == 0
                        ? _buildSignInForm(theme, authState)
                        : _buildSignUpForm(theme, authState),
                  ),
                  const SizedBox(height: AppDimensions.base),

                  // Dispatch Help Center
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.headset_mic_outlined, size: 16, color: AppColors.textMuted),
                      const SizedBox(width: AppDimensions.xs),
                      Flexible(
                        child: Text(
                          'Admin Dispatch Helpline: +91 98450 12345',
                          style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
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

  Widget _buildSignInForm(ThemeData theme, TechnicianAuthState authState) {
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
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: Icon(
                  Icons.engineering_outlined,
                  color: theme.colorScheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Technician Sign In', style: AppTextStyles.h3),
                    Text(
                      'Enter registered ID/Mobile & strong password',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.base),

          // Technician ID or Phone
          AppTextField(
            label: 'Technician ID / Mobile Number',
            hint: 'e.g. 9845012399 or TECH-4',
            controller: _idController,
            keyboardType: TextInputType.text,
            prefixIcon: Icons.badge_outlined,
            validator: (v) => AppValidators.requiredField(v, 'Technician ID/Phone'),
          ),
          const SizedBox(height: AppDimensions.base),

          // Password
          AppTextField(
            label: 'Strong Password',
            hint: 'Enter your password',
            controller: _passwordController,
            obscureText: _obscurePassword,
            prefixIcon: Icons.lock_outline,
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                color: AppColors.textSecondary,
                size: 20,
              ),
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            ),
            validator: (v) => AppValidators.requiredField(v, 'Password'),
          ),
          const SizedBox(height: AppDimensions.sm),

          // Remember Me & Forgot Password
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: InkWell(
                  onTap: () => setState(() => _rememberMe = !_rememberMe),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: Checkbox(
                          value: _rememberMe,
                          onChanged: (v) => setState(() => _rememberMe = v ?? true),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.xs),
                      Flexible(
                        child: Text(
                          'Remember Me',
                          style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _showSetPasswordDialog,
                    style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero),
                    child: Text(
                      'Set / Reset Password?',
                      style: AppTextStyles.caption.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.lg),

          // Login Button
          AppButton(
            label: 'Sign In to Field Portal',
            icon: Icons.login_rounded,
            isFullWidth: true,
            isLoading: authState.isLoading,
            onPressed: _handleLogin,
          ),
        ],
      ),
    );
  }

  Widget _buildSignUpForm(ThemeData theme, TechnicianAuthState authState) {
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
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                ),
                child: Icon(
                  Icons.person_add_alt_1,
                  color: theme.colorScheme.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: AppDimensions.md),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Technician Registration', style: AppTextStyles.h3),
                    Text('Create account with strong password in MySQL', style: AppTextStyles.caption),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimensions.base),

          // Full Name
          AppTextField(
            label: 'Full Name',
            hint: 'e.g. Suresh Kumar',
            controller: _regNameController,
            prefixIcon: Icons.person_outline,
            validator: (v) => AppValidators.requiredField(v, 'Full Name'),
          ),
          const SizedBox(height: AppDimensions.sm),

          // Mobile Number
          AppTextField(
            label: 'Mobile Number',
            hint: '10-digit mobile number',
            controller: _regMobileController,
            keyboardType: TextInputType.phone,
            prefixIcon: Icons.phone_outlined,
            validator: AppValidators.phone,
          ),
          const SizedBox(height: AppDimensions.sm),

          // Email
          AppTextField(
            label: 'Email (Optional)',
            hint: 'suresh@msservice.in',
            controller: _regEmailController,
            keyboardType: TextInputType.emailAddress,
            prefixIcon: Icons.email_outlined,
          ),
          const SizedBox(height: AppDimensions.sm),

          // Strong Password
          AppTextField(
            label: 'Strong Password',
            hint: 'e.g. Tech@2026',
            controller: _regPasswordController,
            obscureText: _regObscurePassword,
            prefixIcon: Icons.lock_outline,
            suffixIcon: IconButton(
              icon: Icon(
                _regObscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 20,
              ),
              onPressed: () => setState(() => _regObscurePassword = !_regObscurePassword),
            ),
            validator: AppValidators.strongPassword,
          ),
          const SizedBox(height: 6),

          // Password rules checklist box
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(Icons.shield_outlined, size: 14, color: AppColors.primary),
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
          const SizedBox(height: AppDimensions.sm),

          // Confirm Password
          AppTextField(
            label: 'Confirm Password',
            hint: 'Re-enter your strong password',
            controller: _regConfirmController,
            obscureText: _regConfirmObscure,
            prefixIcon: Icons.lock_reset_outlined,
            suffixIcon: IconButton(
              icon: Icon(
                _regConfirmObscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 20,
              ),
              onPressed: () => setState(() => _regConfirmObscure = !_regConfirmObscure),
            ),
            validator: (v) => AppValidators.requiredField(v, 'Confirm Password'),
          ),
          const SizedBox(height: AppDimensions.lg),

          // Register Button
          AppButton(
            label: 'Create Account & Sign In',
            icon: Icons.check_circle_outline,
            isFullWidth: true,
            isLoading: authState.isLoading,
            onPressed: _handleRegister,
          ),
        ],
      ),
    );
  }
}
