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

class SalarySummaryScreen extends ConsumerStatefulWidget {
  const SalarySummaryScreen({super.key});

  @override
  ConsumerState<SalarySummaryScreen> createState() => _SalarySummaryScreenState();
}

class _SalarySummaryScreenState extends ConsumerState<SalarySummaryScreen> {
  String _selectedMonth = 'September 2026';
  final List<String> _months = ['September 2026', 'August 2026'];

  @override
  Widget build(BuildContext context) {
    final allSalaries = ref.watch(salaryControllerProvider);
    final monthSalaries = allSalaries.where((s) => s.month == _selectedMonth).toList();

    final totalPayout = monthSalaries.fold(0.0, (sum, s) => sum + s.netSalary);
    final paidPayout = monthSalaries.where((s) => s.paymentStatus == 'Paid').fold(0.0, (sum, s) => sum + s.netSalary);
    final pendingPayout = monthSalaries.where((s) => s.paymentStatus == 'Pending').fold(0.0, (sum, s) => sum + s.netSalary);

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Technician Salary Management'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Month Selector
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Payroll Month:', style: AppTextStyles.subtitle2),
                DropdownButton<String>(
                  value: _selectedMonth,
                  items: _months.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedMonth = val);
                  },
                ),
              ],
            ),
            const SizedBox(height: AppDimensions.sm),

            // Payout Summary Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Total Net Payroll', style: AppTextStyles.caption),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              CurrencyFormatter.format(totalPayout),
                              style: AppTextStyles.h2.copyWith(color: theme.colorScheme.primary),
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.primaryContainer,
                          borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                        ),
                        child: Text(
                          '${monthSalaries.length} Staff Slips',
                          style: TextStyle(color: theme.colorScheme.primary, fontSize: 12, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: AppDimensions.base),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.check_circle_outline, size: 16, color: AppColors.success),
                          const SizedBox(width: 4),
                          Text('Paid: ${CurrencyFormatter.format(paidPayout)}', style: AppTextStyles.caption),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.pending_actions, size: 16, color: AppColors.warning),
                          const SizedBox(width: 4),
                          Text('Pending: ${CurrencyFormatter.format(pendingPayout)}', style: AppTextStyles.caption),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            AppSectionHeader(title: 'Technician Salary Slips ($_selectedMonth)'),
            const SizedBox(height: AppDimensions.xs),

            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: monthSalaries.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
              itemBuilder: (context, index) {
                final sal = monthSalaries[index];
                return AppCard(
                  onTap: () => Navigator.pushNamed(
                    context,
                    RouteNames.salarySlip,
                    arguments: sal,
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Text(
                          sal.technicianName.substring(0, 1),
                          style: AppTextStyles.h4.copyWith(color: theme.colorScheme.primary),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              sal.technicianName,
                              style: AppTextStyles.h4,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text('Days Worked: ${sal.workingDays} • Leaves: ${sal.leaveDays}', style: AppTextStyles.caption),
                            const SizedBox(height: 2),
                            Text(
                              'Earnings: ${CurrencyFormatter.format(sal.totalEarnings)} | Deductions: ${CurrencyFormatter.format(sal.totalDeduction)}',
                              style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppDimensions.sm),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyFormatter.format(sal.netSalary),
                            style: AppTextStyles.subtitle1.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          StatusChip(status: sal.paymentStatus),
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
}
