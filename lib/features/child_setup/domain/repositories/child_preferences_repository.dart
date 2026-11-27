import 'package:sahajpath_app/features/child_setup/domain/entities/learning_preferences.dart';

/// Stores a child's learning preferences. No backend contract exists yet (open question);
/// only the mock implementation is wired.
abstract interface class ChildPreferencesRepository {
  Future<void> save(String studentId, LearningPreferences preferences);

  /// Returns null when nothing has been saved for this child.
  Future<LearningPreferences?> load(String studentId);
}

class SaveLearningPreferences {
  const SaveLearningPreferences(this._repository);
  final ChildPreferencesRepository _repository;

  Future<void> call(String studentId, LearningPreferences preferences) =>
      _repository.save(studentId, preferences);
}
