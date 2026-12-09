import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Minimal hybrid surface card: white/dark surface, hairline border,
/// 16–20px radius. No gradients, no glow — separation comes from the
/// border and the surface contrast.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? color;
  final double radius;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.margin,
    this.onTap,
    this.color,
    this.radius = 18,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(radius);
    final background = color ?? AppColors.surface;

    Widget content = Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: background,
        borderRadius: borderRadius,
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );

    if (onTap == null) return content;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: borderRadius,
        splashColor: AppColors.primary.withValues(alpha: 0.08),
        highlightColor: AppColors.primary.withValues(alpha: 0.04),
        child: Container(
          margin: margin,
          padding: padding,
          decoration: BoxDecoration(
            color: background,
            borderRadius: borderRadius,
            border: Border.all(color: AppColors.border),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Subtle tinted panel used for section intros, tips and empty-state hints.
class AppTintedPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? tint;
  final double radius;

  const AppTintedPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.tint,
    this.radius = 14,
  });

  @override
  Widget build(BuildContext context) {
    final color = tint ?? AppColors.primaryLight.withValues(
      alpha: AppColors.isDark ? 0.35 : 0.55,
    );

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.18),
        ),
      ),
      child: child,
    );
  }
}
