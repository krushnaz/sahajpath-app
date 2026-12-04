import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/assignments/domain/assignment.dart';
import 'package:sahajpath_app/features/practice/domain/entities/practice_entities.dart';

/// One child's homework list (child Home card, child Homework page, parent Homework page).
class AssignmentsCubit extends LoadCubit<AssignmentList> {
  AssignmentsCubit(this._repository, this.studentId);

  final AssignmentRepository _repository;
  final String studentId;

  @override
  Future<AssignmentList> fetch() => _repository.list(studentId);

  /// Sets the parent can give (the child's visible practice sets).
  Future<List<PracticeTask>> assignableSets() =>
      _repository.assignableSets(studentId);

  /// Parent: gives a set as homework and reloads. Returns the failure to show, or null.
  Future<Failure?> assign({
    required String setId,
    DateTime? dueAt,
    String? note,
  }) => _change(
    () => _repository.assign(studentId, setId: setId, dueAt: dueAt, note: note),
  );

  /// Parent: removes open homework and reloads. Returns the failure to show, or null.
  Future<Failure?> remove(String assignmentId) =>
      _change(() => _repository.remove(studentId, assignmentId));

  Future<Failure?> _change(Future<Object?> Function() action) async {
    try {
      await action();
    } on Failure catch (failure) {
      return failure;
    }
    await refresh();
    return null;
  }

  /// Reloads without the loading skeleton (keeps the list on screen).
  Future<void> refresh() async {
    try {
      final data = await fetch();
      if (!isClosed) emit(LoadState.success(data));
    } on Failure catch (failure) {
      if (!isClosed) emit(LoadState.failure(failure));
    }
  }
}
