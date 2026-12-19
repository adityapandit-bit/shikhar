import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'study_theme.dart';

/// The paper the whole app is printed on: a warm wash, two soft art blobs and
/// a few very faint study glyphs. Cheap to paint and it never scrolls away.
class SkinBackdrop extends StatelessWidget {
  const SkinBackdrop({
    super.key,
    required this.child,
    this.glyphs = true,
    this.intensity = 1,
  });

  final Widget child;
  final bool glyphs;
  final double intensity;

  @override
  Widget build(BuildContext context) {
    final palette = StudyTheme.of(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.paper, palette.paperDeep],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -120,
            right: -90,
            child: _Blob(
              color: palette.blossom.withValues(alpha: 0.55 * intensity),
              size: 300,
            ),
          ),
          Positioned(
            top: 260,
            left: -140,
            child: _Blob(
              color: palette.mist.withValues(alpha: 0.5 * intensity),
              size: 320,
            ),
          ),
          Positioned(
            bottom: -150,
            right: -60,
            child: _Blob(
              color: palette.accent.withValues(alpha: 0.07 * intensity),
              size: 340,
            ),
          ),
          if (glyphs)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _GlyphPainter(
                    color: palette.ink.withValues(alpha: 0.045),
                  ),
                ),
              ),
            ),
          child,
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.color, required this.size});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final marks = <_Mark>[
      _Mark('∑', size.width * 0.86, size.height * 0.10, size.width * 0.30),
      _Mark('π', size.width * 0.70, size.height * 0.34, size.width * 0.22),
      _Mark('√', size.width * 0.10, size.height * 0.52, size.width * 0.26),
      _Mark('τ', size.width * 0.30, size.height * 0.78, size.width * 0.18),
      _Mark('Δ', size.width * 0.88, size.height * 0.70, size.width * 0.16),
    ];

    for (final mark in marks) {
      final painter = TextPainter(
        text: TextSpan(
          text: mark.text,
          style: TextStyle(
            color: color,
            fontSize: mark.size,
            fontWeight: FontWeight.w600,
            fontFamily: 'serif',
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      canvas.save();
      canvas.translate(mark.dx, mark.dy);
      canvas.rotate(-0.12);
      painter.paint(canvas, Offset.zero);
      canvas.restore();
    }

    // A single dotted arc, like a sketched compass mark.
    final paint = Paint()
      ..color = color.withValues(alpha: 0.025)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final rect = Rect.fromCircle(
      center: Offset(size.width * 0.12, size.height * 0.16),
      radius: math.min(size.width, size.height) * 0.10,
    );

    for (var i = 0; i < 28; i++) {
      final angle = (i / 28) * math.pi * 2;
      final point = Offset(
        rect.center.dx + rect.width * math.cos(angle),
        rect.center.dy + rect.height * math.sin(angle),
      );
      canvas.drawCircle(point, 1.1, paint);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) => oldDelegate.color != color;
}

class _Mark {
  const _Mark(this.text, this.dx, this.dy, this.size);

  final String text;
  final double dx;
  final double dy;
  final double size;
}
