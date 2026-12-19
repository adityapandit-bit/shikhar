import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/study_theme.dart';

/// ---------------------------------------------------------------------------
/// Brand
/// ---------------------------------------------------------------------------

/// The little summit mark used everywhere: three peaks in a rounded square.
class SummitMark extends StatelessWidget {
  const SummitMark({super.key, this.size = 26, this.color, this.filled = false});

  final double size;
  final Color? color;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);
    final ink = color ?? palette.accent;

    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        color: filled ? ink : Colors.transparent,
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: CustomPaint(
        painter: _PeakPainter(
          color: filled ? Colors.white : ink,
          stroke: filled ? 0 : 1.6,
        ),
      ),
    );
  }
}

class _PeakPainter extends CustomPainter {
  const _PeakPainter({required this.color, required this.stroke});

  final Color color;
  final double stroke;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = stroke == 0 ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round;

    final path = Path()
      ..moveTo(size.width * 0.16, size.height * 0.74)
      ..lineTo(size.width * 0.40, size.height * 0.34)
      ..lineTo(size.width * 0.56, size.height * 0.58)
      ..lineTo(size.width * 0.66, size.height * 0.44)
      ..lineTo(size.width * 0.86, size.height * 0.74)
      ..close();

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_PeakPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.stroke != stroke;
}

class Wordmark extends StatelessWidget {
  const Wordmark({super.key, this.showTagline = true, this.compact = false});

  final bool showTagline;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SummitMark(size: compact ? 18 : 22),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'SHIKHAR',
              style: AppFonts.label(
                size: compact ? 12 : 13.5,
                color: palette.ink,
                spacing: 2.4,
                weight: FontWeight.w800,
              ),
            ),
            if (showTagline) ...[
              const SizedBox(height: 2),
              Text(
                'powered by Ramas Academy',
                style: AppFonts.body(size: 9.5, color: palette.muted),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

/// ---------------------------------------------------------------------------
/// Small pieces
/// ---------------------------------------------------------------------------

class StatPill extends StatelessWidget {
  const StatPill({
    super.key,
    required this.icon,
    required this.value,
    this.color,
    this.soft,
    this.onTap,
  });

  final IconData icon;
  final String value;
  final Color? color;
  final Color? soft;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);
    final tint = color ?? palette.amber;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(99),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(
          color: soft ?? tint.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: tint),
            const SizedBox(width: 5),
            Text(
              value,
              style: AppFonts.heading(size: 12.5, color: tint, weight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class AvatarOrb extends StatelessWidget {
  const AvatarOrb({
    super.key,
    required this.label,
    this.size = 44,
    this.icon,
    this.background,
    this.onTap,
    this.trailingBadge,
  });

  final String label;
  final double size;
  final IconData? icon;
  final Color? background;
  final VoidCallback? onTap;
  final Widget? trailingBadge;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: size,
            width: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: background == null
                  ? const LinearGradient(
                      colors: [Color(0xFFF5A63C), Color(0xFFEF8A2B)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: background,
              borderRadius: BorderRadius.circular(size * 0.34),
            ),
            child: icon != null
                ? Icon(icon, color: Colors.white, size: size * 0.46)
                : Text(
                    label,
                    style: AppFonts.heading(
                      size: size * 0.40,
                      color: Colors.white,
                      weight: FontWeight.w700,
                    ),
                  ),
          ),
          if (trailingBadge != null)
            Positioned(right: -4, bottom: -4, child: trailingBadge!),
        ],
      ),
    );
  }
}

class IconTile extends StatelessWidget {
  const IconTile({
    super.key,
    required this.icon,
    this.color,
    this.soft,
    this.size = 42,
    this.iconSize,
    this.radius = 14,
    this.circular = false,
  });

  final IconData icon;
  final Color? color;
  final Color? soft;
  final double size;
  final double? iconSize;
  final double radius;
  final bool circular;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);
    final tint = color ?? palette.accent;

    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        color: soft ?? tint.withValues(alpha: 0.12),
        borderRadius:
            circular ? BorderRadius.circular(size) : BorderRadius.circular(radius),
      ),
      child: Icon(icon, size: iconSize ?? size * 0.5, color: tint),
    );
  }
}

