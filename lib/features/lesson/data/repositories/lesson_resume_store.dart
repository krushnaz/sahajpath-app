import 'package:shared_preferences/shared_preferences.dart';

/// Where each child stopped in each lesson, so reopening a lesson continues from there (FLW-05,
/// on-device until resume points are stored on the backend). Keyed by child and lesson, so
/// siblings on one phone keep their own place.
abstract interface class LessonResumeStore {
  Duration? positionOf(String lessonId);
  Future<void> save(String lessonId, Duration position);
  Future<void> clear(String lessonId);
}

class PrefsLessonResumeStore implements LessonResumeStore {
  PrefsLessonResumeStore(this._prefs, this._studentId);

  final SharedPreferences _prefs;
  final String? Function() _studentId;

  String _key(String lessonId) =>
      'lesson_resume:${_studentId() ?? '-'}:$lessonId';

  @override
  Duration? positionOf(String lessonId) {
    final ms = _prefs.getInt(_key(lessonId));
    return ms == null ? null : Duration(milliseconds: ms);
  }

  @override
  Future<void> save(String lessonId, Duration position) =>
      _prefs.setInt(_key(lessonId), position.inMilliseconds);

  @override
  Future<void> clear(String lessonId) => _prefs.remove(_key(lessonId));
}

/// In-memory store (tests, demo).
class MemoryLessonResumeStore implements LessonResumeStore {
  final _positions = <String, Duration>{};

  @override
  Duration? positionOf(String lessonId) => _positions[lessonId];

  @override
  Future<void> save(String lessonId, Duration position) async =>
      _positions[lessonId] = position;

  @override
  Future<void> clear(String lessonId) async => _positions.remove(lessonId);
}
