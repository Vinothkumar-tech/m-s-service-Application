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
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_filter_button.dart';
import '../../../shared/widgets/app_search_bar.dart';
import '../../../shared/widgets/status_chip.dart';
import '../controllers/job_controller.dart';

class JobListScreen extends ConsumerStatefulWidget {
  final bool showBackButton;

  const JobListScreen({super.key, this.showBackButton = false});

  @override
  ConsumerState<JobListScreen> createState() => _JobListScreenState();
}

class _JobListScreenState extends ConsumerState<JobListScreen> {
  String _selectedFilter = 'All';
  String _searchQuery = '';
  final _searchController = TextEditingController();

  final List<String> _filters = [
    'All',
    'Assigned',
    'On The Way',
    'In Progress',
    'Spare Required',
    'Completed',
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allJobs = ref.watch(jobControllerProvider);

    final filtered = allJobs.where((j) {
      final matchesFilter =
          _selectedFilter == 'All' || j.status.toLowerCase() == _selectedFilter.toLowerCase();
      final q = _searchQuery.toLowerCase();
      final matchesQuery = q.isEmpty ||
          j.customerName.toLowerCase().contains(q) ||
          j.serviceType.toLowerCase().contains(q) ||
          j.id.toLowerCase().contains(q) ||
          j.customerAddress.toLowerCase().contains(q);
      return matchesFilter && matchesQuery;
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('My Service Jobs'),
        automaticallyImplyLeading: widget.showBackButton,
      ),
      body: Column(
        children: [
          // Search & Filter header
          Container(
            color: Colors.white,
            padding: const EdgeInsets.all(AppDimensions.base),
            child: Column(
              children: [
                AppSearchBar(
                  controller: _searchController,
                  hintText: 'Search customer, address, or ID...',
                  onChanged: (val) => setState(() => _searchQuery = val),
                  onClear: () => setState(() => _searchQuery = ''),
                ),
                const SizedBox(height: AppDimensions.md),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _filters.map((filter) {
                      final count = filter == 'All'
                          ? allJobs.length
                          : allJobs.where((j) => j.status.toLowerCase() == filter.toLowerCase()).length;
                      return Padding(
                        padding: const EdgeInsets.only(right: AppDimensions.sm),
                        child: AppFilterButton(
                          label: filter,
                          count: count,
                          isSelected: _selectedFilter == filter,
                          onTap: () => setState(() => _selectedFilter = filter),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          // Job List
          Expanded(
            child: filtered.isEmpty
                ? const AppEmptyState(
                    title: 'No Jobs Found',
                    description: 'No service assignments match your current filter.',
                    icon: Icons.assignment_turned_in_outlined,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(AppDimensions.base),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                    itemBuilder: (context, index) {
                      final job = filtered[index];
                      return AppCard(
                        onTap: () => Navigator.pushNamed(
                          context,
                          RouteNames.jobDetail,
                          arguments: job,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      Text(job.id, style: AppTextStyles.h4),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary.withValues(alpha: 0.1),
                                            borderRadius: BorderRadius.circular(4),
                                            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                                          ),
                                          child: Text(
                                            job.customerId.isNotEmpty
                                                ? job.customerId
                                                : 'CUST-${job.id.replaceAll(RegExp(r'\D'), '')}',
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: AppColors.primary,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusChip(status: job.status),
                              ],
                            ),
                            const SizedBox(height: AppDimensions.xs),
                            Text(
                              job.serviceType,
                              style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Expanded(
                                  child: Row(
                                    children: [
                                      const Icon(Icons.person_outline, size: 16, color: AppColors.textSecondary),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          job.customerName,
                                          style: AppTextStyles.bodySmall,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.schedule, size: 14, color: AppColors.textMuted),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          '${DateFormatter.formatShortDate(job.scheduledDate)}, ${job.scheduledTime}',
                                          style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(Icons.location_on_outlined, size: 16, color: AppColors.error),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    job.customerAddress,
                                    style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppDimensions.md),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    'Total: ${CurrencyFormatter.format(job.totalAmount)}',
                                    style: AppTextStyles.h4.copyWith(color: AppColors.primary),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.phone, color: AppColors.success, size: 18),
                                      tooltip: 'Call Customer (${job.customerPhone})',
                                      padding: const EdgeInsets.all(4),
                                      constraints: const BoxConstraints(),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () {
                                        AppLinkHelper.makePhoneCall(job.customerPhone);
                                      },
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      icon: const Icon(Icons.chat, color: Color(0xFF25D366), size: 18),
                                      tooltip: 'WhatsApp Customer',
                                      padding: const EdgeInsets.all(4),
                                      constraints: const BoxConstraints(),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () {
                                        AppLinkHelper.openWhatsApp(
                                          job.customerPhone,
                                          'Hello ${job.customerName}, this is regarding your ${job.serviceType} service call (#${job.id}).',
                                        );
                                      },
                                    ),
                                    const SizedBox(width: 4),
                                    IconButton(
                                      icon: const Icon(Icons.navigation_outlined, color: AppColors.info, size: 18),
                                      tooltip: 'Navigate with GPS',
                                      padding: const EdgeInsets.all(4),
                                      constraints: const BoxConstraints(),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () {
                                        AppLinkHelper.launchExternalUrl(
                                          'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(job.customerAddress)}',
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
