import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_dimensions.dart';

class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final BoxBorder? border;
  final bool hasShadow;
  final double? width;
  final double? height;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppDimensions.base),
    this.onTap,
    this.color,
    this.border,
    this.hasShadow = false,
    this.width,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(AppDimensions.radiusLg);
    final cardContent = Container(
      width: width,
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        border: border ?? Border.all(color: AppColors.border, width: 1),
      ),
      child: child,
    );

    return Material(
      color: color ?? Colors.white,
      borderRadius: borderRadius,
      elevation: hasShadow ? AppDimensions.elevationSm : 0,
      shadowColor: Colors.black.withValues(alpha: 0.1),
      child: onTap != null
          ? InkWell(
              onTap: onTap,
              borderRadius: borderRadius,
              child: cardContent,
            )
          : cardContent,
    );
  }
}
