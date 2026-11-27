import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';

/// Circular progress with a centred label ("50%", "72%").
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    this.size = 64,
    this.strokeWidth = 7,
    this.color = AppColors.primary,
    this.trackColor = AppColors.surfaceMuted,
    this.label,
    this.labelStyle,
  });

  /// 0..1
  final double value;
  final double size;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  /// Defaults to the rounded percentage.
  final String? label;
  final TextStyle? labelStyle;

  @override
  Widget build(BuildContext context) {
    final text = label ?? '${(value * 100).round()}%';
    return Semantics(
      label: text,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: _RingPainter(
            value.clamp(0, 1),
            strokeWidth,
            color,
            trackColor,
          ),
          child: Center(
            child: text.isEmpty
                ? null
                : Text(
                    text,
                    style:
                        labelStyle ??
                        AppText.labelSmall.copyWith(
                          fontSize: size * 0.22,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.value, this.stroke, this.color, this.track);

  final double value;
  final double stroke;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, 0, math.pi * 2, false, paint..color = track);
    if (value > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * value,
        false,
        paint..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.value != value || old.color != color || old.track != track;
}

/// Rounded linear progress bar.
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.value,
    this.height = 6,
    this.color = AppColors.primary,
    this.trackColor = AppColors.surfaceMuted,
  });

  final double value;
  final double height;
  final Color color;
  final Color trackColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: LinearProgressIndicator(
        value: value.clamp(0, 1),
        minHeight: height,
        color: color,
        backgroundColor: trackColor,
      ),
    );
  }
}

/// "Step 3 of 6  ▬▬▬───" pill shown top-right during child setup.
class StepPill extends StatelessWidget {
  const StepPill({
    super.key,
    required this.step,
    required this.total,
    required this.label,
  });

  final int step;
  final int total;

  /// Localised "Step 3 of 6".
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppText.caption.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 48,
            child: AppProgressBar(value: step / total, height: 5),
          ),
        ],
      ),
    );
  }
}

/// Carousel page dots: the active page is a wide blue bar.
class PageDots extends StatelessWidget {
  const PageDots({super.key, required this.count, required this.index});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.only(right: 4),
            width: i == index ? 20 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i == index ? AppColors.primary : AppColors.borderStrong,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
      ],
    );
  }
}
