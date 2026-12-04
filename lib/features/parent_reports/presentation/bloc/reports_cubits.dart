import 'package:equatable/equatable.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/parent_reports/domain/entities/report_entities.dart';
import 'package:sahajpath_app/features/parent_reports/domain/repositories/reports_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

/// Filter chips on the Reports tab.
enum ReportFilter {
  all(null),
  daily(StoredReportType.daily),
  weekly(StoredReportType.weekly);

  const ReportFilter(this.type);

  /// History `type` query; null = both.
  final StoredReportType? type;

  bool get showsWeekly => this != daily;
  bool get showsDaily => this != weekly;
}

/// Reports tab read model: the family's children, the selected child's live overview and the
/// stored reports (Full Step 6).
class ReportsTabData extends Equatable {
  const ReportsTabData({
    required this.children,
    required this.selectedChildId,
    required this.overview,
    required this.history,
    required this.filter,
  });

  final List<ReportChild> children;
  final String? selectedChildId;
  final ReportsOverview overview;

  /// Stored reports for the child and filter, newest first; null when they could not be loaded
  /// (the live overview still shows).
  final List<StoredReport>? history;
  final ReportFilter filter;

  /// The child switcher shows only for families with more than one child.
  bool get showChildSwitcher => children.length > 1;

  ReportsTabData copyWith({
    List<StoredReport>? history,
    bool clearHistory = false,
    ReportFilter? filter,
  }) => ReportsTabData(
    children: children,
    selectedChildId: selectedChildId,
    overview: overview,
    history: clearHistory ? null : (history ?? this.history),
    filter: filter ?? this.filter,
  );

  @override
  List<Object?> get props => [
    children,
    selectedChildId,
    overview,
    history,
    filter,
  ];
}

/// Reports tab: child switcher, filter chips, live overview and stored report history.
class ReportsOverviewCubit extends LoadCubit<ReportsTabData> {
  /// Without [_listStudents] there is no child switcher (the server default child is shown).
  ReportsOverviewCubit(this._repository, [this._listStudents]);

  final ReportsRepository _repository;
  final ListStudents? _listStudents;
  String? _childId;
  var _filter = ReportFilter.all;

  @override
  Future<ReportsTabData> fetch() async {
    final students = await _listStudents?.call() ?? const [];
    final children = [
      for (final s in students) ReportChild(id: s.id, name: s.name),
    ];
    final selected =
        children.where((c) => c.id == _childId).firstOrNull ??
        children.firstOrNull;
    final overview = await _repository.overview(childId: selected?.id);
    _childId = selected?.id ?? overview.childId;
    return ReportsTabData(
      children: children,
      selectedChildId: _childId,
      overview: overview,
      history: await _history(),
      filter: _filter,
    );
  }

  Future<List<StoredReport>?> _history() async {
    try {
      return (await _repository.history(
        childId: _childId,
        type: _filter.type,
      )).items;
    } on Failure {
      return null;
    }
  }

  /// Shows another child's reports.
  Future<void> selectChild(String childId) async {
    if (childId == _childId) return;
    _childId = childId;
    await load();
  }

  /// Changes the filter and reloads only the stored history.
  Future<void> setFilter(ReportFilter filter) async {
    final current = state.data;
    if (filter == _filter || current == null) return;
    _filter = filter;
    emit(LoadState.success(current.copyWith(filter: filter)));
    final history = await _history();
    final latest = state.data;
    if (isClosed || latest == null || _filter != filter) return;
    emit(
      LoadState.success(
        latest.copyWith(history: history, clearHistory: history == null),
      ),
    );
  }
}

/// Weekly report screen and its PDF preview (live Step 1 view).
class WeeklyReportCubit extends LoadCubit<WeeklyReport> {
  WeeklyReportCubit(this._repository, this.weekId, {this.childId});

  final ReportsRepository _repository;
  final String weekId;
  final String? childId;

  @override
  Future<WeeklyReport> fetch() =>
      _repository.weeklyReport(weekId, childId: childId);
}

/// One stored report (daily or weekly) and its PDF link.
class StoredReportCubit extends LoadCubit<StoredReport> {
  StoredReportCubit(this._repository, this.reportId);

  final ReportsRepository _repository;
  final String reportId;

  @override
  Future<StoredReport> fetch() => _repository.report(reportId);

  /// The PDF link, or the failure (404 while the server has no PDF).
  Future<({ReportPdfLink? link, Failure? failure})> pdfLink() async {
    try {
      return (link: await _repository.pdfUrl(reportId), failure: null);
    } on Failure catch (failure) {
      return (link: null, failure: failure);
    }
  }
}
