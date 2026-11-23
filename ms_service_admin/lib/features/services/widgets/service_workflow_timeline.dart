import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_dimensions.dart';
import '../../../app/theme/app_text_styles.dart';

class ServiceWorkflowTimeline extends StatelessWidget {
  final String currentStatus;

  const ServiceWorkflowTimeline({super.key, required this.currentStatus});

  static const List<String> _stages = [
    'Pending',
    'Approved',
    'Assigned',
    'On The Way',
    'Arrived',
    'In Progress',
    'Spare Required',
    'Completed',
    'Bill Pending',
    'Paid',
    'Closed',
  ];

  int _getStageIndex(String status) {
    final lower = status.toLowerCase();
    if (lower == 'cancelled') return -1;
    for (int i = 0; i < _stages.length; i++) {
      if (_stages[i].toLowerCase() == lower) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isCancelled = currentStatus.toLowerCase() == 'cancelled';
    final currentIndex = _getStageIndex(currentStatus);

    if (isCancelled) {
      return Container(
        padding: const EdgeInsets.all(AppDimensions.md),
        decoration: BoxDecoration(
          color: AppColors.errorLight,
          borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            const Icon(Icons.cancel_outlined, color: AppColors.error, size: 24),
            const SizedBox(width: AppDimensions.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Service Order Cancelled', style: AppTextStyles.h4.copyWith(color: AppColors.error)),
                  const Text('This service request has been terminated.', style: AppTextStyles.caption),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Service Lifecycle Timeline', style: AppTextStyles.h4),
        const SizedBox(height: AppDimensions.sm),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(_stages.length, (index) {
              final isDone = index < currentIndex;
              final isCurrent = index == currentIndex;

              Color circleColor;
              Color iconColor;
              IconData icon;

              if (isDone) {
                circleColor = AppColors.success;
                iconColor = Colors.white;
                icon = Icons.check;
              } else if (isCurrent) {
                circleColor = theme.colorScheme.primary;
                iconColor = Colors.white;
                icon = Icons.play_arrow;
              } else {
                circleColor = AppColors.border;
                iconColor = AppColors.textMuted;
                icon = Icons.circle;
              }

              return Row(
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: circleColor,
                          shape: BoxShape.circle,
                          boxShadow: isCurrent
                              ? [
                                  BoxShadow(
                                    color: theme.colorScheme.primary.withValues(alpha: 0.4),
                                    blurRadius: 6,
                                  ),
                                ]
                              : null,
                        ),
                        child: Icon(icon, size: 14, color: iconColor),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _stages[index],
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.w500,
                          color: isCurrent
                              ? theme.colorScheme.primary
                              : isDone
                                  ? AppColors.textPrimary
                                  : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                  if (index < _stages.length - 1)
                    Container(
                      width: 24,
                      height: 2,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      color: isDone ? AppColors.success : AppColors.border,
                    ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }
}
