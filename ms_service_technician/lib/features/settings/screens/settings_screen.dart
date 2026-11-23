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

class TechnicianSettingsScreen extends ConsumerWidget {
  const TechnicianSettingsScreen({super.key});

  void _handleLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Sign Out',
      message: 'Are you sure you want to sign out from the Field Portal?',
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
    final currentTheme = ref.watch(themeControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Field Portal Settings'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Color Theme Preferences', style: AppTextStyles.h4),
            const SizedBox(height: AppDimensions.xs),
            AppCard(
              child: RadioGroup<String>(
                groupValue: currentTheme.id,
                onChanged: (val) {
                  if (val != null) {
                    final preset = TechnicianThemeOption.presets.firstWhere((p) => p.id == val);
                    ref.read(themeControllerProvider.notifier).setTheme(preset);
                    SnackbarHelper.showSuccess(context, 'Theme set to ${preset.name}');
                  }
                },
                child: Column(
                  children: TechnicianThemeOption.presets.map((preset) {
                    return RadioListTile<String>(
                      title: Row(
                        children: [
                          Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: preset.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: AppDimensions.sm),
                          Text(preset.name, style: AppTextStyles.bodyMedium),
                        ],
                      ),
                      value: preset.id,
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            Text('Field Notifications', style: AppTextStyles.h4),
            const SizedBox(height: AppDimensions.xs),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Sound Alerts for New Jobs', style: AppTextStyles.bodyMedium),
                    subtitle: const Text('Play chime when dispatch assigns a call', style: AppTextStyles.caption),
                    value: true,
                    onChanged: (v) {},
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('High Priority SMS Fallback', style: AppTextStyles.bodyMedium),
                    subtitle: const Text('Send SMS if mobile network drops', style: AppTextStyles.caption),
                    value: true,
                    onChanged: (v) {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            Text('Application & Safety', style: AppTextStyles.h4),
            const SizedBox(height: AppDimensions.xs),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    title: const Text('App Version', style: AppTextStyles.bodyMedium),
                    trailing: Text(AppConstants.appVersion, style: AppTextStyles.caption),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    title: const Text('Terms of Field Service & Safety Policy', style: AppTextStyles.bodyMedium),
                    trailing: const Icon(Icons.open_in_new, size: 18),
                    onTap: () => SnackbarHelper.showInfo(context, 'Viewing Terms & Safety Policy'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.xl),

            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade600,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.logout),
              label: const Text('End Shift & Sign Out'),
              onPressed: () => _handleLogout(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}
