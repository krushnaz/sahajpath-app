import 'package:equatable/equatable.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/student_home/domain/entities/home_overview.dart';
import 'package:sahajpath_app/features/student_home/domain/repositories/home_repository.dart';

enum GreetingPeriod { morning, afternoon, evening }

/// Home data plus the greeting period (computed from an injectable clock so it is testable).
class HomeView extends Equatable {
  const HomeView({required this.overview, required this.period});

  final HomeOverview overview;
  final GreetingPeriod period;

  @override
  List<Object?> get props => [overview, period];
}

class HomeCubit extends LoadCubit<HomeView> {
  HomeCubit(this._repository, this._studentId, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  final HomeRepository _repository;
  final String _studentId;
  final DateTime Function() _now;

  static GreetingPeriod periodFor(DateTime time) => time.hour < 12
      ? GreetingPeriod.morning
      : time.hour < 17
      ? GreetingPeriod.afternoon
      : GreetingPeriod.evening;

  @override
  Future<HomeView> fetch() async => HomeView(
    overview: await _repository.overview(_studentId),
    period: periodFor(_now()),
  );
}
