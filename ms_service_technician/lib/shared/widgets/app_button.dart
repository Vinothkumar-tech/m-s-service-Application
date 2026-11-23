import 'package:flutter/material.dart';
import '../../app/theme/app_dimensions.dart';
import '../../app/theme/app_text_styles.dart';

enum AppButtonType { primary, secondary, outline, text, danger }

class AppButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final AppButtonType type;
  final IconData? icon;
  final bool isLoading;
  final bool isFullWidth;
  final double? height;
  final Color? color;

  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.type = AppButtonType.primary,
    this.icon,
    this.isLoading = false,
    this.isFullWidth = false,
    this.height,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final btnHeight = height ?? AppDimensions.buttonHeightMd;

    Widget child = isLoading
        ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          )
        : Row(
            mainAxisSize: isFullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18),
                const SizedBox(width: AppDimensions.sm),
              ],
              Flexible(
                child: Text(
                  label,
                  style: AppTextStyles.button,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
            ],
          );

    Widget button;

    switch (type) {
      case AppButtonType.primary:
        button = ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: color ?? theme.colorScheme.primary,
            foregroundColor: Colors.white,
            minimumSize: Size(isFullWidth ? double.infinity : 88, btnHeight),
          ),
          onPressed: isLoading ? null : onPressed,
          child: child,
        );
        break;

      case AppButtonType.secondary:
        button = ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: color ?? theme.colorScheme.secondary,
            foregroundColor: Colors.white,
            minimumSize: Size(isFullWidth ? double.infinity : 88, btnHeight),
          ),
          onPressed: isLoading ? null : onPressed,
          child: child,
        );
        break;

      case AppButtonType.outline:
        button = OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: color ?? theme.colorScheme.primary,
            side: BorderSide(color: color ?? theme.colorScheme.primary, width: 1.2),
            minimumSize: Size(isFullWidth ? double.infinity : 88, btnHeight),
          ),
          onPressed: isLoading ? null : onPressed,
          child: child,
        );
        break;

      case AppButtonType.text:
        button = TextButton(
          style: TextButton.styleFrom(
            foregroundColor: color ?? theme.colorScheme.primary,
            minimumSize: Size(isFullWidth ? double.infinity : 88, btnHeight),
          ),
          onPressed: isLoading ? null : onPressed,
          child: child,
        );
        break;

      case AppButtonType.danger:
        button = ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.red.shade600,
            foregroundColor: Colors.white,
            minimumSize: Size(isFullWidth ? double.infinity : 88, btnHeight),
          ),
          onPressed: isLoading ? null : onPressed,
          child: child,
        );
        break;
    }

    if (isFullWidth) {
      return SizedBox(width: double.infinity, child: button);
    }
    return button;
  }
}
