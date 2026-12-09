import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/constants/app_constants.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../controllers/salary_controller.dart';
import '../models/salary_model.dart';

class SalarySlipScreen extends ConsumerWidget {
  final SalaryModel salary;

  const SalarySlipScreen({super.key, required this.salary});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allSalaries = ref.watch(salaryControllerProvider);
    final current = allSalaries.firstWhere(
      (s) => s.id == salary.id,
      orElse: () => salary,
    );
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Payslip - ${current.month}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_outlined),
            tooltip: 'Download Salary Slip',
            onPressed: () => SnackbarHelper.showSuccess(
              context,
              'Payslip PDF for ${current.technicianName} downloaded (Mock)',
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Company and Employee Header Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              AppConstants.companyName,
                              style: AppTextStyles.h3.copyWith(color: theme.colorScheme.primary),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const Text(
                              'Technician Salary Slip / Payslip',
                              style: AppTextStyles.caption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      StatusChip(status: current.paymentStatus),
                    ],
                  ),
                  const Divider(height: AppDimensions.lg),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Technician Name', style: AppTextStyles.caption),
                            Text(
                              current.technicianName,
                              style: AppTextStyles.h4,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text('ID: ${current.technicianId}', style: AppTextStyles.caption),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Month & Year', style: AppTextStyles.caption),
                          Text(current.month, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
                          Text('Working Days: ${current.workingDays}', style: AppTextStyles.caption),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Earnings & Deductions Tables
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Earnings Breakdown', style: AppTextStyles.h4.copyWith(color: AppColors.success)),
                  const Divider(height: AppDimensions.sm),
                  _buildSalaryRow('Basic Salary', current.basicSalary),
                  _buildSalaryRow('Food Allowance', current.foodAllowance),
                  _buildSalaryRow('Petrol Allowance', current.petrolAllowance),
                  _buildSalaryRow('Outside Work Allowance', current.outsideWorkAllowance),
                  _buildSalaryRow('Overtime Amount', current.overtimeAmount),
                  const Divider(height: AppDimensions.base),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Gross Earnings', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
                      Text(
                        CurrencyFormatter.format(current.totalEarnings),
                        style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold, color: AppColors.success),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Deductions Breakdown', style: AppTextStyles.h4.copyWith(color: AppColors.error)),
                  const Divider(height: AppDimensions.sm),
                  _buildSalaryRow('Loss of Pay (Leaves: ${current.leaveDays}d)', current.lossPay, isDeduction: true),
                  _buildSalaryRow('Health / Life Insurance', current.insurance, isDeduction: true),
                  _buildSalaryRow('ESI / PF Contribution', current.esiPf, isDeduction: true),
                  const Divider(height: AppDimensions.base),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total Deductions', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
                      Text(
                        '- ${CurrencyFormatter.format(current.totalDeduction)}',
                        style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.bold, color: AppColors.error),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Net Payable Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.lg),
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('NET SALARY PAYABLE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 0.8)),
                      const SizedBox(height: 2),
                      Text(
                        CurrencyFormatter.format(current.netSalary),
                        style: AppTextStyles.h2.copyWith(color: theme.colorScheme.primary),
                      ),
                    ],
                  ),
                  if (current.paidDate != null)
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text('Disbursed On', style: AppTextStyles.caption),
                        Text(DateFormatter.formatDate(current.paidDate), style: AppTextStyles.bodySmall),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.lg),

            // Actions
            if (current.paymentStatus == 'Pending') ...[
              AppButton(
                label: 'Disburse & Mark as Paid',
                icon: Icons.check_circle_outline,
                isFullWidth: true,
                onPressed: () {
                  ref.read(salaryControllerProvider.notifier).markAsPaid(current.id);
                  SnackbarHelper.showSuccess(context, 'Salary slip marked Paid and disbursed');
                },
              ),
              const SizedBox(height: AppDimensions.sm),
            ],

            OutlinedButton.icon(
              icon: const Icon(Icons.download, size: 18),
              label: const Text('Download Payslip PDF (Mock)'),
              onPressed: () => SnackbarHelper.showSuccess(context, 'Downloading PDF for ${current.technicianName}'),
            ),
            const SizedBox(height: AppDimensions.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildSalaryRow(String label, double amount, {bool isDeduction = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodyMedium),
          Text(
            isDeduction && amount > 0
                ? '- ${CurrencyFormatter.format(amount)}'
                : CurrencyFormatter.format(amount),
            style: AppTextStyles.bodyMedium,
          ),
        ],
      ),
    );
  }
}
