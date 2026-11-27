import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/parent_dashboard/data/repositories/mock_parent_dashboard_repository.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/entities/parent_dashboard_entities.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/bloc/parent_dashboard_cubits.dart';
import 'package:sahajpath_app/features/parent_dashboard/presentation/parent_dashboard_strings.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

void main() {
  late MockStudentRepository students;
  late MockParentDashboardRepository repo;
  setUp(() {
    students = MockStudentRepository();
    repo = MockParentDashboardRepository(students);
  });

  test('duration formats like the design', () {
    expect(ParentDashboardStrings.duration(112), '1 h 52 m');
    expect(ParentDashboardStrings.duration(180), '3 h');
    expect(ParentDashboardStrings.duration(40), '40 m');
  });

  test('reports are scoped to the family: another child id is rejected', () {
    expect(
      repo.dailyReport('stu_other_family', DateTime(2026, 11, 23)),
      throwsA(isA<Failure>().having((f) => f.code, 'code', 'NOT_FOUND')),
    );
  });

  blocTest<ParentHomeCubit, LoadState<ParentHomeData>>(
    'loads the first child and switches to another',
    build: () => ParentHomeCubit(repo, ListStudents(students)),
    act: (c) async {
      await c.load();
      await c.selectChild(DemoStudents.anya.id);
    },
    verify: (c) {
      final data = c.state.data!;
      expect(data.parentName, 'Neha');
      expect(data.children.map((s) => s.name), ['Aarav', 'Anya']);
      expect(data.selected!.id, DemoStudents.anya.id);
      expect(data.summary!.studiedMinutes, 40);
    },
  );

  blocTest<ParentHomeCubit, LoadState<ParentHomeData>>(
    'a family with no children has no summary',
    build: () => ParentHomeCubit(
      MockParentDashboardRepository(MockStudentRepository(seed: [])),
      ListStudents(MockStudentRepository(seed: [])),
    ),
    act: (c) => c.load(),
    verify: (c) {
      expect(c.state.data!.selected, isNull);
      expect(c.state.data!.summary, isNull);
    },
  );

  blocTest<DailyReportCubit, LoadState<DailyReport>>(
    'without a child id the first child is reported',
    build: () => DailyReportCubit(
      repo,
      ListStudents(students),
      studentId: null,
      date: DateTime(2026, 11, 23),
    ),
    act: (c) => c.load(),
    verify: (c) {
      expect(c.state.data!.childName, 'Aarav');
      expect(c.state.data!.learnt, hasLength(3));
    },
  );

  blocTest<ParentAlertsCubit, LoadState<List<ParentAlert>>>(
    'mark all read',
    build: () => ParentAlertsCubit(repo),
    act: (c) async {
      await c.load();
      await c.markAllRead();
    },
    verify: (c) => expect(c.state.data!.every((a) => a.read), isTrue),
  );
}
