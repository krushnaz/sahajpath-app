import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/features/lesson/domain/repositories/lesson_repositories.dart';

/// `POST /students/:id/activity` with `{ durationSec, lessonId, clientEventId, source }`.
class ActivityRepositoryImpl implements ActivityRepository {
  ActivityRepositoryImpl(this._api, this._studentId);

  final ApiClient _api;
  final String? Function() _studentId;

  /// The API accepts 1-14400 seconds per entry.
  static const maxSeconds = 14400;

  @override
  Future<void> recordLessonTime({
    required String lessonId,
    required Duration watched,
    required String clientEventId,
  }) async {
    final studentId = _studentId();
    if (studentId == null || studentId.isEmpty) {
      throw const Failure.unknown('No child profile is selected.');
    }
    final seconds = watched.inSeconds.clamp(1, maxSeconds);
    await _api.post(
      '/students/${Uri.encodeComponent(studentId)}/activity',
      body: {
        'durationSec': seconds,
        'lessonId': lessonId,
        'clientEventId': clientEventId,
        'source': 'LESSON_VIDEO',
      },
    );
  }
}

/// Mock mode: nothing is recorded.
class NoopActivityRepository implements ActivityRepository {
  @override
  Future<void> recordLessonTime({
    required String lessonId,
    required Duration watched,
    required String clientEventId,
  }) async {}
}
