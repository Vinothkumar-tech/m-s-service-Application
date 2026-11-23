import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../shared/widgets/app_card.dart';

class TechnicianSupportScreen extends StatelessWidget {
  const TechnicianSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Dispatch & Field Support'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.lg),
              color: AppColors.primaryContainer.withValues(alpha: 0.4),
              child: Row(
                children: [
                  const Icon(Icons.support_agent, size: 36, color: AppColors.primary),
                  const SizedBox(width: AppDimensions.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Central Dispatch Desk', style: AppTextStyles.h4),
                        const SizedBox(height: 2),
                        Text(
                          'Available 24/7 for emergency field job support, routing queries, and customer escalations.',
                          style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            AppCard(
              child: Column(
                children: [
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.successLight,
                      child: Icon(Icons.call, color: AppColors.success),
                    ),
                    title: const Text('Emergency Dispatch Line'),
                    subtitle: const Text('+91 98400 11223 (Toll-Free)'),
                    trailing: OutlinedButton(
                      onPressed: () => SnackbarHelper.showInfo(context, 'Calling Central Dispatch...'),
                      child: const Text('Call'),
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.infoLight,
                      child: Icon(Icons.warehouse_outlined, color: AppColors.info),
                    ),
                    title: const Text('Warehouse & Spares Store'),
                    subtitle: const Text('Central Spares Desk (Ext: 104)'),
                    trailing: OutlinedButton(
                      onPressed: () => SnackbarHelper.showInfo(context, 'Calling Warehouse Dispatch...'),
                      child: const Text('Call'),
                    ),
                  ),
                  const Divider(),
                  ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: AppColors.warningLight,
                      child: Icon(Icons.security, color: AppColors.warning),
                    ),
                    title: const Text('Safety & Field Accident Escalation'),
                    subtitle: const Text('Safety Officer: Ext 911'),
                    trailing: OutlinedButton(
                      onPressed: () => SnackbarHelper.showInfo(context, 'Connecting to Safety Desk...'),
                      child: const Text('SOS Call'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            Text('Field Safety Guidelines', style: AppTextStyles.h4),
            const SizedBox(height: AppDimensions.xs),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('1. Disconnect main MCB power supply before touching AC outdoor or motor terminals.', style: AppTextStyles.bodySmall),
                  SizedBox(height: 6),
                  Text('2. Always wear safety goggles and leather gloves when handling R32 / R410A refrigerant gas cans.', style: AppTextStyles.bodySmall),
                  SizedBox(height: 6),
                  Text('3. Use insulated screw drivers tested for 1000V AC.', style: AppTextStyles.bodySmall),
                  SizedBox(height: 6),
                  Text('4. Always conduct mandatory earth leakage test before completing appliance delivery.', style: AppTextStyles.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
