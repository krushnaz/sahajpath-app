import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/doubt.dart';
import 'package:sahajpath_app/features/lesson/presentation/lesson_strings.dart';

/// Renders a [TutorExplanation] on the digital blackboard: headline, template diagram, steps.
class BoardView extends StatelessWidget {
  const BoardView({super.key, required this.explanation});

  final TutorExplanation explanation;

  @override
  Widget build(BuildContext context) {
    final headline = explanation.board.where((l) => l.large).toList();
    final steps = explanation.board.where((l) => !l.large).toList();
    return Blackboard(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in headline) _ChalkLine(line: line),
          if (explanation.diagram == BoardDiagram.reflection)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: SizedBox(
                height: 104,
                width: double.infinity,
                child: CustomPaint(painter: ReflectionDiagramPainter()),
              ),
            ),
          for (final line in steps)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: _ChalkLine(line: line),
            ),
        ],
      ),
    );
  }
}

class _ChalkLine extends StatelessWidget {
  const _ChalkLine({required this.line});

  final BoardLine line;

  @override
  Widget build(BuildContext context) {
    final base = AppText.chalk.copyWith(fontSize: line.large ? 24 : 18);
    return Text.rich(
      TextSpan(
        children: [
          for (final span in line.spans)
            TextSpan(
              text: span.text,
              style: span.highlight
                  ? base.copyWith(color: AppColors.chalkYellow)
                  : base,
            ),
        ],
      ),
    );
  }
}

/// Template diagram: mirror with hatching, dashed normal, incident (blue) and reflected (green)
/// rays with arrows, the angle arc and chalk labels.
class ReflectionDiagramPainter extends CustomPainter {
  const ReflectionDiagramPainter();

  static const _incident = Color(0xFF9CC3F5);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final mirrorY = h * 0.84;
    final hit = Offset(w * 0.5, mirrorY);
    final rayDx = w * 0.27;
    final rayDy = mirrorY - h * 0.12;
    final from = Offset(hit.dx - rayDx, hit.dy - rayDy);
    final to = Offset(hit.dx + rayDx, hit.dy - rayDy);

    final chalk = Paint()
      ..color = AppColors.chalk
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    // Mirror and hatching.
    canvas.drawLine(
      Offset(w * 0.13, mirrorY),
      Offset(w * 0.87, mirrorY),
      chalk,
    );
    final hatch = Paint()
      ..color = AppColors.chalk
      ..strokeWidth = 1.4;
    for (var x = w * 0.14; x < w * 0.86; x += 12) {
      canvas.drawLine(
        Offset(x, mirrorY + 11),
        Offset(x + 8, mirrorY + 2),
        hatch,
      );
    }

    // Dashed normal.
    final yellow = Paint()
      ..color = AppColors.chalkYellow
      ..strokeWidth = 1.6;
    for (var y = h * 0.02; y < mirrorY; y += 7) {
      canvas.drawLine(
        Offset(hit.dx, y),
        Offset(hit.dx, math.min(y + 4, mirrorY)),
        yellow,
      );
    }

    // Angle arc between the rays.
    final arc = Paint()
      ..color = AppColors.chalkYellow
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final angle = math.atan2(rayDy, rayDx);
    canvas.drawArc(
      Rect.fromCircle(center: hit, radius: 22),
      -math.pi + angle,
      math.pi - 2 * angle,
      false,
      arc,
    );

    // Rays.
    _ray(canvas, from, hit, _incident);
    _ray(canvas, hit, to, AppColors.chalkGreen);

    // Labels.
    _label(
      canvas,
      LessonStrings.normal,
      Offset(hit.dx + 6, 0),
      AppColors.chalkYellow,
      16,
    );
    _label(canvas, 'i', Offset(hit.dx - 26, mirrorY - 52), _incident, 18);
    _label(
      canvas,
      'r',
      Offset(hit.dx + 16, mirrorY - 52),
      AppColors.chalkGreen,
      18,
    );
  }

  void _ray(Canvas canvas, Offset a, Offset b, Color color) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(a, b, paint);
    // Arrow head at the middle, pointing along the ray.
    final mid = Offset.lerp(a, b, 0.55)!;
    final dir = math.atan2(b.dy - a.dy, b.dx - a.dx);
    const len = 9.0;
    for (final side in [-1, 1]) {
      final t = dir + math.pi + side * 0.5;
      canvas.drawLine(
        mid,
        mid + Offset(math.cos(t) * len, math.sin(t) * len),
        paint,
      );
    }
  }

  void _label(Canvas canvas, String text, Offset at, Color color, double size) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: AppText.chalk.copyWith(color: color, fontSize: size),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, at);
  }

  @override
  bool shouldRepaint(ReflectionDiagramPainter oldDelegate) => false;
}
