import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/parent_settings/domain/entities/parent_settings_entities.dart';
import 'package:sahajpath_app/features/parent_settings/domain/repositories/parent_settings_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';

// ── Settings tab ───────────────────────────────────────────────────────────────

class ParentSettingsView extends Equatable {
  const ParentSettingsView({
    required this.settings,
    required this.children,
    this.childDeletions = const {},
  });

  final ParentSettings settings;
  final List<Student> children;

  /// Children scheduled for deletion, by student id (from `GET /students`, overridden by this
  /// session's requests and cancels).
  final Map<String, ChildDeletion> childDeletions;

  ParentSettingsView copyWith(ParentSettings settings) => ParentSettingsView(
    settings: settings,
    children: children,
    childDeletions: childDeletions,
  );

  ParentSettingsView withChildDeletions(Map<String, ChildDeletion> deletions) =>
      ParentSettingsView(
        settings: settings,
        children: children,
        childDeletions: deletions,
      );

  @override
  List<Object?> get props => [settings, children, childDeletions];
}

/// Pending deletions of [children], by id (see [effectiveChildDeletion]).
Map<String, ChildDeletion> _pendingDeletions(
  List<Student> children,
  Map<String, ChildDeletion?> sessionChanges,
) => {
  for (final c in children) c.id: ?effectiveChildDeletion(c, sessionChanges),
};

class ParentSettingsCubit extends LoadCubit<ParentSettingsView> {
  ParentSettingsCubit(this._repository, this._listStudents);

  final ParentSettingsRepository _repository;
  final ListStudents _listStudents;

  @override
  Future<ParentSettingsView> fetch() async {
    final results = await Future.wait([
      _repository.settings(),
      _listStudents(),
    ]);
    return ParentSettingsView(
      settings: results[0] as ParentSettings,
      children: results[1] as List<Student>,
      childDeletions: _pendingDeletions(
        results[1] as List<Student>,
        _repository.childDeletions(),
      ),
    );
  }

  /// Cancels the pending account deletion (`DELETE /parents/me/deletion-request`); returns the
  /// failure to show, or null.
  Future<Failure?> cancelAccountDeletion() async {
    if (state.data == null) return null;
    try {
      await _repository.cancelAccountDeletion();
      final current = state.data;
      if (!isClosed && current != null) {
        emit(
          LoadState.success(
            current.copyWith(
              current.settings.copyWith(
                profile: current.settings.profile.withDeletionRequestedAt(null),
              ),
            ),
          ),
        );
      }
      return null;
    } on Failure catch (failure) {
      return failure;
    }
  }

  /// Cancels a child's pending deletion; returns the failure to show, or null.
  Future<Failure?> cancelChildDeletion(String studentId) async {
    if (state.data == null) return null;
    try {
      await _repository.cancelChildDeletion(studentId);
      refreshChildDeletions();
      return null;
    } on Failure catch (failure) {
      return failure;
    }
  }

  /// Reloads in place (no loading state), e.g. after the account deletion was requested on
  /// another page. A failure keeps what is shown.
  Future<void> refresh() async {
    try {
      final data = await fetch();
      if (!isClosed) emit(LoadState.success(data));
    } on Failure {
      // Keep the current settings.
    }
  }

  /// Re-reads the session's child deletions (after the child profile page changed one).
  void refreshChildDeletions() {
    final current = state.data;
    if (isClosed || current == null) return;
    emit(
      LoadState.success(
        current.withChildDeletions(
          _pendingDeletions(current.children, _repository.childDeletions()),
        ),
      ),
    );
  }

  /// Saves the parent profile (`PATCH /parents/me`); returns the failure to show, or null.
  Future<Failure?> updateProfile({
    String? name,
    String? email,
    String? language,
  }) async {
    final before = state.data;
    if (before == null) return null;
    try {
      final profile = await _repository.updateProfile(
        name: name,
        email: email,
        language: language,
      );
      if (!isClosed) {
        final current = state.data ?? before;
        emit(
          LoadState.success(
            current.copyWith(current.settings.copyWith(profile: profile)),
          ),
        );
      }
      return null;
    } on Failure catch (failure) {
      return failure;
    }
  }

