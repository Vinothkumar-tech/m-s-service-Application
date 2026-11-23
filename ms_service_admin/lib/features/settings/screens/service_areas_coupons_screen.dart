import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../shared/widgets/app_card.dart';

class ServiceAreasCouponsScreen extends StatefulWidget {
  const ServiceAreasCouponsScreen({super.key});

  @override
  State<ServiceAreasCouponsScreen> createState() => _ServiceAreasCouponsScreenState();
}

class _ServiceAreasCouponsScreenState extends State<ServiceAreasCouponsScreen> {
  final List<String> _areas = [
    'Koramangala',
    'Indiranagar',
    'HSR Layout',
    'Whitefield',
    'Bellandur',
    'JP Nagar',
    'BTM Layout',
    'Electronic City',
    'Marathahalli',
    'Malleshwaram',
  ];

  final List<Map<String, String>> _coupons = [
    {'code': 'SUMMER50', 'discount': '₹50 OFF', 'type': 'AC Service Promo', 'status': 'Active'},
    {'code': 'ROHEALTH', 'discount': '15% OFF', 'type': 'Annual Filter Replacement', 'status': 'Active'},
    {'code': 'FESTIVAL100', 'discount': '₹100 OFF', 'type': 'Appliance Combo Service', 'status': 'Active'},
    {'code': 'WELCOME20', 'discount': '20% OFF', 'type': 'First Time Booking', 'status': 'Expired'},
  ];

  void _addAreaDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Service Area', style: AppTextStyles.h4),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(labelText: 'Area / Neighborhood Name', hintText: 'e.g. Hebbal'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                setState(() => _areas.add(name));
                Navigator.pop(ctx);
                SnackbarHelper.showSuccess(context, 'Service area "$name" added');
              }
            },
            child: const Text('Add Area'),
          ),
        ],
      ),
    );
  }

  void _addCouponDialog() {
    final codeController = TextEditingController();
    final discController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create New Coupon', style: AppTextStyles.h4),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: codeController, decoration: const InputDecoration(labelText: 'Coupon Code (e.g. MONSOON25)')),
            const SizedBox(height: AppDimensions.sm),
            TextField(controller: discController, decoration: const InputDecoration(labelText: 'Discount Description (e.g. ₹75 OFF)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final code = codeController.text.trim().toUpperCase();
              final disc = discController.text.trim();
              if (code.isNotEmpty && disc.isNotEmpty) {
                setState(() {
                  _coupons.insert(0, {
                    'code': code,
                    'discount': disc,
                    'type': 'Custom Promo',
                    'status': 'Active',
                  });
                });
                Navigator.pop(ctx);
                SnackbarHelper.showSuccess(context, 'Coupon code $code activated');
              }
            },
            child: const Text('Create Coupon'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Service Areas & Coupons'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Service Areas Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.map_outlined, color: AppColors.primary),
                          const SizedBox(width: AppDimensions.sm),
                          Text('Operational Service Areas', style: AppTextStyles.h4),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: _addAreaDialog,
                      ),
                    ],
                  ),
                  const Divider(height: AppDimensions.sm),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _areas.map((area) {
                      return Chip(
                        label: Text(area, style: const TextStyle(fontSize: 12)),
                        onDeleted: () {
                          setState(() => _areas.remove(area));
                          SnackbarHelper.showInfo(context, 'Area "$area" removed');
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Coupons Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.local_offer_outlined, color: AppColors.accent),
                          const SizedBox(width: AppDimensions.sm),
                          Text('Promotional Discount Coupons', style: AppTextStyles.h4),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: _addCouponDialog,
                      ),
                    ],
                  ),
                  const Divider(height: AppDimensions.sm),
                  ..._coupons.map((c) {
                    final isActive = c['status'] == 'Active';
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isActive ? theme.colorScheme.primaryContainer : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                        ),
                        child: Text(
                          c['code']!,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                            color: isActive ? theme.colorScheme.primary : AppColors.textMuted,
                          ),
                        ),
                      ),
                      title: Text(c['discount']!, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
                      subtitle: Text(c['type']!, style: AppTextStyles.caption),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: isActive ? AppColors.successLight : AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                        ),
                        child: Text(
                          c['status']!,
                          style: TextStyle(
                            color: isActive ? AppColors.success : AppColors.textMuted,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.xl),
          ],
        ),
      ),
    );
  }
}
