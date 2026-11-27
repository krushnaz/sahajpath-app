import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/onboarding/presentation/pages/splash_page.dart';
import 'package:sahajpath_app/features/onboarding/presentation/pages/welcome_page.dart';

List<RouteBase> onboardingRoutes() => [
  GoRoute(path: Routes.splash, builder: (_, _) => const SplashPage()),
  GoRoute(path: Routes.welcome, builder: (_, _) => const WelcomePage()),
];