class TagPill extends StatelessWidget {
  const TagPill({
    super.key,
    required this.text,
    this.color,
    this.background,
    this.icon,
    this.dense = false,
  });

  final String text;
  final Color? color;
  final Color? background;
  final IconData? icon;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);
    final tint = color ?? palette.accent;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: dense ? 9 : 12,
        vertical: dense ? 5 : 7,
      ),
      decoration: BoxDecoration(
        color: background ?? tint.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: dense ? 12 : 13, color: tint),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: AppFonts.label(
              size: dense ? 10 : 10.5,
              color: tint,
              spacing: 1.1,
              weight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class TrackBar extends StatelessWidget {
  const TrackBar({
    super.key,
    required this.value,
    this.color,
    this.track,
    this.height = 8,
    this.radius = 99,
  });

  final double value;
  final Color? color;
  final Color? track;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);
    final clamped = value.isNaN ? 0.0 : value.clamp(0.0, 1.0).toDouble();

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        children: [
          Container(
            height: height,
            color: track ?? palette.hairline,
          ),
          FractionallySizedBox(
            widthFactor: clamped,
            child: Container(
              height: height,
              decoration: BoxDecoration(
                color: color ?? palette.green,
                borderRadius: BorderRadius.circular(radius),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Cards and rows
/// ---------------------------------------------------------------------------

/// Dark panel used for the XP clubs and countdown blocks.
class InkPanel extends StatelessWidget {
  const InkPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 22,
    this.onTap,
    this.tint,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final Color? tint;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);
    final base = tint ?? palette.inkPanel;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                Color.lerp(base, Colors.white, 0.05)!,
                base,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(radius),
            boxShadow: [
              BoxShadow(
                color: palette.ink.withValues(alpha: 0.16),
                blurRadius: 26,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Standard tappable row: icon tile, title, subtitle, chevron.
class ActionRow extends StatelessWidget {
  const ActionRow({
    super.key,
    required this.title,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.iconBackground,
    this.iconWidget,
    this.trailing,
    this.onTap,
    this.titleColor,
    this.dense = false,
    this.progress,
    this.progressColor,
    this.titleStyle,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;
  final Color? iconBackground;
  final Widget? iconWidget;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? titleColor;
  final bool dense;
  final double? progress;
  final Color? progressColor;
  final TextStyle? titleStyle;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: dense ? 10 : 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (iconWidget != null)
                  iconWidget!
                else if (icon != null)
                  IconTile(
                    icon: icon!,
                    color: iconColor,
                    soft: iconBackground,
                    size: dense ? 34 : 38,
                    iconSize: dense ? 17 : 19,
                    radius: 11,
                  ),
                if (icon != null || iconWidget != null) const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: titleStyle ??
                            AppFonts.heading(
                              size: dense ? 14.5 : 15.5,
                              color: titleColor ?? palette.ink,
                              weight: FontWeight.w600,
                            ),
                      ),
                      if (subtitle != null && subtitle!.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppFonts.body(
                            size: dense ? 11.5 : 12.5,
                            color: palette.body,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                trailing ??
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: palette.muted,
                    ),
              ],
            ),
            if (progress != null) ...[
              const SizedBox(height: 10),
              Padding(
                padding: EdgeInsets.only(
                  left: (icon != null || iconWidget != null) ? 51 : 0,
                ),
                child: TrackBar(
                  value: progress!,
                  height: 3,
                  color: progressColor ?? palette.accent,
                  track: palette.hairline,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Row with a toggle on the right, used all over the profile screen.
class SettingRow extends StatelessWidget {
  const SettingRow({
    super.key,
    required this.title,
    required this.value,
    this.subtitle,
    this.icon,
    this.iconColor,
    this.onChanged,
    this.locked = false,
  });

  final String title;
  final String? subtitle;
  final IconData? icon;
  final Color? iconColor;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          if (icon != null) ...[
            IconTile(
              icon: icon!,
              color: iconColor,
              size: 34,
              iconSize: 17,
              radius: 11,
            ),
            const SizedBox(width: 13),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppFonts.heading(
                    size: 14.5,
                    color: palette.ink,
                    weight: FontWeight.w600,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle!,
                    style: AppFonts.body(size: 11.5, color: palette.body),
                  ),
                ],
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: locked ? null : onChanged,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 26),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.hairline),
      ),
      child: Column(
        children: [
          IconTile(icon: icon, size: 46, iconSize: 22, circular: true),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppFonts.heading(size: 15, color: palette.ink),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: AppFonts.body(size: 12.5, color: palette.body),
            ),
          ],
          if (action != null) ...[
            const SizedBox(height: 16),
            action!,
          ],
        ],
      ),
    );
  }
}

class ErrorState extends StatelessWidget {
  const ErrorState({
    super.key,
    required this.message,
    this.onRetry,
  });

  final String message;
  final Future<void> Function()? onRetry;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: GlassCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconTile(
                icon: Icons.error_outline_rounded,
                color: palette.danger,
                size: 46,
                iconSize: 22,
                circular: true,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppFonts.body(size: 13, color: palette.body),
              ),
              if (onRetry != null) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => onRetry!(),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class LoadingState extends StatelessWidget {
  const LoadingState({super.key, this.label});

  final String? label;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 22,
            width: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.2,
              color: palette.accent,
            ),
          ),
          if (label != null) ...[
            const SizedBox(height: 12),
            Text(label!, style: AppFonts.body(size: 12.5, color: palette.body)),
          ],
        ],
      ),
    );
  }
}

