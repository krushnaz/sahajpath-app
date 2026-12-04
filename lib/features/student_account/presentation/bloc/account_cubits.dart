import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/student_account/domain/entities/account_entities.dart';
import 'package:sahajpath_app/features/student_account/domain/repositories/student_account_repository.dart';

/// "My profile".
class AccountProfileCubit extends LoadCubit<AccountProfile> {
  AccountProfileCubit(this._repository, this.studentId);

  final StudentAccountRepository _repository;
  final String studentId;

  @override
  Future<AccountProfile> fetch() => _repository.profile(studentId);

  /// Optimistic toggle; reverts if the save fails.
  Future<void> setTutorVoice(bool enabled) async {
    final current = state.data;
    if (current == null) return;
    emit(LoadState.success(current.copyWith(tutorVoice: enabled)));
    try {
      await _repository.setTutorVoice(studentId, enabled: enabled);
    } on Failure {
      if (!isClosed) emit(LoadState.success(current));
    }
  }
}

/// "Achievements".
class AchievementsCubit extends LoadCubit<AchievementsOverview> {
  AchievementsCubit(this._repository, this.studentId);

  final StudentAccountRepository _repository;
  final String studentId;

  @override
  Future<AchievementsOverview> fetch() => _repository.achievements(studentId);
}

/// "Notifications".
class AccountNotificationsCubit extends LoadCubit<List<AccountNotification>> {
  AccountNotificationsCubit(this._repository, this.studentId);

  final StudentAccountRepository _repository;
  final String studentId;

  @override
  Future<List<AccountNotification>> fetch() =>
      _repository.notifications(studentId);

  Future<void> markAllRead() async {
    final current = state.data;
    if (current == null) return;
    emit(LoadState.success([for (final n in current) n.markRead()]));
    try {
      await _repository.markAllNotificationsRead(studentId);
    } on Failure {
      if (!isClosed) emit(LoadState.success(current));
    }
  }

  /// Marks one notification read when the child opens it (optimistic; a failed save is
  /// ignored and the item shows unread again on the next load).
  Future<void> markRead(String id) async {
    final current = state.data;
    if (current == null) return;
    final item = current.where((n) => n.id == id).firstOrNull;
    if (item == null || item.read) return;
    emit(
      LoadState.success([
        for (final n in current) n.id == id ? n.markRead() : n,
      ]),
    );
    try {
      await _repository.markNotificationRead(studentId, id);
    } on Failure {
      // Not worth interrupting navigation for.
    }
  }
}

enum InterestsStatus { loading, ready, failure, saving, saved }

class InterestsState extends Equatable {
  const InterestsState({
    this.status = InterestsStatus.loading,
    this.settings,
    this.failure,
  });

  final InterestsStatus status;
  final InterestsSettings? settings;
  final Failure? failure;

  @override
  List<Object?> get props => [status, settings, failure];
}

/// "My interests": edit interests and per-subject Love / Tough, then save.
class InterestsCubit extends Cubit<InterestsState> {
  InterestsCubit(this._repository, this.studentId)
    : super(const InterestsState());

  final StudentAccountRepository _repository;
  final String studentId;

  Future<void> load() async {
    emit(const InterestsState());
    try {
      final settings = await _repository.interests(studentId);
      emit(InterestsState(status: InterestsStatus.ready, settings: settings));
    } on Failure catch (failure) {
      emit(InterestsState(status: InterestsStatus.failure, failure: failure));
    }
  }

  void toggleInterest(String id) {
    final s = state.settings;
    if (s == null) return;
    final next = {...s.selected};
    if (!next.remove(id)) next.add(id);
    emit(
      InterestsState(
        status: InterestsStatus.ready,
        settings: s.copyWith(selected: next),
      ),
    );
  }

  /// Tapping the active feeling again clears it.
  void setFeeling(String subject, SubjectFeeling feeling) {
    final s = state.settings;
    if (s == null) return;
    emit(
      InterestsState(
        status: InterestsStatus.ready,
        settings: s.copyWith(
          subjects: [
            for (final p in s.subjects)
              p.subject == subject
                  ? p.copyWith(
                      p.feeling == feeling ? SubjectFeeling.none : feeling,
                    )
                  : p,
          ],
        ),
      ),
    );
  }

  Future<void> save() async {
    final s = state.settings;
    if (s == null || state.status == InterestsStatus.saving) return;
    emit(InterestsState(status: InterestsStatus.saving, settings: s));
    try {
      await _repository.saveInterests(studentId, s);
      emit(InterestsState(status: InterestsStatus.saved, settings: s));
    } on Failure catch (failure) {
      emit(
        InterestsState(
          status: InterestsStatus.ready,
          settings: s,
          failure: failure,
        ),
      );
    }
  }
}
