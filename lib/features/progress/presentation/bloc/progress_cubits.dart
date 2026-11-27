import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';
import 'package:sahajpath_app/features/progress/domain/repositories/progress_repository.dart';

class ProgressCubit extends LoadCubit<ProgressOverview> {
  ProgressCubit(this._repository);

  final ProgressRepository _repository;

  @override
  Future<ProgressOverview> fetch() => _repository.overview();
}

class ConceptsCubit extends LoadCubit<SubjectConcepts> {
  ConceptsCubit(this._repository, this.subjectId);

  final ProgressRepository _repository;
  final String subjectId;

  @override
  Future<SubjectConcepts> fetch() => _repository.concepts(subjectId);
}

class TodayPlanCubit extends LoadCubit<TodayPlan> {
  TodayPlanCubit(this._repository);

  final ProgressRepository _repository;

  @override
  Future<TodayPlan> fetch() => _repository.todayPlan();
}
