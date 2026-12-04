import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/network/json_reader.dart';
import 'package:sahajpath_app/features/child_setup/data/repositories/setup_options_repository.dart';
import 'package:sahajpath_app/features/child_setup/domain/entities/setup_options.dart';
import 'package:sahajpath_app/features/learn/data/repositories/learn_repository_impl.dart';
import 'package:sahajpath_app/features/notifications/data/notification_inbox_repository_impl.dart';
import 'package:sahajpath_app/features/notifications/domain/inbox_notification.dart';
import 'package:sahajpath_app/features/notifications/presentation/notification_target.dart';
import 'package:sahajpath_app/features/student_account/domain/entities/account_entities.dart';
import 'package:sahajpath_app/features/student_account/domain/repositories/student_account_repository.dart';
import 'package:sahajpath_app/features/student_account/presentation/student_account_strings.dart';

/// The child's profile area against the backend (docs/API_DOCUMENTATION.md, "Full Step 1"):
///   GET     /students/:id/account
///   GET/PUT /students/:id/preferences
///   GET     /setup-options                  (interest options, Master Admin–managed)
///   GET     /students/:id/library/subjects  (the child's subjects for Love / Tough)
///
/// Mapping notes:
/// - badges/achievements are not in the PRD: no badges, and the Achievements view reports
///   [notAvailable];
/// - `topicsMastered` is null until mastery exists (Step 2), so `mastered` is null (hidden);
/// - notifications are the child's inbox (Full Step 5, `GET /me/notifications` with the child
///   token, first 50): server title/body as sent, read state on the server, `route` opened on
///   tap. The studentId argument is not sent: the token decides whose inbox it is.
class StudentAccountRepositoryImpl implements StudentAccountRepository {
  StudentAccountRepositoryImpl(
    this._api,
    this._setupOptions, {
    NotificationInboxRepository? inbox,
    DateTime Function()? now,
  }) : _inbox = inbox ?? NotificationInboxRepositoryImpl(_api),
       _now = now ?? DateTime.now;

  final ApiClient _api;
  final SetupOptionsRepository _setupOptions;
  final NotificationInboxRepository _inbox;
  final DateTime Function() _now;

  static const notAvailable = Failure(
    code: 'NOT_AVAILABLE',
    message: 'This view is coming soon.',
  );

  String _base(String studentId) =>
      '/students/${Uri.encodeComponent(studentId)}';

  /// Interest options are decoration on the profile; without them chips show no emoji.
  Future<List<SetupInterest>> _interestOptions() async {
    try {
      return (await _setupOptions.get()).interests;
    } on Failure {
      return const [];
    }
  }

  @override
  Future<AccountProfile> profile(String studentId) async {
    final results = await Future.wait([
      _api.get('${_base(studentId)}/account'),
      _interestOptions(),
    ]);
    return parseProfile(results[0], results[1] as List<SetupInterest>);
  }

  @override
  Future<void> setTutorVoice(String studentId, {required bool enabled}) => _api
      .put('${_base(studentId)}/preferences', body: {'tutorVoice': enabled});

  @override
  Future<AchievementsOverview> achievements(String studentId) async =>
      throw notAvailable;

  @override
  Future<InterestsSettings> interests(String studentId) async {
    final results = await Future.wait([
      _api.get('${_base(studentId)}/preferences'),
      _setupOptions.get(),
      _api.get('${_base(studentId)}/library/subjects'),
    ]);
    return parseInterests(
      results[0],
      (results[1] as SetupOptions).interests,
      results[2],
    );
  }

  @override
  Future<void> saveInterests(
    String studentId,
    InterestsSettings settings,
  ) async {
    await _api.put(
      '${_base(studentId)}/preferences',
      body: preferencesBody(settings),
    );
  }

  @override
  Future<List<AccountNotification>> notifications(String studentId) async {
    final page = await _inbox.list();
    final now = _now();
    return [for (final n in page.items) toNotification(n, now)];
  }

  @override
  Future<void> markAllNotificationsRead(String studentId) async {
    await _inbox.markAllRead();
  }

  @override
  Future<void> markNotificationRead(String studentId, String id) =>
      _inbox.markRead(id);

