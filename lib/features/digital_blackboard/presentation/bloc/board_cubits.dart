import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/digital_blackboard/domain/board_session.dart';

/// The child's saved boards ("My boards").
class BoardSessionsCubit extends LoadCubit<List<BoardSessionSummary>> {
  BoardSessionsCubit(this._repository, this.studentId);

  final BoardSessionRepository _repository;
  final String studentId;

  @override
  Future<List<BoardSessionSummary>> fetch() => _repository.list(studentId);
}

/// One saved board with its steps (replay).
class BoardReplayCubit extends LoadCubit<BoardSessionDetail> {
  BoardReplayCubit(this._repository, this.studentId, this.sessionId);

  final BoardSessionRepository _repository;
  final String studentId;
  final String sessionId;

  @override
  Future<BoardSessionDetail> fetch() =>
      _repository.detail(studentId, sessionId);
}
