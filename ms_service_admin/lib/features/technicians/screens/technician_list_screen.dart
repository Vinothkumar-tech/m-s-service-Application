import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/routes/route_names.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/app_link_helper.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_filter_button.dart';
import '../../../shared/widgets/app_search_bar.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../../shared/widgets/status_chip.dart';
import '../controllers/technician_controller.dart';
import '../models/technician_model.dart';

class TechnicianListScreen extends ConsumerStatefulWidget {
  final bool showBackButton;

  const TechnicianListScreen({super.key, this.showBackButton = false});

  @override
  ConsumerState<TechnicianListScreen> createState() => _TechnicianListScreenState();
}

class _TechnicianListScreenState extends ConsumerState<TechnicianListScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _selectedFilter = 'All';

  final List<String> _filters = ['All', 'Active', 'Inactive', 'Lead', 'Senior'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _confirmDelete(TechnicianModel tech) async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Delete Technician',
      message: 'Are you sure you want to remove ${tech.name} from the technician directory?',
      confirmLabel: 'Delete',
      confirmColor: AppColors.error,
    );

    if (confirmed == true && mounted) {
      ref.read(technicianControllerProvider.notifier).deleteTechnician(tech.id);
      SnackbarHelper.showSuccess(context, 'Technician record deleted');
    }
  }

  void _confirmToggleStatus(TechnicianModel tech) async {
    final action = tech.status == 'Active' ? 'Deactivate' : 'Activate';
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: '$action Technician',
      message: 'Are you sure you want to $action ${tech.name}?',
      confirmLabel: action,
      confirmColor: tech.status == 'Active' ? AppColors.warning : AppColors.success,
    );

    if (confirmed == true && mounted) {
      ref.read(technicianControllerProvider.notifier).toggleStatus(tech.id);
      SnackbarHelper.showSuccess(context, '${tech.name} is now ${tech.status == 'Active' ? 'Inactive' : 'Active'}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final technicians = ref.watch(technicianControllerProvider);

    final filtered = technicians.where((t) {
      final matchesSearch = _searchQuery.isEmpty ||
          t.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
          t.mobile.contains(_searchQuery) ||
          t.role.toLowerCase().contains(_searchQuery.toLowerCase());

      if (!matchesSearch) return false;

      if (_selectedFilter == 'All') return true;
      if (_selectedFilter == 'Active') return t.status == 'Active';
      if (_selectedFilter == 'Inactive') return t.status == 'Inactive';
      return t.role.toLowerCase().contains(_selectedFilter.toLowerCase());
    }).toList();

    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Technician Management'),
        automaticallyImplyLeading: widget.showBackButton,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload from Database',
            onPressed: () => ref.read(technicianControllerProvider.notifier).loadTechnicians(),
          ),
          IconButton(
            icon: const Icon(Icons.person_add_alt_1_outlined),
            tooltip: 'Add Technician',
            onPressed: () => Navigator.pushNamed(context, RouteNames.technicianAdd),
          ),
          PopupMenuButton<String>(
            tooltip: 'More Options',
            onSelected: (val) async {
              if (val == 'clear_demo') {
                final confirm = await ConfirmationDialog.show(
                  context: context,
                  title: 'Clear Demo Technicians',
                  message: 'Remove placeholder demo technicians from view and MySQL database?',
                  confirmLabel: 'Clear Demo Techs',
                  confirmColor: AppColors.error,
                );
                if (confirm == true && context.mounted) {
                  await ref.read(technicianControllerProvider.notifier).clearDemoTechnicians();
                  if (context.mounted) {
                    SnackbarHelper.showSuccess(context, 'Demo technicians cleared successfully');
                  }
                }
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'clear_demo',
                child: Row(
                  children: [
                    Icon(Icons.cleaning_services_outlined, size: 18, color: AppColors.error),
                    SizedBox(width: 8),
                    Text('Clear Demo Technicians', style: TextStyle(color: AppColors.error)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.base,
              vertical: AppDimensions.sm + 2,
            ),
            child: Column(
              children: [
                AppSearchBar(
                  controller: _searchController,
                  hintText: 'Search technicians by name, mobile, specialty...',
                  onChanged: (val) {
                    setState(() {
                      _searchQuery = val;
                    });
                  },
                ),
                const SizedBox(height: AppDimensions.sm),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _filters.map((filter) {
                      return AppFilterButton(
                        label: filter,
                        isSelected: _selectedFilter == filter,
                        onTap: () {
                          setState(() {
                            _selectedFilter = filter;
                          });
                        },
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.read(technicianControllerProvider.notifier).loadTechnicians(),
              child: filtered.isEmpty
                  ? const SingleChildScrollView(
                      physics: AlwaysScrollableScrollPhysics(),
                      child: Padding(
                        padding: EdgeInsets.only(top: 80),
                        child: AppEmptyState(
                          title: 'No Technicians Found',
                          description: 'No technician matches current filters.',
                          icon: Icons.handyman_outlined,
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(AppDimensions.base),
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                    itemBuilder: (context, index) {
                      final tech = filtered[index];
                      return AppCard(
                        onTap: () => Navigator.pushNamed(
                          context,
                          RouteNames.technicianDetail,
                          arguments: tech,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 22,
                                  backgroundColor: theme.colorScheme.primaryContainer,
                                  child: Text(
                                    tech.name.substring(0, 1),
                                    style: AppTextStyles.h4.copyWith(color: theme.colorScheme.primary),
                                  ),
                                ),
                                const SizedBox(width: AppDimensions.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tech.name,
                                        style: AppTextStyles.h4,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        '${tech.role} • ${tech.mobile}',
                                        style: AppTextStyles.caption,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusChip(status: tech.status),
                              ],
                            ),
                            const SizedBox(height: AppDimensions.md),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Assigned', style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                                      Text('${tech.assignedServices} Active', style: AppTextStyles.subtitle2.copyWith(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppDimensions.xs),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Completed', style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                                      Text('${tech.completedServices} Jobs', style: AppTextStyles.subtitle2.copyWith(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: AppDimensions.xs),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text('Rating', style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                                      Row(
                                        children: [
                                          const Icon(Icons.star, size: 14, color: AppColors.accent),
                                          const SizedBox(width: 2),
                                          Flexible(child: Text('${tech.rating}', style: AppTextStyles.subtitle2.copyWith(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis)),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: AppDimensions.base),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Flexible(
                                  child: TextButton.icon(
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                      minimumSize: Size.zero,
                                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    icon: Icon(
                                      tech.status == 'Active' ? Icons.pause_circle_outline : Icons.play_circle_outline,
                                      size: 16,
                                    ),
                                    label: Text(
                                      tech.status == 'Active' ? 'Deactivate' : 'Activate',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    onPressed: () => _confirmToggleStatus(tech),
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.phone_outlined, size: 18, color: AppColors.success),
                                      tooltip: 'Call Technician (${tech.mobile})',
                                      padding: const EdgeInsets.all(6),
                                      constraints: const BoxConstraints(),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => AppLinkHelper.makePhoneCall(tech.mobile),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.chat_outlined, size: 18, color: Color(0xFF25D366)),
                                      tooltip: 'WhatsApp Technician',
                                      padding: const EdgeInsets.all(6),
                                      constraints: const BoxConstraints(),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => AppLinkHelper.openWhatsApp(
                                        tech.mobile,
                                        'Hello ${tech.name}, dispatch update from MS Service Admin.',
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.edit_outlined, size: 18),
                                      padding: const EdgeInsets.all(6),
                                      constraints: const BoxConstraints(),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => Navigator.pushNamed(
                                        context,
                                        RouteNames.technicianEdit,
                                        arguments: tech,
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                                      padding: const EdgeInsets.all(6),
                                      constraints: const BoxConstraints(),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () => _confirmDelete(tech),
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
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'fab_add_technician',
        onPressed: () => Navigator.pushNamed(context, RouteNames.technicianAdd),
        backgroundColor: theme.colorScheme.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