  /// Maps one inbox item to the child's card (public for tests). The kind only picks the tone.
  static AccountNotification toNotification(
    InboxNotification n,
    DateTime now,
  ) => AccountNotification(
    id: n.id,
    kind: switch (n.kind) {
      'HOMEWORK_DUE' || 'HOMEWORK_OVERDUE' => NotificationKind.homework,
      'REVISION_DUE' => NotificationKind.practice,
      _ => NotificationKind.other,
    },
    title: n.title,
    body: n.body,
    timeLabel: NotificationStrings.timeLabel(n.createdAt, now),
    actionLabel: NotificationStrings.actionFor(n.route),
    action: NotificationAction.openRoute,
    read: n.read,
    route: n.route,
  );

  /// Maps `GET /students/:id/account` (public for unit tests).
  static AccountProfile parseProfile(
    Object? body,
    List<SetupInterest> options,
  ) {
    final data = Json.map(body, 'account');
    final board = Json.mapOrNull(data['board']) ?? const <String, dynamic>{};
    final medium = LearnRepositoryImpl.mediumLabel(
      Json.strOrNull(data, 'language') ?? '',
    );
    return AccountProfile(
      fullName: Json.strOrNull(data, 'name') ?? '',
      classLine: StudentAccountStrings.classLine(
        Json.integer(data, 'grade', 0),
        Json.strOrNull(board, 'name') ?? Json.strOrNull(board, 'code') ?? '',
        medium,
      ),
      streakDays: Json.integer(data, 'streakDays', 0),
      hoursThisMonth: Json.integer(data, 'minutesThisMonth', 0) ~/ 60,
      mastered: Json.intOrNull(data, 'topicsMastered'),
      badges: const [],
      interests: [
        for (final label in Json.strings(data['interests']))
          _option(label, options),
      ],
      tutorLanguage: medium,
      dailyGoal: StudentAccountStrings.goalValue(
        Json.integer(data, 'dailyGoalMinutes', 0),
      ),
      tutorVoice: Json.boolean(data, 'tutorVoice', true),
      otherChildren: Json.strings(data['siblings']),
    );
  }

  /// Maps preferences + interest options + the child's subjects (public for unit tests).
  /// Interests the child already has but that are no longer offered stay selectable, so a save
  /// does not drop them silently.
  static InterestsSettings parseInterests(
    Object? preferences,
    List<SetupInterest> options,
    Object? subjects,
  ) {
    final prefs = Json.map(preferences, 'preferences');
    final selected = Json.strings(prefs['interests']);
    final feelings = <String, SubjectFeeling>{
      for (final f in Json.list(prefs['subjectFeelings'], 'subjectFeelings'))
        Json.str(f, 'subjectId'): switch (Json.strOrNull(f, 'feeling')) {
          'LOVE' => SubjectFeeling.love,
          'TOUGH' => SubjectFeeling.tough,
          _ => SubjectFeeling.none,
        },
    };
    final offered = {for (final o in options) o.label};
    return InterestsSettings(
      options: [
        for (final o in options)
          InterestOption(id: o.label, label: o.label, emoji: o.emoji),
        for (final label in selected)
          if (!offered.contains(label)) _option(label, options),
      ],
      selected: selected.toSet(),
      subjects: [
        for (final s in Json.list(
          Json.map(subjects, 'subjects')['subjects'],
          'subjects',
        ))
          SubjectPreference(
            subjectId: Json.str(s, 'id'),
            subject: Json.str(s, 'name'),
            feeling: feelings[Json.str(s, 'id')] ?? SubjectFeeling.none,
          ),
      ],
    );
  }

  /// `PUT /preferences` body for the interests screen (public for unit tests).
  static Map<String, Object?> preferencesBody(InterestsSettings settings) => {
    'interests': [
      for (final o in settings.options)
        if (settings.selected.contains(o.id)) o.label,
    ],
    'subjectFeelings': [
      for (final p in settings.subjects)
        if (p.subjectId != null && p.feeling != SubjectFeeling.none)
          {
            'subjectId': p.subjectId,
            'feeling': p.feeling == SubjectFeeling.love ? 'LOVE' : 'TOUGH',
          },
    ],
  };

  static InterestOption _option(String label, List<SetupInterest> options) =>
      InterestOption(
        id: label,
        label: label,
        emoji: options.where((o) => o.label == label).firstOrNull?.emoji,
      );
}
