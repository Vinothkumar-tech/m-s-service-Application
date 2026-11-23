import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimensions.dart';
import '../../app/theme/app_text_styles.dart';

enum AppButtonType { primary, secondary, outlined, text, danger }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonType type;
  final IconData? icon;
  final bool isLoading;
  final bool isFullWidth;
  final double? width;
  final double height;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.type = AppButtonType.primary,
    this.icon,
    this.isLoading = false,
    this.isFullWidth = false,
    this.width,
    this.height = AppDimensions.buttonHeightMd,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    Color getBackgroundColor() {
      switch (type) {
        case AppButtonType.primary:
          return theme.colorScheme.primary;
        case AppButtonType.secondary:
          return theme.colorScheme.secondary;
        case AppButtonType.danger:
          return AppColors.error;
        case AppButtonType.outlined:
        case AppButtonType.text:
          return Colors.transparent;
      }
    }

    Color getForegroundColor() {
      switch (type) {
        case AppButtonType.primary:
        case AppButtonType.secondary:
        case AppButtonType.danger:
          return Colors.white;
        case AppButtonType.outlined:
          return theme.colorScheme.primary;
        case AppButtonType.text:
          return theme.colorScheme.primary;
      }
    }

    BorderSide? getBorder() {
      if (type == AppButtonType.outlined) {
        return BorderSide(color: theme.colorScheme.primary, width: 1.2);
      }
      return null;
    }

    final effectiveChild = isLoading
        ? SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(getForegroundColor()),
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: getForegroundColor()),
                const SizedBox(width: AppDimensions.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.button.copyWith(
                    color: getForegroundColor(),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          );

    final buttonStyle = ElevatedButton.styleFrom(
      backgroundColor: getBackgroundColor(),
      foregroundColor: getForegroundColor(),
      elevation: type == AppButtonType.outlined || type == AppButtonType.text ? 0 : 1,
      side: getBorder(),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.radiusMd),
      ),
      padding: const EdgeInsets.symmetric(horizontal: AppDimensions.base),
    );

    Widget btn;
    if (type == AppButtonType.text) {
      btn = TextButton(
        onPressed: isLoading ? null : onPressed,
        child: effectiveChild,
      );
    } else {
      btn = ElevatedButton(
        style: buttonStyle,
        onPressed: isLoading ? null : onPressed,
        child: effectiveChild,
      );
    }

    if (isFullWidth) {
      return SizedBox(
        width: double.infinity,
        height: height,
        child: btn,
      );
    }

    if (width != null) {
      return SizedBox(
        width: width,
        height: height,
        child: btn,
      );
    }

    return SizedBox(height: height, child: btn);
  }
}
