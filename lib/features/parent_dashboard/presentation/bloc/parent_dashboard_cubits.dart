import 'package:equatable/equatable.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/entities/parent_dashboard_entities.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/repositories/parent_dashboard_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

class ParentHomeData extends Equatable {
  const ParentHomeData({
    required this.parentName,
    required this.today,
    required this.children,
    required this.selected,
    required this.summary,
  });

  final String parentName;
  final DateTime today;
  final List<Student> children;
  final Student? selected;

  /// Null when the family has no children yet.
  final ChildTodaySummary? summary;

  @override
  List<Object?> get props => [parentName, today, children, selected, summary];
}

/// Parent home: the family's children and the selected child's day.
class ParentHomeCubit extends LoadCubit<ParentHomeData> {
  ParentHomeCubit(this._repository, this._listStudents);

  final ParentDashboardRepository _repository;
  final ListStudents _listStudents;
  String? _selectedId;

  @override
  Future<ParentHomeData> fetch() async {
    final children = await _listStudents();
    final selected =
        children.where((c) => c.id == _selectedId).firstOrNull ??
        children.firstOrNull;
    _selectedId = selected?.id;
    return ParentHomeData(
      parentName: await _repository.parentFirstName(),
      today: await _repository.today(),
      children: children,
      selected: selected,
      summary: selected == null
          ? null
          : await _repository.todaySummary(selected.id),
    );
  }

  Future<void> selectChild(String studentId) async {
    if (studentId == _selectedId) return;
    _selectedId = studentId;
    await load();
  }
}

/// Daily report for one child and date. Without an explicit child (a deep link from the alerts
/// or the evening notification) it shows the family's first child.
class DailyReportCubit extends LoadCubit<DailyReport> {
  DailyReportCubit(
    this._repository,
    this._listStudents, {
    required this.studentId,
    required this.date,
  });

  final ParentDashboardRepository _repository;
  final ListStudents _listStudents;
  final String? studentId;
  final DateTime date;

  @override
  Future<DailyReport> fetch() async {
    var id = studentId;
    if (id == null || id.isEmpty) {
      id = (await _listStudents()).firstOrNull?.id;
    }
    if (id == null) {
      throw const Failure(code: 'NOT_FOUND', message: 'Add a child first.');
    }
    return _repository.dailyReport(id, date);
  }
}

/// Alerts tab.
class ParentAlertsCubit extends LoadCubit<List<ParentAlert>> {
  ParentAlertsCubit(this._repository);

  final ParentDashboardRepository _repository;

  @override
  Future<List<ParentAlert>> fetch() => _repository.alerts();

  Future<void> markAllRead() async {
    final current = state.data;
    if (current == null) return;
    emit(LoadState.success([for (final a in current) a.markRead()]));
    try {
      await _repository.markAlertsRead();
    } on Failure {
      if (!isClosed) emit(LoadState.success(current));
    }
  }

  /// Marks one alert read when the parent opens it (optimistic; a failed save is ignored and
  /// the item shows unread again on the next load).
  Future<void> markRead(String id) async {
    final current = state.data;
    if (current == null) return;
    final alert = current.where((a) => a.id == id).firstOrNull;
    if (alert == null || alert.read) return;
    emit(
      LoadState.success([
        for (final a in current) a.id == id ? a.markRead() : a,
      ]),
    );
    try {
      await _repository.markAlertRead(id);
    } on Failure {
      // Not worth interrupting navigation for.
    }
  }

  /// Returns null on success, or the failure to show.
  Future<Failure?> remind(String studentId) async {
    try {
      await _repository.remindChild(studentId);
      return null;
    } on Failure catch (failure) {
      return failure;
    }
  }
}

/// 8 PM summary preview.
class EveningSummaryCubit extends LoadCubit<EveningSummary> {
  EveningSummaryCubit(this._repository);

  final ParentDashboardRepository _repository;

  @override
  Future<EveningSummary> fetch() => _repository.eveningSummary();
}
