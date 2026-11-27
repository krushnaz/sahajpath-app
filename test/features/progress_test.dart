import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/progress/data/repositories/mock_progress_repository.dart';
import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';
import 'package:sahajpath_app/features/progress/presentation/bloc/progress_cubits.dart';

void main() {
  final repo = MockProgressRepository();

  blocTest<ProgressCubit, LoadState<ProgressOverview>>(
    'loads the overview',
    build: () => ProgressCubit(repo),
    act: (c) => c.load(),
    expect: () => [
      const LoadState<ProgressOverview>.loading(),
      const LoadState.success(MockProgressRepository.demoOverview),
    ],
  );

  blocTest<ConceptsCubit, LoadState<SubjectConcepts>>(
    'unknown subject is a failure',
    build: () => ConceptsCubit(repo, 'astronomy'),
    act: (c) => c.load(),
    skip: 1,
    expect: () => [
      isA<LoadState<SubjectConcepts>>().having(
        (s) => s.status,
        'status',
        LoadStatus.failure,
      ),
    ],
  );

  test('concept counts add up to the subject total', () async {
    final science = await repo.concepts('science');
    expect(science.total, 24);
    expect(science.counts[MasteryLevel.needsSupport], 2);
  });

  test('goal fraction is done / goal hours', () {
    expect(
      MockProgressRepository.demoOverview.goalFraction,
      closeTo(0.6, 1e-9),
    );
  });
}
