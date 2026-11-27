import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';

/// The splash design's soft colour blooms (blue top-left, sun-yellow right, leaf-green bottom)
/// on white, measured from the approved design.
///
/// Keep these values in sync with the Android launch image
/// (`android/app/src/main/res/drawable-nodpi/splash_screen.png`, generated with the same
/// numbers) so the system splash hands over to this screen without a visible jump.
class SplashBackground extends StatelessWidget {
  const SplashBackground({super.key, required this.child});

  final Widget child;

  static const _blooms = [
    _Bloom(Color(0xFFD6E4F6), Offset(0.12, 0.06), 0.75),
    _Bloom(Color(0xFFFFEAC0), Offset(1.00, 0.27), 0.60),
    _Bloom(Color(0xFFDCEDDC), Offset(0.60, 1.02), 0.85),
  ];

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: const _BloomPainter(_blooms), child: child);
  }
}

class _Bloom {
  const _Bloom(this.color, this.center, this.radius);

  final Color color;

  /// Fraction of the screen width (x) and height (y).
  final Offset center;

  /// Fraction of the screen width.
  final double radius;
}

class _BloomPainter extends CustomPainter {
  const _BloomPainter(this.blooms);

  final List<_Bloom> blooms;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..color = AppColors.surface);
    for (final bloom in blooms) {
      final center = Offset(
        bloom.center.dx * size.width,
        bloom.center.dy * size.height,
      );
      final shader =
          RadialGradient(
            colors: [
              bloom.color,
              bloom.color,
              bloom.color.withValues(alpha: 0),
            ],
            stops: const [0, 0.35, 1],
          ).createShader(
            Rect.fromCircle(center: center, radius: bloom.radius * size.width),
          );
      canvas.drawRect(rect, Paint()..shader = shader);
    }
  }

  @override
  bool shouldRepaint(_BloomPainter old) => false;
}
