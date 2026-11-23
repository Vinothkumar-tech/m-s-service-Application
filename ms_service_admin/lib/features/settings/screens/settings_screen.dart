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
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../authentication/controllers/auth_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  void _showThemeSelector(BuildContext context, WidgetRef ref, AppThemeOption current) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusXl)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(AppDimensions.lg),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Select Admin Color Theme', style: AppTextStyles.h3),
            const Divider(height: AppDimensions.base),
            ...AppThemeOptions.all.map((t) {
              final isSel = t.id == current.id;
              return ListTile(
                leading: CircleAvatar(backgroundColor: t.primary, radius: 14),
                title: Text(t.name, style: AppTextStyles.bodyMedium),
                subtitle: Text(t.description, style: AppTextStyles.caption),
                trailing: isSel ? const Icon(Icons.check, color: AppColors.success) : null,
                onTap: () {
                  ref.read(themeControllerProvider.notifier).selectTheme(t);
                  Navigator.pop(ctx);
                  SnackbarHelper.showSuccess(context, 'Theme changed to ${t.name}');
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  void _handleLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Sign Out',
      message: 'Are you sure you want to sign out from the Admin Portal?',
      confirmLabel: 'Sign Out',
      confirmColor: AppColors.error,
    );

    if (confirmed == true && context.mounted) {
      ref.read(authControllerProvider.notifier).logout();
      Navigator.of(context).pushNamedAndRemoveUntil(RouteNames.login, (route) => false);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final currentTheme = ref.watch(themeControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Admin Settings'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Admin Profile summary
            AppCard(
              onTap: () => Navigator.pushNamed(context, RouteNames.adminProfile),
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 26,
                    backgroundColor: currentTheme.primary,
                    child: Text(
                      user?.name.substring(0, 1).toUpperCase() ?? 'A',
                      style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: AppDimensions.base),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(user?.name ?? 'Administrator', style: AppTextStyles.h4),
                        Text(user?.email ?? 'admin@msservice.in', style: AppTextStyles.caption),
                        Text(user?.role ?? 'Owner / Managing Director', style: AppTextStyles.caption.copyWith(color: currentTheme.primary)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.textMuted),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Section 1: Business & Operations
            _buildSectionTitle('BUSINESS & OPERATIONS'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildSettingsTile(
                    icon: Icons.map_outlined,
                    title: 'Service Areas & Coverage',
                    subtitle: 'Manage active operational clusters in Bengaluru',
                    onTap: () => Navigator.pushNamed(context, RouteNames.serviceAreas),
                  ),
                  const Divider(height: 1),
                  _buildSettingsTile(
                    icon: Icons.local_offer_outlined,
                    title: 'Coupons & Promos',
                    subtitle: 'Manage seasonal discounts and referral codes',
                    onTap: () => Navigator.pushNamed(context, RouteNames.serviceAreas),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Section 2: App Preferences
            _buildSectionTitle('PREFERENCES & BRANDING'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildSettingsTile(
                    icon: Icons.palette_outlined,
                    title: 'App Color Theme',
                    subtitle: currentTheme.name,
                    trailing: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(color: currentTheme.primary, shape: BoxShape.circle),
                    ),
                    onTap: () => _showThemeSelector(context, ref, currentTheme),
                  ),
                  const Divider(height: 1),
                  _buildSettingsTile(
                    icon: Icons.language_outlined,
                    title: 'System Language',
                    subtitle: 'English (India)',
                    onTap: () => SnackbarHelper.showInfo(context, 'Language: English (Default)'),
                  ),
                  const Divider(height: 1),
                  _buildSettingsTile(
                    icon: Icons.notifications_active_outlined,
                    title: 'Notification Preferences',
                    subtitle: 'Sound, alerts and auto-dispatch pings',
                    onTap: () => Navigator.pushNamed(context, RouteNames.notifications),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Section 3: Security & Support
            _buildSectionTitle('SECURITY & LEGAL'),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _buildSettingsTile(
                    icon: Icons.admin_panel_settings_outlined,
                    title: 'Roles & Permissions',
                    subtitle: 'Supervisor, Staff, and Tech Access Levels',
                    onTap: () => SnackbarHelper.showInfo(context, 'Super Admin access enabled'),
                  ),
                  const Divider(height: 1),
                  _buildSettingsTile(
                    icon: Icons.privacy_tip_outlined,
                    title: 'Privacy & Data Policy',
                    subtitle: 'Enterprise compliance & data retention',
                    onTap: () => SnackbarHelper.showInfo(context, 'Privacy policy v1.0'),
                  ),
                  const Divider(height: 1),
                  _buildSettingsTile(
                    icon: Icons.info_outline,
                    title: 'About MS Service',
                    subtitle: 'Version ${AppConstants.appVersion}',
                    onTap: () {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Sign Out Button
            AppCard(
              onTap: () => _handleLogout(context, ref),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.logout, color: AppColors.error, size: 20),
                  SizedBox(width: AppDimensions.sm),
                  Text(
                    'Sign Out from Admin Portal',
                    style: TextStyle(color: AppColors.error, fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: AppDimensions.xs + 2),
      child: Text(
        title,
        style: AppTextStyles.caption.copyWith(letterSpacing: 1.0, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    Widget? trailing,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
      subtitle: Text(subtitle, style: AppTextStyles.caption),
      trailing: trailing ?? const Icon(Icons.chevron_right, size: 20, color: AppColors.textMuted),
      onTap: onTap,
    );
  }
}
