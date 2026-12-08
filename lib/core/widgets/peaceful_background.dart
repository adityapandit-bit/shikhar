import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Serene, slow-drifting pastel background combining soft glowing orbs
/// with delicate floating sparkles, botanical leaves, and faint study motifs.
///
/// Isolated inside a [RepaintBoundary] so sibling content never repaints unnecessarily,
/// and automatically freezes motion when system `disableAnimations` is enabled.
class PeacefulBackground extends StatefulWidget {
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
  State<PeacefulBackground> createState() => _PeacefulBackgroundState();
}

class _PeacefulBackgroundState extends State<PeacefulBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 28),
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion && _controller.isAnimating) {
      _controller.stop();
      _controller.value = 0.25;
    } else if (!reduceMotion && !_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tint = widget.tintColor;
    final Color topColor;
    final Color midColor;
    final Color bottomColor;
    if (isDark) {
      topColor = tint == null
          ? const Color(0xFF08110D)
          : Color.lerp(const Color(0xFF08110D), tint, 0.16)!;
      midColor = tint == null
          ? const Color(0xFF0B1710)
          : Color.lerp(const Color(0xFF0B1710), tint, 0.08)!;
      bottomColor = const Color(0xFF08110D);
    } else {
      topColor = tint == null
          ? const Color(0xFFF3F8F5)
          : Color.lerp(const Color(0xFFF3F8F5), tint, 0.06)!;
      midColor = tint == null
          ? const Color(0xFFF6FAF8)
          : Color.lerp(const Color(0xFFF6FAF8), tint, 0.03)!;
      bottomColor = const Color(0xFFEDF4EF);
    }

    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [topColor, midColor, bottomColor],
                  ),
                ),
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (_, __) => CustomPaint(
                    painter: _PeacefulCanvasPainter(
                      phase: _controller.value * 2 * math.pi,
                      tint: tint,
                      quiet: widget.quiet,
                      isDark: isDark,
                    ),
                    isComplex: true,
                    willChange: true,
                  ),
                ),
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

enum _MotifKind { sparkle, leaf, openBook, diamond, orbit, plus }

class _FloatingMotif {
  final double baseX;
  final double baseY;
  final double size;
  final double driftX;
  final double driftY;
  final double phaseOffset;
  final double speedMul;
  final double alpha;
  final _MotifKind kind;
  final int paletteSlot;

  const _FloatingMotif({
    required this.baseX,
    required this.baseY,
    required this.size,
    required this.driftX,
    required this.driftY,
    required this.phaseOffset,
    required this.speedMul,
    required this.alpha,
    required this.kind,
    required this.paletteSlot,
  });
}

class _PeacefulCanvasPainter extends CustomPainter {
  final double phase;
  final Color? tint;
  final bool quiet;
  final bool isDark;

  _PeacefulCanvasPainter({
    required this.phase,
    required this.tint,
    required this.quiet,
    required this.isDark,
  });

