import 'package:flutter/material.dart';
import '../../app/constants/app_enums.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimensions.dart';
import '../../app/theme/app_text_styles.dart';

class DutyStatusBadge extends StatelessWidget {
  final DutyStatus status;
  final VoidCallback? onTap;

  const DutyStatusBadge({
    super.key,
    required this.status,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    IconData icon;

    switch (status) {
      case DutyStatus.onDuty:
        bg = AppColors.successLight;
        fg = AppColors.success;
        icon = Icons.radio_button_checked;
        break;
      case DutyStatus.offDuty:
        bg = AppColors.surfaceVariant;
        fg = AppColors.textMuted;
        icon = Icons.radio_button_off;
        break;
      case DutyStatus.onBreak:
        bg = AppColors.warningLight;
        fg = AppColors.warning;
        icon = Icons.pause_circle_outline;
        break;
    }

    final widget = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppDimensions.radiusFull),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: AppDimensions.xs + 2),
          Text(
            status.displayName,
            style: AppTextStyles.caption.copyWith(
              color: fg,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: AppDimensions.xs),
            Icon(Icons.arrow_drop_down, size: 16, color: fg),
          ],
        ],
      ),
    );

    if (onTap != null) {
      return GestureDetector(onTap: onTap, child: widget);
    }
    return widget;
  }
}
