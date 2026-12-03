import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/features/parent_settings/domain/entities/parent_settings_entities.dart';
import 'package:sahajpath_app/features/parent_settings/domain/repositories/parent_settings_repository.dart';

/// Parent settings against the backend (docs/API_DOCUMENTATION.md, "Parent — /parents/me"):
///   GET   /parents/me      -> ParentProfile { id, name, phone, email, language, childrenCount, createdAt }
///   PATCH /parents/me      -> ParentProfile   body { name?, email? ("" clears), language? }
///   GET   /consents        -> { items: [{ id, documentVersion, scope, acceptedAt }] }
///   GET   /students/:id    -> Student (name, dailyGoalMinutes)
///   POST  /parents/me/deletion-request -> ParentProfile (records the request; staff finish
///         deletion within 30 days — the automated workflow is ACC-07, Full phase)
///
/// Report/schedule preferences, chat retention and consent withdrawal have no endpoint yet:
/// preferences stay in memory for the session and consent withdrawal fails with
/// `NOT_AVAILABLE` rather than pretending to succeed.
class ParentSettingsRepositoryImpl implements ParentSettingsRepository {
  ParentSettingsRepositoryImpl(this._api);

  final ApiClient _api;

  var _reports = const ReportPreferences(
    dailyEnabled: true,
    weeklyEnabled: true,
    reportHour: 20,
    reportMinute: 0,
  );
  static const _schedule = StudySchedule(
    dailyGoalHours: 1,
    preferredTime: StudyTimeOfDay.evening,
  );
  var _keepTutorChats = true;

  static const notAvailable = Failure(
    code: 'NOT_AVAILABLE',
    message: 'This is not available yet. Please contact support.',
  );

  @override
  Future<ParentSettings> settings() async => ParentSettings(
    profile: parseProfile(await _api.get('/parents/me')),
    reports: _reports,
    schedule: _schedule,
  );

  @override
  Future<ParentProfile> updateProfile({
    String? name,
    String? email,
    String? language,
  }) async {
    final body = <String, dynamic>{
      if (name != null) 'name': name.trim(),
      if (email != null) 'email': email.trim(),
      'language': ?language,
    };
    return parseProfile(await _api.patch('/parents/me', body: body));
  }

  @override
  Future<void> setDailyReport({required bool enabled}) async =>
      _reports = _reports.copyWith(dailyEnabled: enabled);

  @override
  Future<void> setWeeklyReport({required bool enabled}) async =>
      _reports = _reports.copyWith(weeklyEnabled: enabled);

  @override
  Future<PrivacySettings> privacy() async {
    final data = _map(await _api.get('/consents'));
    final items = (data['items'] as List?) ?? const [];
    Map<String, dynamic>? latest;
    for (final item in items.whereType<Map<String, dynamic>>()) {
      final at = DateTime.tryParse(item['acceptedAt'] as String? ?? '');
      if (at == null) continue;
      final best = DateTime.tryParse(latest?['acceptedAt'] as String? ?? '');
      if (best == null || at.isAfter(best)) latest = item;
    }
    return PrivacySettings(
      consent: ConsentRecord(
        noticeVersion: latest?['documentVersion'] as String? ?? '',
        acceptedAt:
            DateTime.tryParse(latest?['acceptedAt'] as String? ?? '')
                ?.toLocal() ??
            DateTime.now(),
      ),
      dataRegion: 'India',
      voiceRetentionDays: 30,
      keepTutorChats: _keepTutorChats,
    );
  }

  @override
  Future<void> setKeepTutorChats({required bool keep}) async =>
      _keepTutorChats = keep;

  @override
  Future<ConsentRecord> withdrawConsent() async => throw notAvailable;

  @override
  Future<void> deleteAccount() async {
    await _api.post('/parents/me/deletion-request');
  }

  @override
  Future<ChildDetails> childDetails(String studentId) async {
    final data = _map(await _api.get('/students/$studentId'));
    final goal = (data['dailyGoalMinutes'] as num?)?.toInt();
    return ChildDetails(
      fullName: data['name'] as String? ?? '',
      joinedOn: DateTime.tryParse(data['createdAt'] as String? ?? '')
          ?.toLocal(),
      dailyGoalHours: goal == null ? 0 : goal ~/ 60,
      dailyGoalMinutes: goal,
    );
  }

  /// Maps a `ParentProfile` response (public for tests).
  static ParentProfile parseProfile(Object? body) {
    final data = _map(body);
    // Parents who signed up with OTP have no name until they add one (`name: null`): show the
    // settings with an empty name (the page offers "Add your name") instead of an error.
    final name = data['name'];
    if (name != null && name is! String) {
      throw const Failure.unknown('Malformed parent profile.');
    }
    final email = data['email'] as String?;
    return ParentProfile(
      name: (name as String?) ?? '',
      phone: data['phone'] as String? ?? '',
      email: email == null || email.isEmpty ? null : email,
      language: data['language'] as String?,
      childrenCount: (data['childrenCount'] as num?)?.toInt(),
      memberSince: DateTime.tryParse(data['createdAt'] as String? ?? '')
          ?.toLocal(),
    );
  }

  static Map<String, dynamic> _map(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw const Failure.unknown('Malformed response.');
  }
}
