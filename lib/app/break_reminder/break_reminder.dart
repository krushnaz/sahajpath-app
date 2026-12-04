import 'dart:math' as math;

/// Break reminder timing (FLW-06 breaks), kept free of Flutter so it is unit-tested with an
/// injectable clock. [BreakReminderHost] feeds it foreground/child-app activity and shows the
/// dialog.
///
/// Rules:
/// - only *active* time counts: the app is in the foreground and showing the child app;
/// - being inactive for more than [resetAfter] (default 5 min) starts the count again;
/// - once [interval] of active time has built up, [check] reports the break as due and the
///   count starts again (so the reminder repeats every [interval] of use);
/// - [interval] defaults to 25 min until [setIntervalMinutes] is called with the server's
///   `breakAfterMinutes` (`GET /students/:id/plan/today`).
class BreakReminder {
  BreakReminder({
    DateTime Function()? now,
    this.resetAfter = const Duration(minutes: 5),
    this._interval = defaultInterval,
  }) : _now = now ?? DateTime.now;

  static const defaultInterval = Duration(minutes: 25);

  final DateTime Function() _now;
  final Duration resetAfter;
  Duration _interval;

  /// Active time banked before the current active stretch.
  Duration _banked = Duration.zero;
  DateTime? _activeSince;
  DateTime? _inactiveSince;

  Duration get interval => _interval;
  bool get isActive => _activeSince != null;

  /// Sets the interval from the server value; ignores missing or non-positive values.
  void setIntervalMinutes(int? minutes) {
    if (minutes != null && minutes > 0) _interval = Duration(minutes: minutes);
  }

  /// Call whenever foreground/child-app state may have changed (idempotent).
  void setActive(bool active) {
    final now = _now();
    if (active && _activeSince == null) {
      final since = _inactiveSince;
      if (since != null && now.difference(since) > resetAfter) {
        _banked = Duration.zero;
      }
      _inactiveSince = null;
      _activeSince = now;
    } else if (!active && _activeSince != null) {
      _banked += now.difference(_activeSince!);
      _activeSince = null;
      _inactiveSince = now;
    }
  }

  /// Active time since the last break (or reset).
  Duration get activeTime {
    final since = _activeSince;
    return since == null ? _banked : _banked + _now().difference(since);
  }

  /// Time until the break is due while active; null while inactive.
  Duration? get timeUntilDue => isActive
      ? Duration(
          microseconds: math.max(0, (_interval - activeTime).inMicroseconds),
        )
      : null;

  /// True when a break is due. Reporting it starts the count again.
  bool check() {
    if (!isActive || activeTime < _interval) return false;
    _banked = Duration.zero;
    _activeSince = _now();
    return true;
  }
}
