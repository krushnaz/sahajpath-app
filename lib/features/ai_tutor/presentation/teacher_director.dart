import 'package:sahajpath_app/features/ai_tutor/presentation/live_tutor_cubit.dart';
import 'package:sahajpath_app/features/ai_tutor/presentation/sahaj_character.dart';

/// Turns the live conversation into the teacher's animation state.
///
/// Base state from the conversation phase:
///   listening → listening · thinking → thinking · muted → idle
///   speaking  → speaking, alternating with explaining every few seconds (varied gestures)
///   ending    → goodbye
/// One-off reactions, shown for a few seconds over the base state:
///   connected             → greeting (2.5 s, once)
///   safety notice         → encouraging (4 s)
///   child says thanks / "got it" → happy (3 s)
/// `pointing` and `confused` are available in the Rive file for later use.
class TeacherDirector {
  TeacherDirector({DateTime Function()? clock}) : _now = clock ?? DateTime.now;

  final DateTime Function() _now;

  static const greetingFor = Duration(milliseconds: 2500);
  static const encouragingFor = Duration(seconds: 4);
  static const happyFor = Duration(seconds: 3);
  static const speakingSpell = Duration(seconds: 5);
  static const explainingSpell = Duration(seconds: 4);

  static final _thanks = RegExp(
    r'\b(thank|thanks|thank you|got it|understood|i understand|samajh|samjh|samaj gaya|samaj gayi|dhanyavaad|dhanyavad|shukriya)\b',
    caseSensitive: false,
  );

  TeacherState? _transient;
  DateTime? _transientUntil;
  bool _greeted = false;
  String? _lastNotice;
  int _seenLines = 0;
  DateTime? _speakingSince;

  TeacherState stateFor(LiveTutorState s) {
    final now = _now();
    if (s.phase == LivePhase.ending || s.phase == LivePhase.ended) {
      return TeacherState.goodbye;
    }

    // One-off reactions.
    if (s.active && !_greeted) {
      _greeted = true;
      _show(TeacherState.greeting, greetingFor, now);
    }
    if (s.notice != null && s.notice != _lastNotice) {
      _show(TeacherState.encouraging, encouragingFor, now);
    }
    _lastNotice = s.notice;
    for (final line in s.lines.skip(_seenLines)) {
      if (line.fromStudent && _thanks.hasMatch(line.text)) {
        _show(TeacherState.happy, happyFor, now);
      }
    }
    _seenLines = s.lines.length;

    if (_transient != null && now.isBefore(_transientUntil!)) {
      return _transient!;
    }
    _transient = null;

    // Base state from the phase.
    if (s.phase != LivePhase.speaking) _speakingSince = null;
    return switch (s.phase) {
      LivePhase.listening => TeacherState.listening,
      LivePhase.thinking => TeacherState.thinking,
      LivePhase.speaking => _speakingOrExplaining(now),
      _ => TeacherState.idle,
    };
  }

  void _show(TeacherState state, Duration duration, DateTime now) {
    _transient = state;
    _transientUntil = now.add(duration);
  }

  TeacherState _speakingOrExplaining(DateTime now) {
    final since = _speakingSince ??= now;
    final cycle = speakingSpell + explainingSpell;
    final into = now.difference(since).inMilliseconds % cycle.inMilliseconds;
    return into < speakingSpell.inMilliseconds
        ? TeacherState.speaking
        : TeacherState.explaining;
  }
}
