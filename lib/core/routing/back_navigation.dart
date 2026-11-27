import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';

/// Where the system Back button goes when the current screen has nothing to pop (a tab root or
/// a screen opened with `go`). Returns null to let Android leave the app.
///
/// Rule: Back always ends on a home screen before the app closes.
/// * Child app (any tab or full-screen child page) → Home tab.
/// * Parent app (other tabs, reports, settings) → Parent home → profile chooser.
/// * Child setup / PIN screens → profile chooser.
/// * Home, profile chooser, sign-in and welcome are the last screens: Back exits.
String? backFallback(String location, {required bool isParent}) {
  const lastScreens = {
    Routes.home,
    Routes.profiles,
    Routes.splash,
    Routes.welcome,
    Routes.login,
  };
  if (lastScreens.contains(location)) return null;
  if (location == Routes.verifyOtp) return Routes.login;
  if (location == Routes.parentHome) return Routes.profiles;
  if (Routes.matchesPrefix(location, const ['/parent'])) {
    return Routes.parentHome;
  }
  if (Routes.matchesPrefix(location, const ['/setup', '/profiles'])) {
    return Routes.profiles;
  }
  if (Routes.matchesPrefix(location, Routes.childAppPrefixes)) {
    return Routes.home;
  }
  return isParent ? Routes.profiles : Routes.home;
}

/// Wraps every screen (root [ShellRoute]) and applies [backFallback] when the router itself has
/// nothing to pop.
///
/// Uses [PopScope], not a `BackButtonListener`: on Android 14+ with predictive back (the default
/// for current target SDKs) Flutter reports to Android whether it handles Back. With only a
/// listener, a tab root or a screen opened with `go` reported "not handled", so Android closed
/// the app without ever asking Flutter. Blocking the pop here keeps Back inside Flutter whenever
/// a fallback screen exists; only the last screens let Android leave the app.
///
/// Screens with their own rule (e.g. a confirm dialog) use their own [PopScope]; their route is
/// on top, so they are asked first.
class BackToHomeScope extends StatefulWidget {
  const BackToHomeScope({super.key, required this.child});

  final Widget child;

  @override
  State<BackToHomeScope> createState() => _BackToHomeScopeState();
}

class _BackToHomeScopeState extends State<BackToHomeScope> {
  GoRouter? _router;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final router = GoRouter.of(context);
    if (!identical(router, _router)) {
      _router?.routerDelegate.removeListener(_onRouteChanged);
      _router = router..routerDelegate.addListener(_onRouteChanged);
    }
  }

  @override
  void dispose() {
    _router?.routerDelegate.removeListener(_onRouteChanged);
    super.dispose();
  }

  void _onRouteChanged() {
    if (mounted) setState(() {});
  }

  String get _location => _router!.routerDelegate.currentConfiguration.uri.path;

  String? _target() {
    // Pushed screens (subject → chapter → lesson, reports, settings pages…) are popped normally
    // so Back returns to the previous screen. `currentConfiguration.uri` still reports the base
    // location (e.g. /learn) while pages are pushed on top, so it must not decide alone.
    if (_router!.canPop()) return null;
    final location = _location;
    final target = backFallback(
      location,
      isParent: context.read<SessionCubit>().state.session?.isParent ?? false,
    );
    return target == location ? null : target;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _target() == null, // last screen: let Android leave the app
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final target = _target();
        if (target != null) _router!.go(target);
      },
      child: widget.child,
    );
  }
}
