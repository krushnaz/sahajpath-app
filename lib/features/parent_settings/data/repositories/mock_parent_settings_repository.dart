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
    reports: ReportPreferences(
      dailyEnabled: true,
      weeklyEnabled: true,
      reportHour: 20,
      reportMinute: 0,
    ),
    schedule: StudySchedule(
      dailyGoalHours: 3,
      preferredTime: StudyTimeOfDay.evening,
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
    );
    _settings = _settings.copyWith(profile: updated);
    return updated;
  }

  @override
  Future<void> setDailyReport({required bool enabled}) async {
    await Future<void>.delayed(_latency);
    _settings = _settings.copyWith(
      reports: _settings.reports.copyWith(dailyEnabled: enabled),
    );
  }

  @override
  Future<void> setWeeklyReport({required bool enabled}) async {
    await Future<void>.delayed(_latency);
    _settings = _settings.copyWith(
      reports: _settings.reports.copyWith(weeklyEnabled: enabled),
    );
  }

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
  }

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