  static const List<_FloatingMotif> _motifs = [
    _FloatingMotif(
      baseX: 0.12,
      baseY: 0.14,
      size: 13,
      driftX: 16,
      driftY: 12,
      phaseOffset: 0.2,
      speedMul: 1,
      alpha: 0.13,
      kind: _MotifKind.sparkle,
      paletteSlot: 0,
    ),
    _FloatingMotif(
      baseX: 0.86,
      baseY: 0.11,
      size: 20,
      driftX: 18,
      driftY: 16,
      phaseOffset: 1.4,
      speedMul: 1,
      alpha: 0.10,
      kind: _MotifKind.leaf,
      paletteSlot: 1,
    ),
    _FloatingMotif(
      baseX: 0.78,
      baseY: 0.30,
      size: 16,
      driftX: 12,
      driftY: 14,
      phaseOffset: 2.3,
      speedMul: 2,
      alpha: 0.085,
      kind: _MotifKind.openBook,
      paletteSlot: 0,
    ),
    _FloatingMotif(
      baseX: 0.09,
      baseY: 0.42,
      size: 18,
      driftX: 14,
      driftY: 18,
      phaseOffset: 3.1,
      speedMul: 1,
      alpha: 0.09,
      kind: _MotifKind.orbit,
      paletteSlot: 2,
    ),
    _FloatingMotif(
      baseX: 0.90,
      baseY: 0.56,
      size: 11,
      driftX: 15,
      driftY: 13,
      phaseOffset: 4.0,
      speedMul: 2,
      alpha: 0.12,
      kind: _MotifKind.sparkle,
      paletteSlot: 3,
    ),
    _FloatingMotif(
      baseX: 0.16,
      baseY: 0.72,
      size: 19,
      driftX: 16,
      driftY: 14,
      phaseOffset: 5.1,
      speedMul: 1,
      alpha: 0.095,
      kind: _MotifKind.leaf,
      paletteSlot: 1,
    ),
    _FloatingMotif(
      baseX: 0.82,
      baseY: 0.82,
      size: 15,
      driftX: 12,
      driftY: 15,
      phaseOffset: 0.8,
      speedMul: 1,
      alpha: 0.085,
      kind: _MotifKind.diamond,
      paletteSlot: 0,
    ),
    _FloatingMotif(
      baseX: 0.48,
      baseY: 0.22,
      size: 10,
      driftX: 14,
      driftY: 10,
      phaseOffset: 2.8,
      speedMul: 1,
      alpha: 0.08,
      kind: _MotifKind.plus,
      paletteSlot: 2,
    ),
    _FloatingMotif(
      baseX: 0.54,
      baseY: 0.64,
      size: 12,
      driftX: 18,
      driftY: 12,
      phaseOffset: 3.9,
      speedMul: 1,
      alpha: 0.075,
      kind: _MotifKind.sparkle,
      paletteSlot: 0,
    ),
    _FloatingMotif(
      baseX: 0.31,
      baseY: 0.88,
      size: 16,
      driftX: 15,
      driftY: 11,
      phaseOffset: 1.9,
      speedMul: 1,
      alpha: 0.085,
      kind: _MotifKind.openBook,
      paletteSlot: 3,
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final scale = quiet ? 0.52 : 1.0;
    final baseAccent = tint ?? (isDark ? const Color(0xFF35D99A) : const Color(0xFF087F5B));
    final orbPalette = isDark
        ? const <Color>[
            Color(0xFF1FB173), // deep emerald glow
            Color(0xFF173E2A), // dark moss
            Color(0xFF155D42), // pine
            Color(0xFF123325), // forest shadow
          ]
        : <Color>[
            Color.lerp(const Color(0xFF3FA87C), baseAccent, 0.45)!, // emerald mist
            const Color(0xFF7CC6B4), // serene sage/mint
            const Color(0xFF8CB4EE), // tranquil sky blue
            const Color(0xFFF0B79A), // warm sunrise peach
          ];

    final shortest = math.min(size.width, size.height);

    // 1. Soft glowing floating pastel orbs
    _drawOrb(
      canvas,
      center: Offset(
        size.width * 0.14 + math.sin(phase) * 26,
        size.height * 0.12 + math.cos(phase) * 20,
      ),
      radius: shortest * 0.46,
      color: orbPalette[0].withValues(alpha: 0.16 * scale),
    );
    _drawOrb(
      canvas,
      center: Offset(
        size.width * 0.88 + math.cos(phase * 1.0 + 1.2) * 28,
        size.height * 0.28 + math.sin(phase * 1.0 + 0.6) * 24,
      ),
      radius: shortest * 0.40,
      color: orbPalette[1].withValues(alpha: 0.14 * scale),
    );
    _drawOrb(
      canvas,
      center: Offset(
        size.width * 0.22 + math.sin(phase + 2.5) * 24,
        size.height * 0.78 + math.cos(phase + 2.1) * 22,
      ),
      radius: shortest * 0.44,
      color: orbPalette[2].withValues(alpha: 0.14 * scale),
    );
    _drawOrb(
      canvas,
      center: Offset(
        size.width * 0.80 + math.cos(phase + 4.1) * 22,
        size.height * 0.86 + math.sin(phase + 3.4) * 18,
      ),
      radius: shortest * 0.36,
      color: orbPalette[3].withValues(alpha: 0.13 * scale),
    );

    // 2. Subtle floating sparkles, botanical leaves & gentle study motifs
    final motifCount = quiet ? 4 : _motifs.length;
    final motifColors = isDark
        ? [
            baseAccent,
            const Color(0xFF2BD083),
            const Color(0xFF6EE7B7),
            const Color(0xFFA7F3D0),
          ]
        : [
            baseAccent,
            const Color(0xFF2B937A),
            const Color(0xFF4A78C2),
            const Color(0xFFC97B4B),
          ];

    for (var i = 0; i < motifCount; i++) {
      final m = _motifs[i];
      final t = phase * m.speedMul + m.phaseOffset;
      final cx = size.width * m.baseX + math.sin(t) * m.driftX;
      final cy = size.height * m.baseY + math.cos(t * 0.5 + i) * m.driftY;
      final rot = math.sin(phase + m.phaseOffset) * 0.22;
      final color = motifColors[m.paletteSlot].withValues(alpha: m.alpha * scale);

      canvas.save();
      canvas.translate(cx, cy);
      canvas.rotate(rot);
      switch (m.kind) {
        case _MotifKind.sparkle:
          _drawSparkle(canvas, m.size, color);
          break;
        case _MotifKind.leaf:
          _drawLeaf(canvas, m.size, color);
          break;
        case _MotifKind.openBook:
          _drawOpenBook(canvas, m.size, color);
          break;
        case _MotifKind.diamond:
          _drawDiamond(canvas, m.size, color);
          break;
        case _MotifKind.orbit:
          _drawOrbit(canvas, m.size, color);
          break;
        case _MotifKind.plus:
          _drawPlus(canvas, m.size, color);
          break;
      }
      canvas.restore();
    }
  }

  void _drawOrb(
    Canvas canvas, {
    required Offset center,
    required double radius,
    required Color color,
  }) {
    final rect = Rect.fromCircle(center: center, radius: radius);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          color,
          color.withValues(alpha: color.a * 0.35),
          color.withValues(alpha: 0),
        ],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(rect);
    canvas.drawCircle(center, radius, paint);
  }

