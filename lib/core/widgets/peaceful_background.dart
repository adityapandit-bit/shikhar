import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Minimal static backdrop for SHIKHAR.
///
/// Flat diagonal gradient between the palette background and secondary
/// surface, plus (unless [quiet] is set) a faint emerald accent ring in the
/// top-right corner. No animation, no glow, zero per-frame cost — the app
/// stays visually consistent without the legacy canvas orbs.
///
/// [tintColor] optionally leans the gradient toward a given hue; [quiet]
/// keeps only the gradient (used on reading-heavy surfaces).
class PeacefulBackground extends StatelessWidget {
  final Widget child;
  final Color? tintColor;
  final bool quiet;

  const PeacefulBackground({
    super.key,
    required this.child,
    this.tintColor,
    this.quiet = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tint = tintColor;

    final Color start;
    final Color end;
    if (isDark) {
      start = tint == null
          ? ShikharPalette.darkBackground
          : Color.lerp(ShikharPalette.darkBackground, tint, 0.12)!;
      end = tint == null
          ? const Color(0xFF0C1711)
          : Color.lerp(const Color(0xFF0C1711), tint, 0.08)!;
    } else {
      start = tint == null
          ? ShikharPalette.lightBackground
          : Color.lerp(ShikharPalette.lightBackground, tint, 0.10)!;
      end = tint == null
          ? ShikharPalette.lightSurfaceMuted
          : Color.lerp(ShikharPalette.lightSurfaceMuted, tint, 0.06)!;
    }

    final accent = isDark ? ShikharPalette.darkPrimary : ShikharPalette.lightPrimary;

    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [start, end],
                ),
              ),
              child: quiet
                  ? null
                  : Stack(
                      children: [
                        // Faint hairline accent — the only decorative element.
                        Positioned(
                          top: -90,
                          right: -70,
                          child: Container(
                            width: 240,
                            height: 240,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: accent.withValues(alpha: 0.10),
                                width: 1.4,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: -34,
                          right: -14,
                          child: Container(
                            width: 120,
                            height: 120,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: accent.withValues(alpha: 0.07),
                                width: 1.2,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
