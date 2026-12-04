import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/assignments/domain/assignment.dart';
import 'package:sahajpath_app/features/practice/data/repositories/mock_practice_repositories.dart';
import 'package:sahajpath_app/features/practice/domain/entities/practice_entities.dart';

/// Demo homework kept in memory (mock mode). The ids open the demo tests.
class MockAssignmentRepository implements AssignmentRepository {
  MockAssignmentRepository({DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final DateTime Function() _now;
  static const _latency = Duration(milliseconds: 200);

  final Map<String, List<Assignment>> _open = {};
  int _next = 1;

  List<Assignment> _openFor(String studentId) =>
      _open.putIfAbsent(studentId, () {
        final today = _now();
        return [
          Assignment(
            id: 'as_demo_1',
            setId: DemoTests.reflectionQuiz,
            title: 'Reflection quiz',
            kind: AssignmentKind.quiz,
            status: AssignmentStatus.assigned,
            assignedBy: Assigner.parent,
            subjectName: 'Science',
            dueAt: DateTime(today.year, today.month, today.day, 19),
            reason: 'Finish before dinner',
          ),
          Assignment(
            id: 'as_demo_2',
            setId: DemoTests.weakDecimals,
            title: 'Decimals practice',
            kind: AssignmentKind.remedial,
            status: AssignmentStatus.assigned,
            assignedBy: Assigner.system,
            subjectName: 'Maths',
            dueAt: DateTime(today.year, today.month, today.day + 2, 23, 59),
            reason: 'A little more practice on Decimals',
          ),
        ];
      });

  @override
  Future<AssignmentList> list(String studentId) async {
    await Future<void>.delayed(_latency);
    final today = _now();
    return AssignmentList(
      open: List.of(_openFor(studentId)),
      recent: [
        Assignment(
          id: 'as_demo_done',
          setId: DemoTests.fractionsHomework,
          title: 'Fractions homework',
          kind: AssignmentKind.homework,
          status: AssignmentStatus.completed,
          assignedBy: Assigner.parent,
          subjectName: 'Maths',
          dueAt: today.subtract(const Duration(days: 1)),
          percent: 80,
          completedAt: today.subtract(const Duration(days: 1)),
        ),
      ],
    );
  }

  @override
  Future<List<PracticeTask>> assignableSets(String studentId) async {
    await Future<void>.delayed(_latency);
    return MockPracticeRepository.demo.all;
  }

  @override
  Future<Assignment> assign(
    String studentId, {
    required String setId,
    DateTime? dueAt,
    String? note,
  }) async {
    await Future<void>.delayed(_latency);
    final open = _openFor(studentId);
    if (open.any((a) => a.setId == setId)) {
      throw const Failure(
        code: 'CONFLICT',
        message: 'This is already given as homework.',
        statusCode: 409,
      );
    }
    final now = _now();
    if (dueAt != null &&
        (dueAt.isBefore(now) ||
            dueAt.isAfter(now.add(const Duration(days: 60))))) {
      throw const Failure(
        code: 'VALIDATION_FAILED',
        message: 'Choose a due date within the next 60 days.',
        statusCode: 422,
      );
    }
    final set = MockPracticeRepository.demo.all.firstWhere(
      (t) => t.id == setId,
      orElse: () => throw const Failure(
        code: 'NOT_FOUND',
        message: 'This practice set was not found.',
        statusCode: 404,
      ),
    );
    final assignment = Assignment(
      id: 'as_mock_${_next++}',
      setId: setId,
      title: set.title,
      kind: switch (set.kind) {
        PracticeKind.test => AssignmentKind.chapterTest,
        PracticeKind.quiz => AssignmentKind.quiz,
        _ => AssignmentKind.homework,
      },
      status: AssignmentStatus.assigned,
      assignedBy: Assigner.parent,
      subjectName: set.subject,
      dueAt: dueAt,
      reason: note?.trim() ?? '',
    );
    open.add(assignment);
    return assignment;
  }

  @override
  Future<void> remove(String studentId, String assignmentId) async {
    await Future<void>.delayed(_latency);
    _openFor(studentId).removeWhere((a) => a.id == assignmentId);
  }
}
