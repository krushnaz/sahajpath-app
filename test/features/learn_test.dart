import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/learn/data/repositories/mock_learn_repository.dart';
import 'package:sahajpath_app/features/learn/domain/entities/learn_entities.dart';
import 'package:sahajpath_app/features/learn/presentation/bloc/learn_cubits.dart';

void main() {
  const id = 'stu_aarav';

  test('learn loads subjects online', () async {
    final cubit = LearnCubit(MockLearnRepository(), id);
    await cubit.load();
    expect(cubit.state.status, LearnStatus.success);
    expect(cubit.state.overview!.subjects, hasLength(6));
  });

  test('offline falls back to downloads, retry recovers', () async {
    final repo = MockLearnRepository(offline: true);
    final cubit = LearnCubit(repo, id);
    await cubit.load();
    expect(cubit.state.status, LearnStatus.offline);
    expect(cubit.state.downloads, hasLength(3));

    repo.offline = false;
    await cubit.load();
    expect(cubit.state.status, LearnStatus.success);
  });

  test('subject chapters count done / in progress / to go', () async {
    final cubit = SubjectCubit(MockLearnRepository(), id, 'science');
    await cubit.load();
    final data = cubit.state.data!;
    expect(data.count(ProgressStatus.done), 3);
    expect(data.count(ProgressStatus.inProgress), 1);
    expect(data.count(ProgressStatus.notStarted), 8);
  });

  test('chapter resumes at the first unfinished lesson', () async {
    final cubit = ChapterCubit(
      MockLearnRepository(),
      id,
      'science',
      'science-ch4',
    );
    await cubit.load();
    final chapter = cubit.state.data!;
    expect(chapter.resumeIndex, 2);
    expect(chapter.lessons[2].title, 'Laws of reflection');
    expect(chapter.practice!.locked, isTrue);
  });

  test('unknown subject is a failure, not a crash', () async {
    final cubit = SubjectCubit(MockLearnRepository(), id, 'nope');
    await cubit.load();
    expect(cubit.state.status, LoadStatus.failure);
  });

  test('search finds lessons, concepts, doubts; filter narrows', () async {
    final cubit = SearchCubit(MockLearnRepository(), id);
    await cubit.search('reflection');
    final r = cubit.state.results;
    expect(r.lessons.map((l) => l.title), [
      'Laws of reflection',
      'Plane mirrors',
    ]);
    expect(r.concepts.map((c) => c.name), [
      'Laws of reflection',
      'Lateral inversion',
    ]);
    expect(r.doubts, hasLength(1));

    cubit.setFilter(SearchFilter.concepts);
    expect(cubit.state.show(SearchFilter.lessons), isFalse);
    expect(cubit.state.show(SearchFilter.concepts), isTrue);

    await cubit.search('');
    expect(cubit.state.query, isEmpty);
    expect(cubit.state.results.isEmpty, isTrue);
  });

  test('search reports offline as a network failure', () async {
    final cubit = SearchCubit(MockLearnRepository(offline: true), id);
    await cubit.search('light');
    expect(cubit.state.failure?.isNetwork, isTrue);
  });
}
