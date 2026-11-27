import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';

/// Learning progress for the active child. Mastery and plans are computed on the backend from
/// lesson, check and test events; implementations throw `Failure`.
abstract interface class ProgressRepository {
  Future<ProgressOverview> overview();

  Future<SubjectConcepts> concepts(String subjectId);

  Future<TodayPlan> todayPlan();
}
