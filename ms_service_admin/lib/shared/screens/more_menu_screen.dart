import 'package:flutter/material.dart';
import '../../app/routes/route_names.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimensions.dart';
import '../../app/theme/app_text_styles.dart';
import '../widgets/app_card.dart';

class MoreMenuScreen extends StatelessWidget {
  const MoreMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final List<Map<String, dynamic>> menuItems = [
      {
        'title': 'Bookings',
        'subtitle': 'Manage customer appointments & slots',
        'icon': Icons.calendar_today_outlined,
        'color': AppColors.accent,
        'route': RouteNames.bookingList,
      },
      {
        'title': 'Complaints',
        'subtitle': 'Resolve escalations & feedback',
        'icon': Icons.report_problem_outlined,
        'color': AppColors.error,
        'route': RouteNames.complaintList,
      },
      {
        'title': 'Billing & Invoices',
        'subtitle': 'Track payments & GST invoices',
        'icon': Icons.receipt_long_outlined,
        'color': AppColors.success,
        'route': RouteNames.billingList,
      },
      {
        'title': 'Store & Purchase',
        'subtitle': 'Spare parts stock, inventory & supplier orders',
        'icon': Icons.inventory_2_outlined,
        'color': AppColors.primary,
        'route': RouteNames.storePurchase,
      },
      {
        'title': 'Attendance',
        'subtitle': 'Technician daily & monthly records',
        'icon': Icons.co_present_outlined,
        'color': AppColors.purple,
        'route': RouteNames.attendance,
      },
      {
        'title': 'Salary Management',
        'subtitle': 'Payroll, allowances & payslips',
        'icon': Icons.account_balance_wallet_outlined,
        'color': AppColors.secondary,
        'route': RouteNames.salary,
      },
      {
        'title': 'Reports & Analytics',
        'subtitle': 'Sales, revenue and technician KPIs',
        'icon': Icons.insights_outlined,
        'color': theme.colorScheme.primary,
        'route': RouteNames.reports,
      },
      {
        'title': 'Notifications',
        'subtitle': 'System alerts & announcements',
        'icon': Icons.notifications_none_outlined,
        'color': AppColors.warning,
        'route': RouteNames.notifications,
      },
      {
        'title': 'Admin Profile',
        'subtitle': 'View credentials and profile details',
        'icon': Icons.person_outline,
        'color': theme.colorScheme.primary,
        'route': RouteNames.adminProfile,
      },
      {
        'title': 'Settings',
        'subtitle': 'App configuration, theme & areas',
        'icon': Icons.settings_outlined,
        'color': AppColors.textSecondary,
        'route': RouteNames.settings,
      },
    ];

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Administrative Hub'),
        automaticallyImplyLeading: false,
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(AppDimensions.base),
        itemCount: menuItems.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
        itemBuilder: (context, index) {
          final item = menuItems[index];
          final color = item['color'] as Color;

          return AppCard(
            onTap: () => Navigator.pushNamed(context, item['route'] as String),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
                  ),
                  child: Icon(item['icon'] as IconData, color: color, size: 22),
                ),
                const SizedBox(width: AppDimensions.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item['title'] as String, style: AppTextStyles.h4),
                      Text(item['subtitle'] as String, style: AppTextStyles.caption),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, size: 20, color: AppColors.textMuted),
              ],
            ),
          );
        },
      ),
    );
  }
}