  /// Saves a preferences change (`PUT /parents/me/preferences`). Report settings change at once
  /// (optimistic); the saved preferences then replace them. Reverts and returns the failure
  /// (400 invalid value, 404 unknown child) if saving fails.
  Future<Failure?> savePreferences(PreferencesUpdate update) async {
    final before = state.data;
    if (before == null) return null;
    final prefs = before.settings.preferences;
    emit(
      LoadState.success(
        before.copyWith(
          before.settings.copyWith(
            preferences: ParentPreferences(
              reports: update.applyTo(prefs.reports),
              children: prefs.children,
            ),
          ),
        ),
      ),
    );
    try {
      final saved = await _repository.updatePreferences(update);
      if (!isClosed) {
        final current = state.data ?? before;
        emit(
          LoadState.success(
            current.copyWith(current.settings.copyWith(preferences: saved)),
          ),
        );
      }
      return null;
    } on Failure catch (failure) {
      if (!isClosed) emit(LoadState.success(before));
      return failure;
    }
  }
}

// ── Privacy & data ─────────────────────────────────────────────────────────────

class PrivacyView extends Equatable {
  const PrivacyView({required this.privacy, required this.childNames});

  final PrivacySettings privacy;
  final List<String> childNames;

  PrivacyView copyWith(PrivacySettings privacy) =>
      PrivacyView(privacy: privacy, childNames: childNames);

  @override
  List<Object?> get props => [privacy, childNames];
}

class PrivacyCubit extends LoadCubit<PrivacyView> {
  PrivacyCubit(this._repository, this._listStudents);

  final ParentSettingsRepository _repository;
  final ListStudents _listStudents;

  @override
  Future<PrivacyView> fetch() async {
    final results = await Future.wait([_repository.privacy(), _listStudents()]);
    return PrivacyView(
      privacy: results[0] as PrivacySettings,
      childNames: [for (final s in results[1] as List<Student>) s.name],
    );
  }

  Future<Failure?> setKeepTutorChats(bool keep) async {
    final before = state.data;
    if (before == null) return null;
    emit(
      LoadState.success(
        before.copyWith(before.privacy.copyWith(keepTutorChats: keep)),
      ),
    );
    try {
      await _repository.setKeepTutorChats(keep: keep);
      return null;
    } on Failure catch (failure) {
      if (!isClosed) emit(LoadState.success(before));
      return failure;
    }
  }

  Future<Failure?> withdrawConsent() async {
    final before = state.data;
    if (before == null) return null;
    try {
      final consent = await _repository.withdrawConsent();
      if (!isClosed) {
        emit(
          LoadState.success(
            before.copyWith(before.privacy.copyWith(consent: consent)),
          ),
        );
      }
      return null;
    } on Failure catch (failure) {
      return failure;
    }
  }
}

// ── Child profile (parent view) ────────────────────────────────────────────────

class ChildProfileView extends Equatable {
  const ChildProfileView({
    required this.student,
    required this.details,
    this.deletion,
  });

  final Student student;
  final ChildDetails details;

  /// The pending deletion of this child's data; null when none is known (session only).
  final ChildDeletion? deletion;

  ChildProfileView withDeletion(ChildDeletion? deletion) =>
      ChildProfileView(student: student, details: details, deletion: deletion);

  @override
  List<Object?> get props => [student, details, deletion];
}

class ChildProfileCubit extends LoadCubit<ChildProfileView> {
  ChildProfileCubit(this._repository, this._listStudents, this.studentId);

  final ParentSettingsRepository _repository;
  final ListStudents _listStudents;
  final String studentId;

  @override
  Future<ChildProfileView> fetch() async {
    final students = await _listStudents();
    final student = students.where((s) => s.id == studentId).firstOrNull;
    // Only the parent's own children are listed, so another family's id is "not found".
    if (student == null) {
      throw const Failure(
        code: 'NOT_FOUND',
        message: 'This profile is not available.',
        statusCode: 404,
      );
    }
    final details = await _repository.childDetails(studentId);
    return ChildProfileView(
      student: student,
      details: details,
      deletion: effectiveChildDeletion(student, _repository.childDeletions()),
    );
  }

  /// Schedules deletion of this child's data (cancellable for [deletionGraceDays]); returns the
  /// failure to show, or null.
  Future<Failure?> requestDeletion() =>
      _change(() async => _repository.requestChildDeletion(studentId));

  /// Cancels this child's pending deletion; returns the failure to show, or null.
  Future<Failure?> cancelDeletion() => _change(() async {
    await _repository.cancelChildDeletion(studentId);
    return null;
  });

  Future<Failure?> _change(Future<ChildDeletion?> Function() call) async {
    if (state.data == null) return null;
    try {
      final deletion = await call();
      final current = state.data;
      if (!isClosed && current != null) {
        emit(LoadState.success(current.withDeletion(deletion)));
      }
      return null;
    } on Failure catch (failure) {
      return failure;
    }
  }
}

// ── Reset child PIN (set + confirm) ────────────────────────────────────────────

