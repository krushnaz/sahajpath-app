import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/lesson.dart';
import 'package:sahajpath_app/features/lesson/domain/repositories/lesson_repositories.dart';

/// "Lesson complete" screen.
class LessonSummaryCubit extends LoadCubit<LessonSummary> {
  LessonSummaryCubit({required this.lessonId, required this._lessons});

  final String lessonId;
  final LessonRepository _lessons;

  @override
  Future<LessonSummary> fetch() => _lessons.getSummary(lessonId);
}
