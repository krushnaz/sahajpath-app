import 'package:sahajpath_app/features/child_setup/domain/entities/learning_preferences.dart';
import 'package:sahajpath_app/features/child_setup/domain/repositories/child_preferences_repository.dart';

/// In-memory preferences for demo mode (lost on restart).
class MockChildPreferencesRepository implements ChildPreferencesRepository {
  final _store = <String, LearningPreferences>{};

  static const _latency = Duration(milliseconds: 200);

  @override
  Future<void> save(String studentId, LearningPreferences preferences) async {
    await Future<void>.delayed(_latency);
    _store[studentId] = preferences;
  }

  @override
  Future<LearningPreferences?> load(String studentId) async {
    await Future<void>.delayed(_latency);
    return _store[studentId];
  }
}
