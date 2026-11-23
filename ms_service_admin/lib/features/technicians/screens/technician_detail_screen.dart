import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/app_link_helper.dart';
import '../../../core/utils/currency_formatter.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../services/controllers/service_controller.dart';
import '../../attendance/controllers/attendance_controller.dart';
import '../../salary/controllers/salary_controller.dart';
import '../../stock/controllers/stock_controller.dart';
import '../../stock/screens/allocate_stock_dialog.dart';
import '../models/technician_model.dart';

class TechnicianDetailScreen extends ConsumerStatefulWidget {
  final TechnicianModel technician;

  const TechnicianDetailScreen({super.key, required this.technician});

  @override
  ConsumerState<TechnicianDetailScreen> createState() => _TechnicianDetailScreenState();
}

class _TechnicianDetailScreenState extends ConsumerState<TechnicianDetailScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tech = widget.technician;
    final allServices = ref.watch(serviceControllerProvider);
    final techServices = allServices.where((s) => s.technicianId == tech.id).toList();

    final allAttendance = ref.watch(attendanceControllerProvider);
    final techAttendance = allAttendance.where((a) => a.technicianId == tech.id).toList();

    final allSalary = ref.watch(salaryControllerProvider);
    final techSalary = allSalary.where((s) => s.technicianId == tech.id).toList();

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tech.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => Navigator.pushNamed(
              context,
              RouteNames.technicianEdit,
              arguments: tech,
            ),
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: theme.colorScheme.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: theme.colorScheme.primary,
          isScrollable: true,
          tabs: const [
            Tab(text: 'Profile & Skills'),
            Tab(text: 'Assigned Jobs'),
            Tab(text: 'Attendance'),
            Tab(text: 'Salary & Earnings'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // 1. Profile & Skills
          SingleChildScrollView(
            padding: const EdgeInsets.all(AppDimensions.base),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppCard(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: theme.colorScheme.primaryContainer,
                        child: Text(
                          tech.name.substring(0, 1),
                          style: AppTextStyles.h2.copyWith(color: theme.colorScheme.primary),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.base),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(tech.name, style: AppTextStyles.h3),
                            Text(tech.role, style: AppTextStyles.subtitle2),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                StatusChip(status: tech.status),
                                const SizedBox(width: AppDimensions.sm),
                                const Icon(Icons.star, size: 16, color: AppColors.accent),
                                const SizedBox(width: 2),
                                Text('${tech.rating} / 5.0', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ],
                        ),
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
                      Text('Professional Profile', style: AppTextStyles.h4),
                      const Divider(height: AppDimensions.base),
                      _buildInfoRow(Icons.badge_outlined, 'Technician ID', tech.id),
                      _buildInfoRow(Icons.school_outlined, 'Qualification', tech.qualification),
                      _buildInfoRow(Icons.work_history_outlined, 'Experience', tech.experience),
                      _buildInfoRow(Icons.calendar_today_outlined, 'Date of Joining', DateFormatter.formatDate(tech.joinDate)),
                      _buildInfoRow(Icons.currency_rupee, 'Base Monthly Pay', CurrencyFormatter.format(tech.monthlyEarnings)),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.base),

                AppCard(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Contact & Address', style: AppTextStyles.h4),
                      const Divider(height: AppDimensions.base),
                      _buildInfoRow(Icons.phone_outlined, 'Mobile Number', tech.mobile),
                      _buildInfoRow(Icons.email_outlined, 'Work Email', tech.email),
                      _buildInfoRow(Icons.home_outlined, 'Residential Address', tech.address),
                      const SizedBox(height: AppDimensions.sm),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.phone, size: 16),
                              label: const Text('Call Technician'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.success,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => AppLinkHelper.makePhoneCall(tech.mobile),
                            ),
                          ),
                          const SizedBox(width: AppDimensions.sm),
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.chat, size: 16),
                              label: const Text('WhatsApp'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF25D366),
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () => AppLinkHelper.openWhatsApp(
                                tech.mobile,
                                'Hello ${tech.name}, dispatch message from MS Service Admin.',
                              ),
                            ),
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
                      Text('Service Specialties', style: AppTextStyles.h4),
                      const Divider(height: AppDimensions.base),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: tech.specialties.map((s) {
                          return Chip(
                            backgroundColor: theme.colorScheme.primaryContainer,
                            label: Text(s, style: TextStyle(color: theme.colorScheme.primary, fontSize: 12)),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppDimensions.base),

                // Allocated Spare Parts in Hand Card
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
                              const Icon(Icons.handyman, size: 20, color: AppColors.primary),
                              const SizedBox(width: 8),
                              Text('Stock in Hand (Spares)', style: AppTextStyles.h4),
                            ],
                          ),
                          TextButton.icon(
                            icon: const Icon(Icons.add, size: 16),
                            label: const Text('Issue Spares'),
                            onPressed: () {
                              final numId = int.tryParse(tech.id.replaceAll(RegExp(r'\D'), '')) ?? 0;
                              showDialog(
                                context: context,
                                builder: (_) => AllocateStockDialog(
                                  preselectedTechnicianId: numId > 0 ? numId : null,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const Divider(height: AppDimensions.base),
                      Builder(
                        builder: (context) {
                          final numId = int.tryParse(tech.id.replaceAll(RegExp(r'\D'), '')) ?? 0;
                          final techStocks = ref
                              .watch(stockControllerProvider)
                              .technicianStocks
                              .where((ts) => ts.technicianId == numId)
                              .toList();

                          if (techStocks.isEmpty) {
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                'No spare parts currently issued to ${tech.name}. Tap "Issue Spares" above to allocate stock.',
                                style: AppTextStyles.caption.copyWith(color: AppColors.textMuted),
                              ),
                            );
                          }

                          return Column(
                            children: techStocks.map((ts) {
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 6),
                                child: Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: AppColors.infoLight.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: const Icon(Icons.inventory_2_outlined, size: 16, color: AppColors.info),
                                    ),
                                    const SizedBox(width: AppDimensions.sm),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(ts.partName, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
                                          Text('SKU: ${ts.partNumber} • ${ts.category}', style: AppTextStyles.caption),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: AppColors.successLight.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
                                      ),
                                      child: Text(
                                        '${ts.quantity} units',
                                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.success, fontSize: 12),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }).toList(),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 2. Assigned Jobs
          techServices.isEmpty
              ? const Center(child: Text('No active or previous jobs found.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  itemCount: techServices.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                  itemBuilder: (context, index) {
                    final srv = techServices[index];
                    return AppCard(
                      onTap: () => Navigator.pushNamed(
                        context,
                        RouteNames.serviceDetail,
                        arguments: srv,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(srv.id, style: AppTextStyles.h4),
                              StatusChip(status: srv.status),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text('Customer: ${srv.customerName}', style: AppTextStyles.subtitle2),
                          Text(srv.serviceType, style: AppTextStyles.caption),
                          Text('Scheduled: ${DateFormatter.formatDate(srv.scheduledDate)} at ${srv.scheduledTime}', style: AppTextStyles.caption),
                        ],
                      ),
                    );
                  },
                ),

          // 3. Attendance
          techAttendance.isEmpty
              ? const Center(child: Text('No attendance records logged.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  itemCount: techAttendance.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                  itemBuilder: (context, index) {
                    final att = techAttendance[index];
                    return AppCard(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(DateFormatter.formatDate(att.date), style: AppTextStyles.h4),
                              if (att.checkIn != null)
                                Text('In: ${att.checkIn} • Out: ${att.checkOut ?? "-"}', style: AppTextStyles.caption),
                            ],
                          ),
                          StatusChip(status: att.status),
                        ],
                      ),
                    );
                  },
                ),

          // 4. Salary
          techSalary.isEmpty
              ? const Center(child: Text('No salary records generated.'))
              : ListView.separated(
                  padding: const EdgeInsets.all(AppDimensions.base),
                  itemCount: techSalary.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                  itemBuilder: (context, index) {
                    final sal = techSalary[index];
                    return AppCard(
                      onTap: () => Navigator.pushNamed(
                        context,
                        RouteNames.salarySlip,
                        arguments: sal,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(sal.month, style: AppTextStyles.h4),
                              Text('Working Days: ${sal.workingDays}', style: AppTextStyles.caption),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                CurrencyFormatter.format(sal.netSalary),
                                style: AppTextStyles.h4.copyWith(color: AppColors.success),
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
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppDimensions.sm + 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.textMuted),
          const SizedBox(width: AppDimensions.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.caption),
                Text(value, style: AppTextStyles.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
