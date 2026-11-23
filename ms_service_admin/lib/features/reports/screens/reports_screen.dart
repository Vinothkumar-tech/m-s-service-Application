import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_filter_button.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../../services/controllers/service_controller.dart';
import '../../technicians/controllers/technician_controller.dart';
import '../../billing/controllers/billing_controller.dart';

class ReportsScreen extends ConsumerStatefulWidget {
  const ReportsScreen({super.key});

  @override
  ConsumerState<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends ConsumerState<ReportsScreen> {
  String _selectedPeriod = 'This Month';
  final List<String> _periods = ['Today', 'This Week', 'This Month', 'Custom Date'];

  void _exportReport(String reportType) {
    SnackbarHelper.showSuccess(
      context,
      '$reportType for $_selectedPeriod exported to PDF & Excel successfully (Mock)',
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = ref.watch(serviceControllerProvider);
    final technicians = ref.watch(technicianControllerProvider);
    final bills = ref.watch(billingControllerProvider);

    final totalRevenue = bills
        .where((b) => b.paymentStatus == 'Paid')
        .fold(0.0, (sum, b) => sum + b.totalAmount);
    final completedCount = services.where((s) => s.status == 'Completed' || s.status == 'Closed' || s.status == 'Paid').length;
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Business Reports & Analytics'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_outlined),
            tooltip: 'Export All Reports',
            onPressed: () => _exportReport('Comprehensive Business Report'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Period Filter
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _periods.map((p) {
                  return AppFilterButton(
                    label: p,
                    isSelected: _selectedPeriod == p,
                    onTap: () {
                      setState(() => _selectedPeriod = p);
                    },
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Revenue KPI Cards
            Row(
              children: [
                Expanded(
                  child: AppCard(
                    padding: const EdgeInsets.all(AppDimensions.base),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Total Revenue', style: AppTextStyles.caption),
                        const SizedBox(height: 2),
                        Text(
                          CurrencyFormatter.compact(totalRevenue),
                          style: AppTextStyles.h2.copyWith(color: AppColors.success),
                        ),
                        const SizedBox(height: 4),
                        const Text('+14.2% vs last period', style: TextStyle(color: AppColors.success, fontSize: 11, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppDimensions.sm),
                Expanded(
                  child: AppCard(
                    padding: const EdgeInsets.all(AppDimensions.base),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Completed Jobs', style: AppTextStyles.caption),
                        const SizedBox(height: 2),
                        Text(
                          '$completedCount Orders',
                          style: AppTextStyles.h2.copyWith(color: theme.colorScheme.primary),
                        ),
                        const SizedBox(height: 4),
                        const Text('94% On-time SLA', style: TextStyle(color: AppColors.secondary, fontSize: 11, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.lg),

            // Service Categories Breakdown (Chart Simulation)
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Service Category Share', style: AppTextStyles.h4),
                      IconButton(
                        icon: const Icon(Icons.share, size: 18),
                        onPressed: () => _exportReport('Service Category Share Report'),
                      ),
                    ],
                  ),
                  const Divider(height: AppDimensions.sm),
                  _buildCategoryBar('AC Service & Gas Filling', 0.42, '42%', AppColors.primary),
                  _buildCategoryBar('RO Purification & Filters', 0.28, '28%', AppColors.secondary),
                  _buildCategoryBar('Washing Machine Repairs', 0.18, '18%', AppColors.accent),
                  _buildCategoryBar('Refrigerator Maintenance', 0.12, '12%', AppColors.purple),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Technician Leaderboard / Report
            AppSectionHeader(
              title: 'Technician Performance Rankings',
              actionLabel: 'Export Data',
              onAction: () => _exportReport('Technician Performance'),
            ),
            const SizedBox(height: AppDimensions.xs),

            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: technicians.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
              itemBuilder: (context, index) {
                final tech = technicians[index];
                return AppCard(
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: index < 3 ? AppColors.warningLight : AppColors.surfaceVariant,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '#${index + 1}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: index < 3 ? AppColors.warning : AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tech.name, style: AppTextStyles.h4),
                            Text('${tech.role} • ${tech.completedServices} Completed Orders', style: AppTextStyles.caption),
                          ],
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(Icons.star, size: 16, color: AppColors.accent),
                          const SizedBox(width: 2),
                          Text('${tech.rating}', style: AppTextStyles.h4),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: AppDimensions.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoryBar(String label, double ratio, String percentage, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: AppTextStyles.bodySmall),
              Text(percentage, style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: color.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
        ],
      ),
    );
  }
}
