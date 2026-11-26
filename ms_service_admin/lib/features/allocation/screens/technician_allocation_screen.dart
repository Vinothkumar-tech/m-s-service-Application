import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';
import '../../../core/helpers/snackbar_helper.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../services/controllers/service_controller.dart';
import '../../services/models/service_model.dart';
import '../../technicians/controllers/technician_controller.dart';
import '../../notifications/controllers/notification_controller.dart';

class TechnicianAllocationScreen extends ConsumerStatefulWidget {
  final ServiceModel service;

  const TechnicianAllocationScreen({super.key, required this.service});

  @override
  ConsumerState<TechnicianAllocationScreen> createState() => _TechnicianAllocationScreenState();
}

class _TechnicianAllocationScreenState extends ConsumerState<TechnicianAllocationScreen> {
  String? _selectedTechnicianId;
  String? _selectedTechnicianName;
  late DateTime _scheduledDate;
  late String _scheduledTime;

  final List<String> _timeSlots = [
    '09:00 AM',
    '10:30 AM',
    '12:00 PM',
    '02:00 PM',
    '03:30 PM',
    '05:00 PM',
  ];

  @override
  void initState() {
    super.initState();
    _selectedTechnicianId = widget.service.technicianId;
    _selectedTechnicianName = widget.service.technicianName;
    _scheduledDate = widget.service.scheduledDate;
    _scheduledTime = widget.service.scheduledTime;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(technicianControllerProvider.notifier).loadTechnicians();
    });
  }

  void _handleAssign() {
    if (_selectedTechnicianId == null || _selectedTechnicianName == null) {
      SnackbarHelper.showError(context, 'Please select a technician first');
      return;
    }

    ref.read(serviceControllerProvider.notifier).assignTechnician(
          serviceId: widget.service.id,
          technicianId: _selectedTechnicianId!,
          technicianName: _selectedTechnicianName!,
          scheduledDate: _scheduledDate,
          scheduledTime: _scheduledTime,
        );

    ref.read(notificationControllerProvider.notifier).addNotification(
          title: 'Technician Allocated',
          message: '$_selectedTechnicianName assigned to ${widget.service.customerName} for ${widget.service.serviceType}.',
          category: 'Service',
          relatedEntityId: widget.service.id,
          relatedEntityType: 'service',
        );

    SnackbarHelper.showSuccess(
      context,
      'Service successfully allocated to $_selectedTechnicianName',
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final srv = widget.service;
    final allTechnicians = ref.watch(technicianControllerProvider);
    final activeTechs = allTechnicians.where((t) => t.status == 'Active').toList()
      ..sort((a, b) => a.assignedServices.compareTo(b.assignedServices)); // Free technicians first!
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(srv.technicianId != null ? 'Reassign Technician' : 'Allocate Technician'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppDimensions.base),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Job Summary Card
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(srv.id, style: AppTextStyles.h4.copyWith(color: theme.colorScheme.primary)),
                      StatusChip(status: srv.status),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  Text(srv.customerName, style: AppTextStyles.h3),
                  Text('Mobile: ${srv.customerMobile}', style: AppTextStyles.bodySmall),
                  Text('Address: ${srv.customerAddress}', style: AppTextStyles.caption),
                  const Divider(height: AppDimensions.base),
                  Row(
                    children: [
                      const Icon(Icons.build_circle_outlined, size: 16, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Text('Service: ${srv.serviceType}', style: AppTextStyles.bodyMedium),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.report_problem_outlined, size: 16, color: AppColors.textMuted),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Complaint: ${srv.description}',
                          style: AppTextStyles.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Date & Slot Selection
            AppCard(
              padding: const EdgeInsets.all(AppDimensions.base),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Schedule Service Date & Time', style: AppTextStyles.h4),
                  const Divider(height: AppDimensions.base),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.calendar_today_outlined, size: 16),
                          label: Text(DateFormatter.formatDate(_scheduledDate)),
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _scheduledDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(const Duration(days: 60)),
                            );
                            if (picked != null) {
                              setState(() => _scheduledDate = picked);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppDimensions.sm),
                  const Text('Select Time Slot', style: AppTextStyles.caption),
                  const SizedBox(height: AppDimensions.xs),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _timeSlots.map((slot) {
                      final isSelected = _scheduledTime == slot;
                      return ChoiceChip(
                        label: Text(slot),
                        selected: isSelected,
                        onSelected: (val) {
                          if (val) setState(() => _scheduledTime = slot);
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppDimensions.base),

            // Available Technicians List
            Text('Available Field Technicians', style: AppTextStyles.h4),
            const SizedBox(height: AppDimensions.xs),
            RadioGroup<String>(
              groupValue: _selectedTechnicianId,
              onChanged: (val) {
                if (val != null) {
                  final tech = activeTechs.firstWhere((t) => t.id == val);
                  setState(() {
                    _selectedTechnicianId = tech.id;
                    _selectedTechnicianName = tech.name;
                  });
                }
              },
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: activeTechs.length,
                separatorBuilder: (_, _) => const SizedBox(height: AppDimensions.sm),
                itemBuilder: (context, index) {
                  final tech = activeTechs[index];
                  final isSelected = _selectedTechnicianId == tech.id;

                  return AppCard(
                    onTap: () {
                      setState(() {
                        _selectedTechnicianId = tech.id;
                        _selectedTechnicianName = tech.name;
                      });
                    },
                    color: isSelected ? theme.colorScheme.primaryContainer.withValues(alpha: 0.3) : Colors.white,
                    border: Border.all(
                      color: isSelected ? theme.colorScheme.primary : AppColors.border,
                      width: isSelected ? 2 : 1,
                    ),
                    child: Row(
                      children: [
                        Radio<String>(
                          value: tech.id,
                          visualDensity: VisualDensity.compact,
                        ),
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Text(
                            tech.name.substring(0, 1),
                            style: AppTextStyles.h4.copyWith(color: theme.colorScheme.primary),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.sm),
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
                                '${tech.role} • ${tech.experience}',
                                style: AppTextStyles.caption,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Specialties: ${tech.specialties.join(", ")}',
                                style: AppTextStyles.caption.copyWith(color: theme.colorScheme.primary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: tech.assignedServices == 0
                                    ? AppColors.successLight
                                    : AppColors.warningLight,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: tech.assignedServices == 0
                                      ? AppColors.success
                                      : AppColors.warning,
                                ),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  tech.assignedServices == 0
                                      ? 'FREE'
                                      : '${tech.assignedServices} Active',
                                  style: AppTextStyles.caption.copyWith(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 9.5,
                                    color: tech.assignedServices == 0
                                        ? AppColors.success
                                        : AppColors.warning,
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.star, size: 14, color: AppColors.accent),
                              const SizedBox(width: 2),
                              Text('${tech.rating}', style: AppTextStyles.caption.copyWith(fontWeight: FontWeight.bold)),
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
          const SizedBox(height: AppDimensions.xl),

            AppButton(
              label: srv.technicianId != null ? 'Reassign Technician' : 'Confirm Assignment',
              icon: Icons.assignment_turned_in_outlined,
              isFullWidth: true,
              onPressed: _handleAssign,
            ),
            const SizedBox(height: AppDimensions.base),
          ],
        ),
      ),
    );
  }
}
