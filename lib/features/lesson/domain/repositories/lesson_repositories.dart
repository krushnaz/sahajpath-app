import 'package:sahajpath_app/features/lesson/domain/entities/doubt.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/lesson.dart';

/// Lesson content, today's study limits and the end-of-lesson summary.
abstract interface class LessonRepository {
  Future<Lesson> getLesson(String lessonId);
  Future<StudyLimits> getStudyLimits();
  Future<LessonSummary> getSummary(String lessonId);
}

/// Doubts asked inside a lesson.
///
/// Contract for the real implementation: the backend applies child-safety filtering to the
/// question and to the model output, grounds the answer in the active child's board, grade,
/// subject, chapter and approved textbook only, and returns the citation it actually used.
/// If retrieval is insufficient it answers with a clarification instead of a citation.
abstract interface class DoubtRepository {
  Future<TutorExplanation> ask(DoubtQuestion question);
}

/// Learning time for progress and parent reports (`POST /students/:id/activity`).
abstract interface class ActivityRepository {
  /// Records [watched] seconds of [lessonId]. [clientEventId] makes a retried call count once.
  Future<void> recordLessonTime({
    required String lessonId,
    required Duration watched,
    required String clientEventId,
  });
}
