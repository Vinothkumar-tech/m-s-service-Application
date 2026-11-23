import 'package:flutter/material.dart';
import '../../../app/constants/app_constants.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../models/salary_model.dart';

class PayslipScreen extends StatelessWidget {
  final TechnicianSalaryModel salary;

  const PayslipScreen({super.key, required this.salary});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Payslip - ${salary.month}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download_rounded),
            tooltip: 'Download PDF',
            onPressed: () {
              SnackbarHelper.showSuccess(context, 'Downloading payslip PDF voucher...');
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          children: [
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.lg),
              hasShadow: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Corporate Header
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('MS SERVICE PRIVATE LIMITED', style: AppTextStyles.h4),
                          Text('Field Engineering Operations Division', style: AppTextStyles.caption),
                          Text('GSTIN: 33AAACM1234F1Z8', style: AppTextStyles.caption),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceVariant,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusSm),
                        ),
                        child: const Icon(Icons.handyman, color: AppColors.primary),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.md),
                  const Divider(),
                  const SizedBox(height: AppDimensions.sm),

                  // Technician Details
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Employee Name: Suresh Kumar', style: AppTextStyles.bodySmall),
                          Text('Technician ID: ${AppConstants.demoTechnicianId}', style: AppTextStyles.bodySmall),
                          Text('Designation: ${AppConstants.demoTechnicianRole}', style: AppTextStyles.bodySmall),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('Pay Period: ${salary.month}', style: AppTextStyles.bodySmall),
                          Text('Working Days: ${salary.totalWorkingDays}', style: AppTextStyles.bodySmall),
                          Text('Present Days: ${salary.presentDays}', style: AppTextStyles.bodySmall),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.md),
                  const Divider(),
                  const SizedBox(height: AppDimensions.sm),

                  // Table of Earnings & Deductions
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Earnings column
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('EARNINGS', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, color: AppColors.primary)),
                            const SizedBox(height: 6),
                            _buildItem('Basic Pay', salary.basicSalary),
                            _buildItem('Food Allowance', salary.foodAllowance),
                            _buildItem('Petrol Allowance', salary.petrolAllowance),
                            _buildItem('Outside Work', salary.outsideWorkAllowance),
                            _buildItem('Overtime (OT)', salary.overtimeAmount),
                            _buildItem('Performance Bonus', salary.performanceBonus),
                            const Divider(),
                            _buildItem('Gross Pay', salary.totalEarnings, isBold: true),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppDimensions.base),
                      // Deductions column
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('DEDUCTIONS', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold, color: AppColors.error)),
                            const SizedBox(height: 6),
                            _buildItem('Loss of Pay (LOP)', salary.lossPay),
                            _buildItem('Group Insurance', salary.insurance),
                            _buildItem('ESI / PF Contrib.', salary.esiPf),
                            const SizedBox(height: 48), // spacer to align
                            const Divider(),
                            _buildItem('Total Deductions', salary.totalDeductions, isBold: true),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.md),
                  const Divider(),
                  const SizedBox(height: AppDimensions.sm),

                  // Net Payable
                  Container(
                    padding: const EdgeInsets.all(AppDimensions.md),
                    decoration: BoxDecoration(
                      color: AppColors.successLight,
                      borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Net Disbursed Take-Home Pay', style: AppTextStyles.h4.copyWith(color: AppColors.success)),
                        Text(
                          CurrencyFormatter.format(salary.netSalary),
                          style: AppTextStyles.h3.copyWith(color: AppColors.success, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.xl),

            AppButton(
              label: 'Download Official Payslip Voucher (PDF)',
              icon: Icons.picture_as_pdf_outlined,
              isFullWidth: true,
              onPressed: () {
                SnackbarHelper.showSuccess(context, 'PDF saved to device storage: ${salary.id}.pdf');
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildItem(String title, double amount, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
              style: isBold
                  ? AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold)
                  : AppTextStyles.caption,
            ),
          ),
          Text(
            CurrencyFormatter.format(amount),
            style: isBold
                ? AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.bold)
                : AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}
