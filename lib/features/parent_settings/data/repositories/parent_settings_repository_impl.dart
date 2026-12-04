import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/network/json_reader.dart';
import 'package:sahajpath_app/features/parent_settings/domain/entities/parent_settings_entities.dart';
import 'package:sahajpath_app/features/parent_settings/domain/repositories/parent_settings_repository.dart';

/// Parent settings against the backend (docs/API_DOCUMENTATION.md, "Parent — /parents/me"):
///   GET   /parents/me      -> ParentProfile { id, name, phone, email, language, childrenCount, createdAt }
///   PATCH /parents/me      -> ParentProfile   body { name?, email? ("" clears), language? }
///   GET   /consents        -> { items: [{ id, documentVersion, scope, acceptedAt }] }
///   GET   /students/:id    -> Student (name, dailyGoalMinutes)
///   POST   /parents/me/deletion-request -> ParentProfile (deletionRequestedAt set; the data is
///          removed after DELETION_GRACE_DAYS, 7 by default — ACC-07, Full Step 8)
///   DELETE /parents/me/deletion-request -> { cancelled }
///   POST   /students/:id/deletion-request -> { studentId, deletionRequestedAt, dueAt }
///   DELETE /students/:id/deletion-request -> { studentId, deletionRequestedAt: null, dueAt: null }
///          (`GET /students` returns each child's `deletionRequestedAt`; the POST/DELETE result of
///          this session takes precedence, see `effectiveChildDeletion`)
///
///   GET/PUT /parents/me/preferences -> report time, weekly day, push/in-app, quiet hours and each
///         child's daily goal and study schedule (Full Step 6; PUT is partial)
///
/// Chat retention and consent withdrawal have no endpoint yet: chat retention stays in memory
/// for the session and consent withdrawal fails with `NOT_AVAILABLE` rather than pretending to
/// succeed.
class ParentSettingsRepositoryImpl implements ParentSettingsRepository {
  ParentSettingsRepositoryImpl(this._api);

  final ApiClient _api;

  var _keepTutorChats = true;

  static const notAvailable = Failure(
    code: 'NOT_AVAILABLE',
    message: 'This is not available yet. Please contact support.',
  );

  @override
  Future<ParentSettings> settings() async {
    final results = await Future.wait([
      _api.get('/parents/me'),
      _api.get('/parents/me/preferences'),
    ]);
    return ParentSettings(
      profile: parseProfile(results[0]),
      preferences: parsePreferences(results[1]),
    );
  }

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
  Future<ParentPreferences> updatePreferences(PreferencesUpdate update) async =>
      parsePreferences(
        await _api.put(
          '/parents/me/preferences',
          body: preferencesBody(update),
        ),
      );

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
  Future<bool> cancelAccountDeletion() async {
    final data = Json.map(
      await _api.delete('/parents/me/deletion-request'),
      'cancel deletion',
    );
    return Json.boolean(data, 'cancelled', false);
  }

  @override
  Future<ChildDeletion> requestChildDeletion(String studentId) async {
    final deletion = parseChildDeletion(
      await _api.post('/students/$studentId/deletion-request'),
      studentId,
    );
    if (deletion == null) {
      throw const Failure.unknown('Malformed deletion response.');
    }
    _childDeletions[studentId] = deletion;
    return deletion;
  }

  @override
  Future<void> cancelChildDeletion(String studentId) async {
    await _api.delete('/students/$studentId/deletion-request');
    _childDeletions[studentId] = null;
  }

  @override
  Map<String, ChildDeletion?> childDeletions() =>
      Map.unmodifiable(_childDeletions);

  final _childDeletions = <String, ChildDeletion?>{};