/// Back arrow in a soft circle, used by every detail page.
class CircleIconButton extends StatelessWidget {
  const CircleIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.size = 38,
  });

  final IconData icon;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(size),
      child: Container(
        height: size,
        width: size,
        decoration: BoxDecoration(
          color: palette.surface.withValues(alpha: 0.9),
          shape: BoxShape.circle,
          border: Border.all(color: palette.hairline),
        ),
        child: Icon(icon, size: size * 0.5, color: palette.ink),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// Bottom navigation
/// ---------------------------------------------------------------------------

class NavItem {
  const NavItem(this.label, this.icon, this.activeIcon);

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

class AppBottomBar extends StatelessWidget {
  const AppBottomBar({
    super.key,
    required this.index,
    required this.onChanged,
    required this.items,
  });

  final int index;
  final ValueChanged<int> onChanged;
  final List<NavItem> items;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 62,
          child: Row(
            children: [
              for (var i = 0; i < items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onChanged(i),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          i == index ? items[i].activeIcon : items[i].icon,
                          size: 21,
                          color: i == index ? palette.accent : palette.muted,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          items[i].label,
                          style: AppFonts.label(
                            size: 9.5,
                            spacing: 1.1,
                            weight: FontWeight.w700,
                            color: i == index ? palette.accent : palette.muted,
                          ),
                        ),
                        const SizedBox(height: 4),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 3,
                          width: i == index ? 16 : 0,
                          decoration: BoxDecoration(
                            color: palette.accent,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Consistent inner-page scaffolding for the student app.
class StudentPage extends StatelessWidget {
  const StudentPage({
    super.key,
    required this.child,
    this.title,
    this.leading,
    this.actions,
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 28),
    this.bottomBar,
  });

  final Widget child;
  final String? title;
  final Widget? leading;
  final List<Widget>? actions;
  final EdgeInsetsGeometry padding;
  final Widget? bottomBar;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return Scaffold(
      backgroundColor: palette.paper,
      body: AppBackground(
        child: SafeArea(
          bottom: bottomBar == null,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Row(
                  children: [
                    leading ??
                        CircleIconButton(
                          icon: Icons.arrow_back_rounded,
                          onTap: () => Navigator.of(context).maybePop(),
                        ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: title == null
                          ? const Wordmark(compact: true)
                          : Text(
                              title!,
                              style: AppFonts.heading(
                                size: 15,
                                color: palette.ink,
                                weight: FontWeight.w700,
                              ),
                            ),
                    ),
                    ...(actions ?? const <Widget>[]),
                  ],
                ),
              ),
              Expanded(
                child: Padding(padding: padding, child: child),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: bottomBar,
    );
  }
}