  void _drawSparkle(Canvas canvas, double r, Color color) {
    final inner = r * 0.24;
    final path = Path()
      ..moveTo(0, -r)
      ..quadraticBezierTo(inner, -inner, r, 0)
      ..quadraticBezierTo(inner, inner, 0, r)
      ..quadraticBezierTo(-inner, inner, -r, 0)
      ..quadraticBezierTo(-inner, -inner, 0, -r)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _drawLeaf(Canvas canvas, double r, Color color) {
    final leaf = Path()
      ..moveTo(0, -r)
      ..quadraticBezierTo(r * 0.85, -r * 0.2, 0, r)
      ..quadraticBezierTo(-r * 0.85, -r * 0.2, 0, -r)
      ..close();
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      leaf,
      Paint()..color = color.withValues(alpha: color.a * 0.55),
    );
    canvas.drawPath(leaf, stroke);
    canvas.drawLine(Offset(0, -r * 0.72), Offset(0, r * 0.95), stroke);
  }

  void _drawOpenBook(Canvas canvas, double r, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final p = Path()
      ..moveTo(0, -r * 0.45)
      ..quadraticBezierTo(-r * 0.55, -r * 0.75, -r, -r * 0.35)
      ..lineTo(-r, r * 0.45)
      ..quadraticBezierTo(-r * 0.55, r * 0.15, 0, r * 0.5)
      ..quadraticBezierTo(r * 0.55, r * 0.15, r, r * 0.45)
      ..lineTo(r, -r * 0.35)
      ..quadraticBezierTo(r * 0.55, -r * 0.75, 0, -r * 0.45)
      ..moveTo(0, -r * 0.45)
      ..lineTo(0, r * 0.5);
    canvas.drawPath(p, paint);
  }

  void _drawDiamond(Canvas canvas, double r, Color color) {
    final p = Path()
      ..moveTo(0, -r * 0.75)
      ..lineTo(r * 0.75, 0)
      ..lineTo(0, r * 0.75)
      ..lineTo(-r * 0.75, 0)
      ..close();
    canvas.drawPath(
      p,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _drawOrbit(Canvas canvas, double r, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3;
    canvas.drawCircle(Offset.zero, r * 0.18, Paint()..color = color);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 1.9, height: r * 0.78),
      paint,
    );
    canvas.save();
    canvas.rotate(math.pi / 3);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: r * 1.9, height: r * 0.78),
      paint,
    );
    canvas.restore();
  }

  void _drawPlus(Canvas canvas, double r, Color color) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(-r * 0.65, 0), Offset(r * 0.65, 0), paint);
    canvas.drawLine(Offset(0, -r * 0.65), Offset(0, r * 0.65), paint);
  }

  @override
  bool shouldRepaint(covariant _PeacefulCanvasPainter oldDelegate) {
    return oldDelegate.phase != phase ||
        oldDelegate.tint != tint ||
        oldDelegate.quiet != quiet ||
        oldDelegate.isDark != isDark;
  }
}
