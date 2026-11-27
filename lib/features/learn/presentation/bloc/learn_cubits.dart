import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/learn/domain/entities/learn_entities.dart';
import 'package:sahajpath_app/features/learn/domain/repositories/learn_repository.dart';

enum LearnStatus { loading, success, offline, failure }

class LearnState extends Equatable {
  const LearnState({
    this.status = LearnStatus.loading,
    this.overview,
    this.downloads = const [],
    this.failure,
  });

  final LearnStatus status;
  final LearnOverview? overview;

  /// Shown when offline.
  final List<LessonSummary> downloads;
  final Failure? failure;

  @override
  List<Object?> get props => [status, overview, downloads, failure];
}

/// Learn tab. Falls back to downloaded lessons when the network is unavailable.
class LearnCubit extends Cubit<LearnState> {
  LearnCubit(this._repository, this._studentId) : super(const LearnState());

  final LearnRepository _repository;
  final String _studentId;

  Future<void> load() async {
    emit(const LearnState());
    try {
      final overview = await _repository.overview(_studentId);
      if (!isClosed) {
        emit(LearnState(status: LearnStatus.success, overview: overview));
      }
    } on Failure catch (failure) {
      if (!failure.isNetwork) {
        if (!isClosed) {
          emit(LearnState(status: LearnStatus.failure, failure: failure));
        }
        return;
      }
      List<LessonSummary> downloads;
      try {
        downloads = await _repository.downloads(_studentId);
      } on Failure {
        downloads = const [];
      }
      if (!isClosed) {
        emit(LearnState(status: LearnStatus.offline, downloads: downloads));
      }
    }
  }
}

class SubjectCubit extends LoadCubit<SubjectChapters> {
  SubjectCubit(this._repository, this._studentId, this.subjectId);

  final LearnRepository _repository;
  final String _studentId;
  final String subjectId;

  @override
  Future<SubjectChapters> fetch() => _repository.subject(_studentId, subjectId);
}

class ChapterCubit extends LoadCubit<ChapterDetail> {
  ChapterCubit(
    this._repository,
    this._studentId,
    this.subjectId,
    this.chapterId,
  );

  final LearnRepository _repository;
  final String _studentId;
  final String subjectId;
  final String chapterId;

  @override
  Future<ChapterDetail> fetch() =>
      _repository.chapter(_studentId, subjectId, chapterId);
}

enum SearchFilter { all, lessons, concepts, doubts }

class SearchState extends Equatable {
  const SearchState({
    this.query = '',
    this.filter = SearchFilter.all,
    this.results = const SearchResults(),
    this.loading = false,
    this.failure,
  });

  final String query;
  final SearchFilter filter;
  final SearchResults results;
  final bool loading;
  final Failure? failure;

  bool show(SearchFilter section) =>
      filter == SearchFilter.all || filter == section;

  SearchState copyWith({
    String? query,
    SearchFilter? filter,
    SearchResults? results,
    bool? loading,
    Failure? failure,
  }) => SearchState(
    query: query ?? this.query,
    filter: filter ?? this.filter,
    results: results ?? this.results,
    loading: loading ?? this.loading,
    failure: failure,
  );

  @override
  List<Object?> get props => [query, filter, results, loading, failure];
}

/// Search across lessons, concepts and the child's own doubts. Stale responses are dropped.
class SearchCubit extends Cubit<SearchState> {
  SearchCubit(this._repository, this._studentId) : super(const SearchState());

  final LearnRepository _repository;
  final String _studentId;
  var _request = 0;

  Future<void> search(String query) async {
    final id = ++_request;
    if (query.trim().isEmpty) {
      emit(SearchState(filter: state.filter));
      return;
    }
    emit(state.copyWith(query: query, loading: true));
    try {
      final results = await _repository.search(_studentId, query);
      if (id == _request && !isClosed) {
        emit(state.copyWith(results: results, loading: false));
      }
    } on Failure catch (failure) {
      if (id == _request && !isClosed) {
        emit(state.copyWith(loading: false, failure: failure));
      }
    }
  }

  void setFilter(SearchFilter filter) => emit(state.copyWith(filter: filter));
}
