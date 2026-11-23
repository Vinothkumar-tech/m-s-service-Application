import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/constants/app_constants.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../authentication/controllers/auth_controller.dart';
import '../../orders/controllers/order_controller.dart';

class CustomerProfileScreen extends ConsumerWidget {
  const CustomerProfileScreen({super.key});

  void _showEditProfileDialog(BuildContext context, WidgetRef ref) {
    final authState = ref.read(authControllerProvider);
    final user = authState.user;

    final nameController = TextEditingController(text: user?.name ?? '');
    final emailController = TextEditingController(text: user?.email ?? '');
    final phoneController = TextEditingController(text: user?.mobile ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        ),
        title: const Text('Edit Profile', style: AppTextStyles.h3),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: phoneController,
              decoration: const InputDecoration(labelText: 'Mobile Number'),
            ),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: 'Email Address'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          AppButton(
            label: 'Save Changes',
            height: 38,
            onPressed: () {
              ref.read(authControllerProvider.notifier).updateProfile(
                    name: nameController.text.trim(),
                    email: emailController.text.trim(),
                    mobile: phoneController.text.trim(),
                  );
              Navigator.pop(ctx);
              SnackbarHelper.showSuccess(context, 'Profile updated successfully.');
            },
          ),
        ],
      ),
    );
  }

  void _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmationDialog.show(
      context,
      title: 'Sign Out?',
      message: 'Are you sure you want to sign out of your MS Service account?',
      confirmLabel: 'Sign Out',
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      ref.read(authControllerProvider.notifier).logout();
      Navigator.pushNamedAndRemoveUntil(context, RouteNames.login, (r) => false);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authControllerProvider);
    final user = authState.user;
    final allOrders = ref.watch(orderControllerProvider);
    final completedCount = allOrders.where((o) => o.status == 'Completed').length;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Account'),
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          children: [
            // User Header Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: AppColors.primary,
                    child: Text(
                      user?.name.substring(0, 1) ?? 'R',
                      style: AppTextStyles.h2.copyWith(color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.base),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user?.name ?? AppConstants.demoCustomerName, style: AppTextStyles.h3),
                        const SizedBox(height: 2),
                        Text(user?.mobile ?? AppConstants.demoCustomerPhone, style: AppTextStyles.bodySmall),
                        Text(user?.email ?? AppConstants.demoCustomerEmail, style: AppTextStyles.caption),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.primaryContainer,
                            borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                          ),
                          child: Text(
                            'ID: ${user?.id ?? AppConstants.demoCustomerId} • Verified Customer',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
                    tooltip: 'Edit Profile',
                    onPressed: () => _showEditProfileDialog(context, ref),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Quick Stats Banner
            Row(
              children: [
                Expanded(
                  child: _buildMetricTile(
                    'Total Bookings',
                    '${allOrders.length}',
                    Icons.inventory_2_outlined,
                    AppColors.primary,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: _buildMetricTile(
                    'Repairs Completed',
                    '$completedCount',
                    Icons.task_alt,
                    AppColors.success,
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: _buildMetricTile(
                    'Active Warranty',
                    '90 Days',
                    Icons.security,
                    const Color(0xFF8B5CF6),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.lg),

            // Menu Section
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildMenuItem(
                    icon: Icons.location_on_outlined,
                    title: 'Saved Addresses',
                    subtitle: '${user?.savedAddresses.length ?? 1} addresses registered',
                    onTap: () => Navigator.pushNamed(context, RouteNames.savedAddresses),
                  ),
                  const Divider(height: 1),
                  _buildMenuItem(
                    icon: Icons.verified_user_outlined,
                    title: 'Warranty & Protection Coverage',
                    subtitle: '90-Day free rework on all repaired appliances',
                    onTap: () => Navigator.pushNamed(context, RouteNames.supportFaq),
                  ),
                  const Divider(height: 1),
                  _buildMenuItem(
                    icon: Icons.help_outline,
                    title: 'Help, FAQ & Support',
                    subtitle: 'Pricing transparency, FAQs, customer rights',
                    onTap: () => Navigator.pushNamed(context, RouteNames.supportFaq),
                  ),
                  const Divider(height: 1),
                  _buildMenuItem(
                    icon: Icons.settings_outlined,
                    title: 'App Settings & Themes',
                    subtitle: 'Appearance, dark mode, notifications',
                    onTap: () => Navigator.pushNamed(context, RouteNames.settings),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Helpline Emergency Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              color: AppColors.secondaryContainer.withValues(alpha: 0.5),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: AppColors.secondary,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.phone_in_talk, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '24/7 Appliance Helpline',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        Text(
                          'Toll Free: 1800-200-8899',
                          style: AppTextStyles.caption.copyWith(color: AppColors.secondary, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.secondary,
                      minimumSize: const Size(60, 32),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    onPressed: () => SnackbarHelper.showInfo(context, 'Connecting to 1800-200-8899...'),
                    child: const Text('Call', style: TextStyle(color: Colors.white, fontSize: 12)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Sign Out Button
            AppButton(
              label: 'Sign Out',
              variant: AppButtonVariant.outline,
              icon: Icons.logout,
              isFullWidth: true,
              onPressed: () => _confirmSignOut(context, ref),
            ),
            const SizedBox(height: AppDimensions.base),

            Text(
              '${AppConstants.appName} v${AppConstants.appVersion}',
              style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
            ),
            const SizedBox(height: AppDimensions.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricTile(String label, String value, IconData icon, Color color) {
    return AppCard(
      padding: const EdgeInsets.all(AppDimensions.sm),
      child: Column(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 4),
          Text(
            value,
            style: AppTextStyles.h4.copyWith(color: color, fontWeight: FontWeight.bold),
          ),
          Text(
            label,
            style: AppTextStyles.caption.copyWith(fontSize: 9.5),
            textAlign: TextAlign.center,
            maxLines: 1,
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: AppTextStyles.label.copyWith(fontSize: 13)),
      subtitle: Text(subtitle, style: AppTextStyles.caption),
      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.textMuted),
      onTap: onTap,
    );
  }
}