enum PinStage { enter, confirm }

class ResetPinState extends Equatable {
  const ResetPinState({
    this.stage = PinStage.enter,
    this.first = '',
    this.current = '',
    this.mismatch = false,
    this.busy = false,
    this.done = false,
    this.failure,
  });

  static const length = 4;

  final PinStage stage;
  final String first;
  final String current;
  final bool mismatch;
  final bool busy;
  final bool done;
  final Failure? failure;

  ResetPinState copyWith({
    PinStage? stage,
    String? first,
    String? current,
    bool? mismatch,
    bool? busy,
    bool? done,
    Failure? failure,
  }) => ResetPinState(
    stage: stage ?? this.stage,
    first: first ?? this.first,
    current: current ?? this.current,
    mismatch: mismatch ?? this.mismatch,
    busy: busy ?? this.busy,
    done: done ?? this.done,
    failure: failure,
  );

  @override
  List<Object?> get props => [
    stage,
    first,
    current,
    mismatch,
    busy,
    done,
    failure,
  ];
}

/// Parent resets a child's 4-digit PIN: type it, type it again, then save.
class ResetPinCubit extends Cubit<ResetPinState> {
  ResetPinCubit(this._setPin, this.studentId) : super(const ResetPinState());

  final SetStudentPin _setPin;
  final String studentId;

  void addDigit(String digit) {
    if (state.busy || state.done) return;
    if (state.current.length >= ResetPinState.length) return;
    final current = state.current + digit;
    emit(state.copyWith(current: current, mismatch: false));
    if (current.length < ResetPinState.length) return;
    if (state.stage == PinStage.enter) {
      emit(ResetPinState(stage: PinStage.confirm, first: current));
    } else if (current != state.first) {
      emit(state.copyWith(current: '', mismatch: true));
    } else {
      _save(current);
    }
  }

  void backspace() {
    if (state.busy || state.current.isEmpty) return;
    emit(
      state.copyWith(
        current: state.current.substring(0, state.current.length - 1),
      ),
    );
  }

  Future<void> _save(String pin) async {
    emit(state.copyWith(busy: true));
    try {
      await _setPin(studentId, pin);
      emit(state.copyWith(busy: false, done: true));
    } on Failure catch (failure) {
      // Start again so the parent re-enters both PINs.
      emit(ResetPinState(failure: failure));
    }
  }
}

// ── Delete account ─────────────────────────────────────────────────────────────

class DeleteAccountState extends Equatable {
  const DeleteAccountState({
    this.names = const [],
    this.confirmText = '',
    this.busy = false,
    this.deleted = false,
    this.failure,
  });

  /// The word the parent must type to enable deletion.
  static const confirmWord = 'DELETE';

  /// Parent first name followed by the children's names.
  final List<String> names;
  final String confirmText;
  final bool busy;
  final bool deleted;
  final Failure? failure;

  bool get canDelete => !busy && confirmText.trim() == confirmWord;

  DeleteAccountState copyWith({
    List<String>? names,
    String? confirmText,
    bool? busy,
    bool? deleted,
    Failure? failure,
  }) => DeleteAccountState(
    names: names ?? this.names,
    confirmText: confirmText ?? this.confirmText,
    busy: busy ?? this.busy,
    deleted: deleted ?? this.deleted,
    failure: failure,
  );

  @override
  List<Object?> get props => [names, confirmText, busy, deleted, failure];
}

class DeleteAccountCubit extends Cubit<DeleteAccountState> {
  DeleteAccountCubit(this._repository, this._listStudents)
    : super(const DeleteAccountState());

  final ParentSettingsRepository _repository;
  final ListStudents _listStudents;

  /// Loads the household names shown in the warning. Failure here is not fatal: the copy
  /// falls back to a generic sentence.
  Future<void> load() async {
    try {
      final results = await Future.wait([
        _repository.settings(),
        _listStudents(),
      ]);
      final settings = results[0] as ParentSettings;
      final children = results[1] as List<Student>;
      if (!isClosed) {
        emit(
          state.copyWith(
            names: [
              settings.profile.firstName,
              for (final c in children) c.name,
            ],
          ),
        );
      }
    } on Failure {
      // Keep the generic copy.
    }
  }

  void setConfirmText(String value) => emit(state.copyWith(confirmText: value));

  Future<void> delete() async {
    if (!state.canDelete) return;
    emit(state.copyWith(busy: true));
    try {
      await _repository.deleteAccount();
      emit(state.copyWith(busy: false, deleted: true));
    } on Failure catch (failure) {
      emit(state.copyWith(busy: false, failure: failure));
    }
  }
}
