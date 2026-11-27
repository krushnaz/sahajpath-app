import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/onboarding/presentation/widgets/splash_background.dart';

/// Launch screen from the approved design: the SahajPath logo centred on white with soft blue,
/// yellow and green blooms. Shown while the session is restored (at least ~1.5 s, see
/// `SahajpathApp.splashDuration`); the router then moves on.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  /// Logo width as a fraction of the screen width (design: 68%).
  static const logoWidthFactor = 0.68;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return Scaffold(
      body: SplashBackground(
        child: Center(
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (context, t, child) => Opacity(
              opacity: 0.6 + 0.4 * t,
              child: Transform.scale(scale: 0.96 + 0.04 * t, child: child),
            ),
            child: BrandLogo(width: width * logoWidthFactor),
          ),
        ),
      ),
    );
  }
}
