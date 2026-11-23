import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../authentication/controllers/auth_controller.dart';

class AdminProfileScreen extends ConsumerStatefulWidget {
  const AdminProfileScreen({super.key});

  @override
  ConsumerState<AdminProfileScreen> createState() => _AdminProfileScreenState();
}

class _AdminProfileScreenState extends ConsumerState<AdminProfileScreen> {
  void _showEditProfileDialog() {
    final user = ref.read(authControllerProvider).user;
    final nameController = TextEditingController(text: user?.name);
    final emailController = TextEditingController(text: user?.email);
    final mobileController = TextEditingController(text: user?.mobile);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        ),
        title: const Text('Edit Admin Profile', style: AppTextStyles.h3),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(label: 'Full Name', controller: nameController),
            const SizedBox(height: AppDimensions.sm),
            AppTextField(label: 'Email', controller: emailController),
            const SizedBox(height: AppDimensions.sm),
            AppTextField(label: 'Mobile', controller: mobileController),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final newName = nameController.text.trim();
              final newEmail = emailController.text.trim();
              final newMobile = mobileController.text.trim();
              Navigator.pop(ctx);
              final success = await ref.read(authControllerProvider.notifier).updateProfile(
                    name: newName,
                    email: newEmail,
                    mobile: newMobile,
                  );
              if (mounted) {
                if (success) {
                  SnackbarHelper.showSuccess(context, 'Admin profile updated in MySQL database!');
                } else {
                  SnackbarHelper.showSuccess(context, 'Admin profile updated locally');
                }
              }
            },
            child: const Text('Save Changes'),
          ),
        ],
      ),
    );
  }

  void _showChangePasswordDialog() {
    final curController = TextEditingController();
    final newController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        ),
        title: const Text('Change Password', style: AppTextStyles.h3),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppTextField(label: 'Current Password', controller: curController, isPassword: true),
            const SizedBox(height: AppDimensions.sm),
            AppTextField(label: 'New Password', controller: newController, isPassword: true),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              final cur = curController.text.trim();
              final next = newController.text.trim();
              if (next.length < 4) {
                SnackbarHelper.showError(context, 'New password must be at least 4 characters');
                return;
              }
              Navigator.pop(ctx);
              final success = await ref.read(authControllerProvider.notifier).changePassword(
                    currentPassword: cur,
                    newPassword: next,
                  );
              if (mounted) {
                if (success) {
                  SnackbarHelper.showSuccess(context, 'Password updated in database User_Login successfully!');
                } else {
                  SnackbarHelper.showError(context, 'Failed to update password');
                }
              }
            },
            child: const Text('Update Password'),
          ),
        ],
      ),
    );
  }

  void _handleLogout() async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Sign Out',
      message: 'Are you sure you want to sign out from the Admin Portal?',
      confirmLabel: 'Sign Out',
      confirmColor: AppColors.error,
    );

    if (confirmed == true && mounted) {
      ref.read(authControllerProvider.notifier).logout();
      Navigator.of(context).pushNamedAndRemoveUntil(RouteNames.login, (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final user = authState.user;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Admin Profile'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Avatar & Name Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.xl),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: theme.colorScheme.primary,
                    child: Text(
                      user?.name.substring(0, 1).toUpperCase() ?? 'A',
                      style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.md),
                  Text(user?.name ?? 'Administrator', style: AppTextStyles.h2),
                  const SizedBox(height: 2),
                  Text(
                    user?.role ?? 'Owner / Managing Director',
                    style: AppTextStyles.subtitle2.copyWith(color: theme.colorScheme.primary),
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.successLight,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                    ),
                    child: const Text(
                      'Super Admin Permissions',
                      style: TextStyle(color: AppColors.success, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Profile Details Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Personal Information', style: AppTextStyles.h4),
                      TextButton.icon(
                        icon: const Icon(Icons.edit, size: 16),
                        label: const Text('Edit'),
                        onPressed: _showEditProfileDialog,
                      ),
                    ],
                  ),
                  const Divider(height: AppDimensions.sm),
                  _buildProfileRow(Icons.badge_outlined, 'Admin ID', user?.id ?? 'ADM-001'),
                  _buildProfileRow(Icons.email_outlined, 'Email Address', user?.email ?? 'admin@msservice.in'),
                  _buildProfileRow(Icons.phone_outlined, 'Mobile Number', user?.mobile ?? '9845012345'),
                  _buildProfileRow(Icons.security, 'Role Level', user?.role ?? 'Managing Director'),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Security & Passwords Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Security Settings', style: AppTextStyles.h4),
                  const Divider(height: AppDimensions.sm),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.lock_outline),
                    title: const Text('Change Password', style: AppTextStyles.bodyMedium),
                    subtitle: const Text('Update your administrative login password', style: AppTextStyles.caption),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _showChangePasswordDialog,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            AppButton(
              label: 'Sign Out from Admin App',
              type: AppButtonType.danger,
              icon: Icons.logout,
              isFullWidth: true,
              onPressed: _handleLogout,
            ),
            const SizedBox(height: AppDimensions.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: AppColors.textMuted),
          const SizedBox(width: AppDimensions.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: AppTextStyles.caption),
              Text(value, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
        ],
      ),
    );
  }
}
