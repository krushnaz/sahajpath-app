import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/digital_blackboard/domain/board_session.dart';

/// Mock mode: the scripted demo has no live tutor, so no board is ever saved. "My boards"
/// shows its empty state.
class MockBoardSessionRepository implements BoardSessionRepository {
  @override
  Future<List<BoardSessionSummary>> list(String studentId) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    return const [];
  }

  @override
  Future<BoardSessionDetail> detail(String studentId, String sessionId) async =>
      throw const Failure(code: 'NOT_FOUND', message: 'Board not found.');
}
