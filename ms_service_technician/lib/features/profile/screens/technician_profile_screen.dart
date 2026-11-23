import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/constants/app_enums.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../../shared/widgets/duty_status_badge.dart';
import '../../authentication/controllers/auth_controller.dart';

class TechnicianProfileScreen extends ConsumerWidget {
  const TechnicianProfileScreen({super.key});

  void _handleLogout(BuildContext context, WidgetRef ref) async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'End Shift & Logout',
      message: 'Are you sure you want to log out from the Field Engineer Portal?',
      confirmLabel: 'Logout',
      confirmColor: AppColors.error,
    );

    if (confirmed == true && context.mounted) {
      ref.read(authControllerProvider.notifier).logout();
      Navigator.of(context).pushNamedAndRemoveUntil(RouteNames.login, (route) => false);
    }
  }

  void _showEditProfileModal(BuildContext context, WidgetRef ref, dynamic tech) {
    final nameCtrl = TextEditingController(text: tech?.name);
    final phoneCtrl = TextEditingController(text: tech?.mobile);
    final addressCtrl = TextEditingController(text: tech?.address);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppDimensions.radiusLg)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          left: AppDimensions.base,
          right: AppDimensions.base,
          top: AppDimensions.base,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + AppDimensions.base,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Edit Profile Details', style: AppTextStyles.h3),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(ctx)),
              ],
            ),
            const SizedBox(height: AppDimensions.base),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Full Name'),
            ),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: phoneCtrl,
              decoration: const InputDecoration(labelText: 'Registered Mobile'),
            ),
            const SizedBox(height: AppDimensions.sm),
            TextField(
              controller: addressCtrl,
              decoration: const InputDecoration(labelText: 'Home / Base Location'),
            ),
            const SizedBox(height: AppDimensions.lg),
            ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: () {
                ref.read(authControllerProvider.notifier).updateProfile(
                      name: nameCtrl.text.trim(),
                      mobile: phoneCtrl.text.trim(),
                      address: addressCtrl.text.trim(),
                    );
                Navigator.pop(ctx);
                SnackbarHelper.showSuccess(context, 'Profile details updated');
              },
              child: const Text('Save Changes'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final tech = auth.technician;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Technician Profile'),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            tooltip: 'Edit Profile',
            onPressed: () => _showEditProfileModal(context, ref, tech),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          children: [
            // Profile Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.lg),
              hasShadow: true,
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 40,
                    backgroundColor: theme.colorScheme.primaryContainer,
                    child: Text(
                      tech?.name.substring(0, 1).toUpperCase() ?? 'S',
                      style: AppTextStyles.h1.copyWith(color: theme.colorScheme.primary, fontSize: 36),
                    ),
                  ),
                  const SizedBox(height: AppDimensions.md),
                  Text(tech?.name ?? 'Suresh Kumar', style: AppTextStyles.h2),
                  const SizedBox(height: 2),
                  Text(
                    tech?.role ?? 'Senior HVAC Specialist',
                    style: AppTextStyles.subtitle2.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 6),
                  DutyStatusBadge(status: tech?.dutyStatus ?? DutyStatus.onDuty),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Performance Scorecard
            Row(
              children: [
                Expanded(
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.star, color: AppColors.accent, size: 20),
                            SizedBox(width: 4),
                            Text('4.9', style: AppTextStyles.h3),
                          ],
                        ),
                        const SizedBox(height: 2),
                        const Text('Rating', style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                    child: Column(
                      children: [
                        Text('${tech?.completedJobs ?? 342}', style: AppTextStyles.h3),
                        const SizedBox(height: 2),
                        const Text('Jobs Done', style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
                    child: Column(
                      children: [
                        Text('${tech?.experienceYears ?? 6} Yrs', style: AppTextStyles.h3),
                        const SizedBox(height: 2),
                        const Text('Experience', style: AppTextStyles.caption),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.base),

            // Employee Information
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Employee Information', style: AppTextStyles.h4),
                  const SizedBox(height: AppDimensions.md),
                  _buildDetailRow(Icons.badge_outlined, 'Employee ID', tech?.id ?? 'TECH-101'),
                  _buildDetailRow(Icons.phone_outlined, 'Phone', tech?.mobile ?? '9876543210'),
                  _buildDetailRow(Icons.email_outlined, 'Official Email', tech?.email ?? 'suresh@msservice.com'),
                  _buildDetailRow(Icons.school_outlined, 'Qualification', tech?.qualification ?? 'Diploma in RAC'),
                  _buildDetailRow(Icons.location_on_outlined, 'Home Location', tech?.address ?? 'Chennai'),
                  _buildDetailRow(Icons.calendar_today_outlined, 'Joining Date', tech?.joinedDate ?? '12 Jan 2021'),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Quick App Actions
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.support_agent_outlined, color: AppColors.primary),
                    title: const Text('Dispatch Helpline & Safety Guide'),
                    trailing: const Icon(Icons.chevron_right, size: 20),
                    onTap: () => Navigator.pushNamed(context, RouteNames.support),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.settings_outlined, color: AppColors.primary),
                    title: const Text('App Settings & Themes'),
                    trailing: const Icon(Icons.chevron_right, size: 20),
                    onTap: () => Navigator.pushNamed(context, RouteNames.settings),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.logout, color: AppColors.error),
                    title: const Text('End Shift & Sign Out', style: TextStyle(color: AppColors.error)),
                    trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.error),
                    onTap: () => _handleLogout(context, ref),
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

  Widget _buildDetailRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textSecondary),
          const SizedBox(width: AppDimensions.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.caption),
                Text(value, style: AppTextStyles.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
