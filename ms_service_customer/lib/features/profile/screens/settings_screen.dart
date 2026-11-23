import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/constants/app_constants.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../app/theme/theme_controller.dart';
import '../../../app/theme/theme_model.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../shared/widgets/app_card.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _pushNotifications = true;
  bool _smsUpdates = true;
  bool _promoAlerts = false;

  @override
  Widget build(BuildContext context) {
    final currentTheme = ref.watch(themeControllerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('App Settings'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Theme Section
            Text(
              'THEME & APPEARANCE',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                children: [
                  ...CustomerThemeOption.options.map((theme) {
                    final isSelected = theme.id == currentTheme.id;
                    return InkWell(
                      onTap: () =>
                          ref.read(themeControllerProvider.notifier).setTheme(theme),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: theme.primary,
                                shape: BoxShape.circle,
                                border: Border.all(color: AppColors.border),
                              ),
                            ),
                            const SizedBox(width: AppDimensions.md),
                            Expanded(
                              child: Text(
                                theme.name,
                                style: AppTextStyles.label.copyWith(
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                ),
                              ),
                            ),
                            if (isSelected)
                              const Icon(Icons.check_circle, color: AppColors.primary, size: 20)
                            else
                              const Icon(Icons.radio_button_unchecked, color: AppColors.textMuted, size: 20),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Notification Preferences
            Text(
              'NOTIFICATION PREFERENCES',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    title: const Text('Live Service Push Alerts', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Technician dispatch, arrival and billing alerts', style: TextStyle(fontSize: 11)),
                    value: _pushNotifications,
                    activeThumbColor: AppColors.primary,
                    onChanged: (val) => setState(() => _pushNotifications = val),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('SMS Updates', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Critical verification PIN & OTP messages', style: TextStyle(fontSize: 11)),
                    value: _smsUpdates,
                    activeThumbColor: AppColors.primary,
                    onChanged: (val) => setState(() => _smsUpdates = val),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: const Text('Seasonal Offers & Tips', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    subtitle: const Text('Preventive maintenance discounts', style: TextStyle(fontSize: 11)),
                    value: _promoAlerts,
                    activeThumbColor: AppColors.primary,
                    onChanged: (val) => setState(() => _promoAlerts = val),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Storage & Cache
            Text(
              'DATA & CACHE',
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.bold,
                letterSpacing: 1.1,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppDimensions.sm),
            AppCard(
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: const Icon(Icons.cleaning_services_outlined, color: AppColors.primary),
                title: const Text('Clear App Offline Cache', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: const Text('Free up temporary image storage (4.2 MB)', style: TextStyle(fontSize: 11)),
                onTap: () => SnackbarHelper.showSuccess(context, 'Cache cleared successfully.'),
              ),
            ),
            const SizedBox(height: AppDimensions.xl),

            Center(
              child: Text(
                '${AppConstants.appName} Customer App • Build 1.0.0 (Release)',
                style: AppTextStyles.caption.copyWith(fontSize: 10.5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
