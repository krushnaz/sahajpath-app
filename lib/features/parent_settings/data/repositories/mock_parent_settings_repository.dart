import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/parent_settings/domain/entities/parent_settings_entities.dart';
import 'package:sahajpath_app/features/parent_settings/domain/repositories/parent_settings_repository.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';

/// In-memory settings for the demo parent (Neha Sharma). State lasts for the app session.
class MockParentSettingsRepository implements ParentSettingsRepository {
  static const _latency = Duration(milliseconds: 250);

  var _settings = const ParentSettings(
    profile: ParentProfile(
      name: 'Neha Sharma',
      phone: '+919876543210',
      email: 'neha@example.com',
      language: 'en',
      childrenCount: 2,
    ),
    preferences: ParentPreferences(
      reports: ReportPreferences.defaults,
      children: [
        ChildStudySchedule(
          studentId: 'stu_aarav',
          name: 'Aarav',
          dailyGoalMinutes: 180,
          studyDays: [1, 2, 3, 4, 5],
          studyHour: 17,
          studyMinute: 0,
        ),
        ChildStudySchedule(
          studentId: 'stu_anya',
          name: 'Anya',
          dailyGoalMinutes: 60,
          studyDays: [],
        ),
      ],
    ),
  );

  var _privacy = PrivacySettings(
    consent: ConsentRecord(
      noticeVersion: 'v1.0',
      acceptedAt: DateTime(2026, 11, 18, 9, 42),
    ),
    dataRegion: 'India',
    voiceRetentionDays: 30,
    keepTutorChats: true,
  );

  /// Set once [deleteAccount] succeeds (visible to tests).
  bool deletionRequested = false;

  @override
  Future<ParentSettings> settings() async {
    await Future<void>.delayed(_latency);
    return _settings;
  }

  @override
  Future<ParentProfile> updateProfile({
    String? name,
    String? email,
    String? language,
  }) async {
    await Future<void>.delayed(_latency);
    final p = _settings.profile;
    final trimmedEmail = email?.trim();
    final updated = ParentProfile(
      name: name?.trim() ?? p.name,
      phone: p.phone,
      email: trimmedEmail == null
          ? p.email
          : (trimmedEmail.isEmpty ? null : trimmedEmail),
      language: language ?? p.language,
      childrenCount: p.childrenCount,
      memberSince: p.memberSince,
      deletionRequestedAt: p.deletionRequestedAt,
    );
    _settings = _settings.copyWith(profile: updated);
    return updated;
  }

  @override
  Future<ParentPreferences> updatePreferences(PreferencesUpdate update) async {
    await Future<void>.delayed(_latency);
    final current = _settings.preferences;
    final children = [...current.children];
    for (final c in update.children) {
      final i = children.indexWhere((s) => s.studentId == c.studentId);
      if (i < 0) throw _notFound;
      final goal = c.dailyGoalMinutes;
      if (goal != null && (goal < 5 || goal > 240)) throw _invalid;
      if (c.studyDays?.any((d) => d < 1 || d > 7) ?? false) throw _invalid;
      final prev = children[i];
      final days = c.studyDays ?? prev.studyDays;
      final hour = c.clearStudyTime ? null : (c.studyHour ?? prev.studyHour);
      final minute = c.clearStudyTime
          ? null
          : (c.studyMinute ?? prev.studyMinute);
      // Like the server: no days or no time clears the schedule.
      final cleared = days.isEmpty || hour == null;
      children[i] = ChildStudySchedule(
        studentId: prev.studentId,
        name: prev.name,
        dailyGoalMinutes: goal ?? prev.dailyGoalMinutes,
        studyDays: cleared
            ? const []
            : ([
                ...{...days},
              ]..sort()),
        studyHour: cleared ? null : hour,
        studyMinute: cleared ? null : minute,
      );
    }
    final saved = ParentPreferences(
      reports: update.applyTo(current.reports),
      children: children,
    );
    _settings = _settings.copyWith(preferences: saved);
    return saved;
  }

  static const _notFound = Failure(
    code: 'NOT_FOUND',
    message: 'Child not found.',
    statusCode: 404,
  );
  static const _invalid = Failure(
    code: 'VALIDATION_ERROR',
    message: 'Please check the values and try again.',
    statusCode: 400,
  );

  @override
  Future<PrivacySettings> privacy() async {
    await Future<void>.delayed(_latency);
    return _privacy;
  }

  @override
  Future<void> setKeepTutorChats({required bool keep}) async {
    await Future<void>.delayed(_latency);
    _privacy = _privacy.copyWith(keepTutorChats: keep);
  }

  @override
  Future<ConsentRecord> withdrawConsent() async {
    await Future<void>.delayed(_latency);
    final withdrawn = ConsentRecord(
      noticeVersion: _privacy.consent.noticeVersion,
      acceptedAt: _privacy.consent.acceptedAt,
      withdrawnAt: DateTime.now(),
    );
    _privacy = _privacy.copyWith(consent: withdrawn);
    return withdrawn;
  }

  @override
  Future<void> deleteAccount() async {
    await Future<void>.delayed(_latency);
    deletionRequested = true;
    // Idempotent like the server: a second request keeps the first date.
    final p = _settings.profile;
    if (p.deletionRequestedAt == null) {
      _settings = _settings.copyWith(
        profile: p.withDeletionRequestedAt(DateTime.now()),
      );
    }
  }

  @override
  Future<bool> cancelAccountDeletion() async {
    await Future<void>.delayed(_latency);
    final pending = _settings.profile.deletionRequestedAt != null;
    deletionRequested = false;
    _settings = _settings.copyWith(
      profile: _settings.profile.withDeletionRequestedAt(null),
    );
    return pending;
  }

  final _childDeletions = <String, ChildDeletion?>{};

  @override
  Future<ChildDeletion> requestChildDeletion(String studentId) async {
    await Future<void>.delayed(_latency);
    final now = DateTime.now();
    return _childDeletions[studentId] ??= ChildDeletion(
      studentId: studentId,
      requestedAt: now,
      dueAt: now.add(deletionGraceDuration),
    );
  }

  @override
  Future<void> cancelChildDeletion(String studentId) async {
    await Future<void>.delayed(_latency);
    _childDeletions[studentId] = null;
  }

  @override
  Map<String, ChildDeletion?> childDeletions() =>
      Map.unmodifiable(_childDeletions);

  @override
  Future<ChildDetails> childDetails(String studentId) async {
    await Future<void>.delayed(_latency);
    return switch (studentId) {
      _ when studentId == DemoStudents.aarav.id => ChildDetails(
        fullName: 'Aarav Sharma',
        joinedOn: DateTime(2026, 11, 18),
        dailyGoalHours: 3,
      ),
      _ when studentId == DemoStudents.anya.id => ChildDetails(
        fullName: 'Anya Sharma',
        joinedOn: DateTime(2026, 11, 18),
        dailyGoalHours: 1,
      ),
      _ => ChildDetails(
        fullName: '',
        joinedOn: DateTime.now(),
        dailyGoalHours: 1,
      ),
    };
  }
}