  /// Maps `{ studentId, deletionRequestedAt, dueAt }` (public for tests); null when nothing is
  /// pending. A missing `dueAt` is request + [deletionGraceDays].
  static ChildDeletion? parseChildDeletion(Object? body, String studentId) {
    final data = Json.map(body, 'child deletion');
    final at = DateTime.tryParse(
      Json.strOrNull(data, 'deletionRequestedAt') ?? '',
    )?.toLocal();
    if (at == null) return null;
    final due = DateTime.tryParse(Json.strOrNull(data, 'dueAt') ?? '')
        ?.toLocal();
    return ChildDeletion(
      studentId: Json.strOrNull(data, 'studentId') ?? studentId,
      requestedAt: at,
      dueAt: due ?? at.add(deletionGraceDuration),
    );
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
      deletionRequestedAt: DateTime.tryParse(
        data['deletionRequestedAt'] as String? ?? '',
      )?.toLocal(),
    );
  }

  /// Maps `GET/PUT /parents/me/preferences` (public for tests). Missing values fall back to
  /// the server defaults.
  static ParentPreferences parsePreferences(Object? body) {
    final data = Json.map(body, 'preferences');
    const d = ReportPreferences.defaults;
    final time = _hhmm(Json.strOrNull(data, 'reportTime'));
    return ParentPreferences(
      reports: ReportPreferences(
        reportHour: time?.$1 ?? d.reportHour,
        reportMinute: time?.$2 ?? d.reportMinute,
        weeklyDay: Json.intOrNull(data, 'weeklyDay') ?? d.weeklyDay,
        pushEnabled: Json.boolean(data, 'pushEnabled', d.pushEnabled),
        inAppEnabled: Json.boolean(data, 'inAppEnabled', d.inAppEnabled),
        quietStartHour:
            Json.intOrNull(data, 'quietStartHour') ?? d.quietStartHour,
        quietEndHour: Json.intOrNull(data, 'quietEndHour') ?? d.quietEndHour,
      ),
      children: [
        for (final c in Json.list(data['children'], 'children'))
          if (Json.strOrNull(c, 'studentId') case final id?) _schedule(id, c),
      ],
    );
  }

  static ChildStudySchedule _schedule(String id, Map<String, dynamic> c) {
    final time = _hhmm(Json.strOrNull(c, 'studyTime'));
    final days = c['studyDays'];
    return ChildStudySchedule(
      studentId: id,
      name: Json.strOrNull(c, 'name') ?? '',
      dailyGoalMinutes: Json.intOrNull(c, 'dailyGoalMinutes'),
      studyDays: [
        if (days is List)
          for (final day in days)
            if (day is num && day >= 1 && day <= 7) day.toInt(),
      ]..sort(),
      studyHour: time?.$1,
      studyMinute: time?.$2,
    );
  }

  /// PUT body: only the fields being changed (public for tests).
  static Map<String, dynamic> preferencesBody(PreferencesUpdate u) => {
    if (u.reportHour != null && u.reportMinute != null)
      'reportTime': hhmm(u.reportHour!, u.reportMinute!),
    'weeklyDay': ?u.weeklyDay,
    'pushEnabled': ?u.pushEnabled,
    'inAppEnabled': ?u.inAppEnabled,
    'quietStartHour': ?u.quietStartHour,
    'quietEndHour': ?u.quietEndHour,
    if (u.children.isNotEmpty)
      'children': [
        for (final c in u.children)
          {
            'studentId': c.studentId,
            'dailyGoalMinutes': ?c.dailyGoalMinutes,
            'studyDays': ?c.studyDays,
            if (c.clearStudyTime)
              'studyTime': null
            else if (c.studyHour != null && c.studyMinute != null)
              'studyTime': hhmm(c.studyHour!, c.studyMinute!),
          },
      ],
  };

  /// "07:05".
  static String hhmm(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  static (int, int)? _hhmm(String? value) {
    final m = RegExp(r'^([01]\d|2[0-3]):([0-5]\d)$').firstMatch(value ?? '');
    if (m == null) return null;
    return (int.parse(m.group(1)!), int.parse(m.group(2)!));
  }

  static Map<String, dynamic> _map(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw const Failure.unknown('Malformed response.');
  }
}
