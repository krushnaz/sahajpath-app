import 'package:sahajpath_app/features/learn/domain/entities/learn_entities.dart';

/// Curriculum browsing for one child. Only chapters and lessons approved by Master Admin for
/// the child's board, class and medium are returned (enforced by the backend).
abstract interface class LearnRepository {
  /// Throws a network [Failure] when offline.
  Future<LearnOverview> overview(String studentId);

  Future<SubjectChapters> subject(String studentId, String subjectId);

  Future<ChapterDetail> chapter(
    String studentId,
    String subjectId,
    String chapterId,
  );

  Future<SearchResults> search(String studentId, String query);

  /// Lessons saved on this device; available offline.
  Future<List<LessonSummary>> downloads(String studentId);
}
