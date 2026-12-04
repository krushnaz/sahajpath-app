import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/break_reminder/break_reminder.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';

/// English copy for the break reminder.
abstract final class BreakReminderStrings {
  static const title = 'Time for a short break';
  static String body(int minutes) =>
      'You have been learning for $minutes minutes. Stand up, stretch, drink some water and rest your eyes for a few minutes.';
  static const ok = 'OK';
}

/// Shows a gentle, dismissable break dialog after [BreakReminder.interval] of continuous use
/// of the child app (FLW-06). Sits above the router (MaterialApp.router `builder`) so it sees
/// every route; time counts only while the app is in the foreground on a child-app route.
/// The dialog waits while the child is in a timed test attempt and shows when they leave it.
class BreakReminderHost extends StatefulWidget {
  const BreakReminderHost({
    super.key,
    required this.router,
    required this.child,
    this.reminder,
    this.loadIntervalMinutes,
  });

  final GoRouter router;
  final Widget child;

  /// Injectable for tests; defaults to a real-clock [BreakReminder].
  final BreakReminder? reminder;

  /// Server `breakAfterMinutes`, loaded once when the child app first opens; null keeps the
  /// 25-minute default (mock mode).
  final Future<int?> Function()? loadIntervalMinutes;

  @override
  State<BreakReminderHost> createState() => _BreakReminderHostState();
}

class _BreakReminderHostState extends State<BreakReminderHost>
    with WidgetsBindingObserver {
  late final BreakReminder _reminder = widget.reminder ?? BreakReminder();
  var _foreground = true;
  var _showing = false;
  var _intervalLoaded = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.router.routerDelegate.addListener(_onRoute);
    WidgetsBinding.instance.addPostFrameCallback((_) => _sync());
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.router.routerDelegate.removeListener(_onRoute);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    _sync();
  }

  /// The delegate notifies before the new configuration settles; read it after the frame.
  void _onRoute() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _sync());

  String get _path {
    try {
      return widget.router.routerDelegate.currentConfiguration.uri.path;
    } on Object {
      return '';
    }
  }

  /// A timed test attempt must not be interrupted.
  static bool _isTestAttempt(String path) =>
      path.startsWith('/test/') && path.endsWith('/attempt');

  void _sync() {
    if (!mounted) return;
    final path = _path;
    final active =
        _foreground && Routes.matchesPrefix(path, Routes.childAppPrefixes);
    _reminder.setActive(active);
    if (active) _loadInterval();
    _timer?.cancel();
    _timer = null;
    final wait = _reminder.timeUntilDue;
    if (wait == null || _showing || _isTestAttempt(path)) return;
    _timer = Timer(wait, _fire);
  }

  Future<void> _loadInterval() async {
    final load = widget.loadIntervalMinutes;
    if (_intervalLoaded || load == null) return;
    _intervalLoaded = true;
    try {
      _reminder.setIntervalMinutes(await load());
      _sync();
    } on Object {
      // Keep the default interval.
    }
  }

  Future<void> _fire() async {
    if (!mounted) return;
    if (!_reminder.check()) {
      _sync();
      return;
    }
    final context = widget.router.routerDelegate.navigatorKey.currentContext;
    if (context == null) {
      _sync();
      return;
    }
    _showing = true;
    final minutes = _reminder.interval.inMinutes;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(
          Icons.self_improvement_rounded,
          color: AppColors.primary,
          size: 36,
        ),
        title: Text(BreakReminderStrings.title, style: AppText.title),
        content: Text(
          BreakReminderStrings.body(minutes),
          style: AppText.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(BreakReminderStrings.ok),
          ),
        ],
      ),
    );
    _showing = false;
    _sync();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
