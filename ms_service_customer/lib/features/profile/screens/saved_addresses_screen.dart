import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../authentication/controllers/auth_controller.dart';

class SavedAddressesScreen extends ConsumerWidget {
  const SavedAddressesScreen({super.key});

  void _showAddAddressDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusLg),
        ),
        title: const Text('Add New Address', style: AppTextStyles.h3),
        content: TextField(
          controller: controller,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Enter complete house number, street, locality & pincode...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          AppButton(
            label: 'Save Address',
            height: 38,
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) {
                ref.read(authControllerProvider.notifier).addSavedAddress(text);
                Navigator.pop(ctx);
                SnackbarHelper.showSuccess(context, 'Address added to your account.');
              }
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authControllerProvider).user;
    final addresses = user?.savedAddresses ?? [];
    final defaultAddr = user?.defaultAddress;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Saved Addresses'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...addresses.map((address) {
              final isDefault = address == defaultAddr;
              return Padding(
                padding: const EdgeInsets.only(bottom: AppDimensions.md),
                child: AppCard(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  border: isDefault
                      ? Border.all(color: AppColors.primary, width: 1.5)
                      : null,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDefault ? AppColors.primaryContainer : AppColors.surfaceVariant,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.location_on,
                          color: isDefault ? AppColors.primary : AppColors.textSecondary,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  isDefault ? 'Primary Service Address' : 'Saved Address',
                                  style: AppTextStyles.label.copyWith(
                                    color: isDefault ? AppColors.primary : AppColors.textPrimary,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (isDefault) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: AppColors.primary,
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      'DEFAULT',
                                      style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(address, style: AppTextStyles.bodySmall),
                            if (!isDefault) ...[
                              const SizedBox(height: 8),
                              InkWell(
                                onTap: () {
                                  ref
                                      .read(authControllerProvider.notifier)
                                      .updateDefaultAddress(address);
                                  SnackbarHelper.showSuccess(context, 'Set as primary address.');
                                },
                                child: Text(
                                  'Set as primary',
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
            const SizedBox(height: AppDimensions.md),
            AppButton(
              label: 'Add Another Address',
              variant: AppButtonVariant.outline,
              icon: Icons.add_location_alt_outlined,
              isFullWidth: true,
              onPressed: () => _showAddAddressDialog(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}
