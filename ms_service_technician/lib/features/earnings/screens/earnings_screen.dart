import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_section_header.dart';
import '../../../shared/widgets/status_chip.dart';
import '../controllers/salary_controller.dart';

class EarningsScreen extends ConsumerWidget {
  final bool showBackButton;

  const EarningsScreen({super.key, this.showBackButton = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final salaryHistory = ref.watch(salaryControllerProvider);
    final current = salaryHistory.first;

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Earnings & Salary'),
        automaticallyImplyLeading: showBackButton,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Current Month Salary Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.lg),
              hasShadow: true,
              color: theme.colorScheme.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Estimated Net Salary (${current.month})',
                        style: AppTextStyles.subtitle2.copyWith(color: Colors.white70),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                        ),
                        child: Text(
                          current.paymentStatus,
                          style: AppTextStyles.caption.copyWith(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Text(
                    CurrencyFormatter.format(current.netSalary),
                    style: AppTextStyles.h1.copyWith(color: Colors.white, fontSize: 32),
                  ),
                  const SizedBox(height: AppDimensions.base),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Total Gross Earnings', style: AppTextStyles.caption.copyWith(color: Colors.white70)),
                          Text(CurrencyFormatter.format(current.totalEarnings), style: AppTextStyles.h4.copyWith(color: Colors.white)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Deductions', style: AppTextStyles.caption.copyWith(color: Colors.white70)),
                          Text(
                            '- ${CurrencyFormatter.format(current.totalDeductions)}',
                            style: AppTextStyles.h4.copyWith(color: const Color(0xFFFCA5A5)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Itemized Earnings Allowances Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Earnings & Allowances Breakdown', style: AppTextStyles.h4),
                  const SizedBox(height: AppDimensions.md),
                  _buildRow('Basic Pay (Fixed)', current.basicSalary),
                  _buildRow('Food & Meal Allowance', current.foodAllowance),
                  _buildRow('Petrol & Field Travel Allowance', current.petrolAllowance),
                  _buildRow('Outside Territory Work Allowance', current.outsideWorkAllowance),
                  _buildRow('Overtime Pay (OT)', current.overtimeAmount),
                  _buildRow('Performance Service Incentive', current.performanceBonus, isBonus: true),
                  const Divider(height: AppDimensions.base),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total Gross Pay', style: AppTextStyles.h4.copyWith(color: AppColors.textPrimary)),
                      Text(
                        CurrencyFormatter.format(current.totalEarnings),
                        style: AppTextStyles.h4.copyWith(color: AppColors.success),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Deductions Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Standard Deductions Breakdown', style: AppTextStyles.h4),
                  const SizedBox(height: AppDimensions.md),
                  _buildRow('Leave Loss of Pay (LOP)', current.lossPay, isDeduction: true),
                  _buildRow('Group Medical & Accident Insurance', current.insurance, isDeduction: true),
                  _buildRow('Statutory ESI / PF Contribution', current.esiPf, isDeduction: true),
                  const Divider(height: AppDimensions.base),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total Deductions', style: AppTextStyles.h4.copyWith(color: AppColors.textPrimary)),
                      Text(
                        '- ${CurrencyFormatter.format(current.totalDeductions)}',
                        style: AppTextStyles.h4.copyWith(color: AppColors.error),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Historical Salary Slips
            AppSectionHeader(title: 'Previous Salary Slips'),
            const SizedBox(height: AppDimensions.xs),

            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: salaryHistory.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
              itemBuilder: (context, index) {
                final item = salaryHistory[index];
                return AppCard(
                  onTap: () => Navigator.pushNamed(
                    context,
                    RouteNames.payslip,
                    arguments: item,
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                        ),
                        child: const Icon(Icons.receipt_long_outlined, color: AppColors.primary, size: 24),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.month, style: AppTextStyles.h4),
                            Text(
                              item.disbursedDate != null
                                  ? 'Disbursed on ${item.disbursedDate}'
                                  : 'Status: ${item.paymentStatus}',
                              style: AppTextStyles.caption,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyFormatter.format(item.netSalary),
                            style: AppTextStyles.h4.copyWith(color: AppColors.success),
                          ),
                          const SizedBox(height: 2),
                          StatusChip(status: item.paymentStatus),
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

  Widget _buildRow(String label, double amount, {bool isDeduction = false, bool isBonus = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(child: Text(label, style: AppTextStyles.bodySmall)),
          Text(
            '${isDeduction ? "- " : ""}${CurrencyFormatter.format(amount)}',
            style: AppTextStyles.bodyMedium.copyWith(
              color: isDeduction
                  ? AppColors.error
                  : (isBonus ? AppColors.success : AppColors.textPrimary),
              fontWeight: isBonus ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
