import 'package:flutter/material.dart';

/// The design's "doubt" icon: a rounded square with two text lines.
class DoubtGlyph extends StatelessWidget {
  const DoubtGlyph({super.key, required this.color, this.size = 20});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _DoubtGlyphPainter(color),
    ),
  );
}

class _DoubtGlyphPainter extends CustomPainter {
  _DoubtGlyphPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.09
      ..strokeCap = StrokeCap.round;
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(s * 0.1, s * 0.1, s * 0.8, s * 0.8),
      Radius.circular(s * 0.22),
    );
    canvas
      ..drawRRect(rect, paint)
      ..drawLine(Offset(s * 0.32, s * 0.4), Offset(s * 0.68, s * 0.4), paint)
      ..drawLine(Offset(s * 0.32, s * 0.6), Offset(s * 0.56, s * 0.6), paint);
  }

  @override
  bool shouldRepaint(_DoubtGlyphPainter old) => old.color != color;
}

/// Full-screen corners icon used in the player controls.
class FullscreenGlyph extends StatelessWidget {
  const FullscreenGlyph({super.key, this.size = 22});

  final double size;

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color ?? Colors.white;
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: _FullscreenPainter(color),
      ),
    );
  }
}

class _FullscreenPainter extends CustomPainter {
  _FullscreenPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.09
      ..strokeCap = StrokeCap.round;
    final a = s * 0.1;
    final b = s * 0.9;
    final l = s * 0.28;
    final r = s * 0.12;
    Path corner(Offset start, Offset mid, Offset end) => Path()
      ..moveTo(start.dx, start.dy)
      ..lineTo(mid.dx, mid.dy)
      ..lineTo(end.dx, end.dy);
    canvas
      ..drawPath(corner(Offset(a, a + l), Offset(a, a), Offset(a + l, a)), p)
      ..drawPath(corner(Offset(b - l, a), Offset(b, a), Offset(b, a + l)), p)
      ..drawPath(corner(Offset(a, b - l), Offset(a, b), Offset(a + l, b)), p)
      ..drawPath(corner(Offset(b - l, b), Offset(b, b), Offset(b, b - l)), p)
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(s * 0.3, s * 0.36, s * 0.7, s * 0.64),
          Radius.circular(r * 0.6),
        ),
        p,
      )
      ..drawLine(Offset(s * 0.3, s * 0.5), Offset(s * 0.7, s * 0.5), p);
  }

  @override
  bool shouldRepaint(_FullscreenPainter old) => old.color != color;
}
