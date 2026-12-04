import 'package:equatable/equatable.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';

class ParentProfile extends Equatable {
  const ParentProfile({
    required this.name,
    required this.phone,
    this.email,
    this.language,
    this.childrenCount,
    this.memberSince,
    this.deletionRequestedAt,
  });

  final String name;

  /// E.164 without spaces, e.g. `+919876543210`.
  final String phone;

  /// Optional contact email (not used for sign-in); null when not given.
  final String? email;

  /// Preferred language code (`en`, `hi`, `mr`); null when not set.
  final String? language;

  /// Number of child profiles; null when unknown.
  final int? childrenCount;

  /// When the account was created; null when unknown.
  final DateTime? memberSince;

  /// When the parent asked to delete the account (ACC-07); null when no request is pending.
  final DateTime? deletionRequestedAt;

  /// When the pending account deletion runs (request + [deletionGraceDays]); null when none.
  DateTime? get deletionDueAt =>
      deletionRequestedAt?.add(deletionGraceDuration);

  /// This profile with the pending deletion set or (null) cleared.
  ParentProfile withDeletionRequestedAt(DateTime? at) => ParentProfile(
    name: name,
    phone: phone,
    email: email,
    language: language,
    childrenCount: childrenCount,
    memberSince: memberSince,
    deletionRequestedAt: at,
  );

  String get firstName =>
      name.trim().isEmpty ? '' : name.trim().split(RegExp(r'\s+')).first;

  String get initials => name
      .split(' ')
      .where((p) => p.isNotEmpty)
      .take(2)
      .map((p) => p[0].toUpperCase())
      .join();

  @override
  List<Object?> get props => [
    name,
    phone,
    email,
    language,
    childrenCount,
    memberSince,
    deletionRequestedAt,
  ];
}

/// Cancel window of an account or child deletion request (backend `DELETION_GRACE_DAYS`,
/// default 7). Used for the date shown when the server does not return `dueAt`.
const deletionGraceDays = 7;
const deletionGraceDuration = Duration(days: deletionGraceDays);

/// A pending deletion of one child's data (`POST /students/:id/deletion-request`, ACC-07).
class ChildDeletion extends Equatable {
  const ChildDeletion({
    required this.studentId,
    required this.requestedAt,
    required this.dueAt,
  });

  final String studentId;
  final DateTime requestedAt;

  /// When the data is removed; until then the parent can cancel.
  final DateTime dueAt;

  @override
  List<Object?> get props => [studentId, requestedAt, dueAt];
}

/// Parent report and notification preferences (`GET/PUT /parents/me/preferences`, Full Step 6).
/// Times are IST.
class ReportPreferences extends Equatable {
  const ReportPreferences({
    required this.reportHour,
    required this.reportMinute,
    required this.weeklyDay,
    required this.pushEnabled,
    required this.inAppEnabled,
    required this.quietStartHour,
    required this.quietEndHour,
  });

  /// Server defaults (19:30, Sunday, push and in-app on, quiet 21–7).
  static const defaults = ReportPreferences(
    reportHour: 19,
    reportMinute: 30,
    weeklyDay: 7,
    pushEnabled: true,
    inAppEnabled: true,
    quietStartHour: 21,
    quietEndHour: 7,
  );

  /// Time the daily (and, on [weeklyDay], weekly) report is made (24 h).
  final int reportHour;
  final int reportMinute;

  /// ISO weekday 1-7 (7 = Sunday) of the weekly report.
  final int weeklyDay;
  final bool pushEnabled;
  final bool inAppEnabled;

  /// Hours (0-23) in which pushes wait in the inbox instead.
  final int quietStartHour;
  final int quietEndHour;

  ReportPreferences copyWith({
    int? reportHour,
    int? reportMinute,
    int? weeklyDay,
    bool? pushEnabled,
    bool? inAppEnabled,
    int? quietStartHour,
    int? quietEndHour,
  }) => ReportPreferences(
    reportHour: reportHour ?? this.reportHour,
    reportMinute: reportMinute ?? this.reportMinute,
    weeklyDay: weeklyDay ?? this.weeklyDay,
    pushEnabled: pushEnabled ?? this.pushEnabled,
    inAppEnabled: inAppEnabled ?? this.inAppEnabled,
    quietStartHour: quietStartHour ?? this.quietStartHour,
    quietEndHour: quietEndHour ?? this.quietEndHour,
  );

  @override
  List<Object?> get props => [
    reportHour,
    reportMinute,
    weeklyDay,
    pushEnabled,
    inAppEnabled,
    quietStartHour,
    quietEndHour,
  ];
}

/// One child's daily goal and study schedule (`children[]` of the preferences).
class ChildStudySchedule extends Equatable {
  const ChildStudySchedule({
    required this.studentId,
    required this.name,
    required this.dailyGoalMinutes,
    required this.studyDays,
    this.studyHour,
    this.studyMinute,
  });

  final String studentId;
  final String name;

  /// Null = the app default.
  final int? dailyGoalMinutes;

  /// ISO weekdays 1-7, sorted; empty = no schedule.
  final List<int> studyDays;

  /// Study time (IST); null = none.
  final int? studyHour;
  final int? studyMinute;

  bool get hasTime => studyHour != null && studyMinute != null;

  @override
  List<Object?> get props => [
    studentId,
    name,
    dailyGoalMinutes,
    studyDays,
    studyHour,
    studyMinute,
  ];
}

/// A partial preferences change (PUT is partial: null fields are not sent).
class PreferencesUpdate extends Equatable {
  const PreferencesUpdate({
    this.reportHour,
    this.reportMinute,
    this.weeklyDay,
    this.pushEnabled,
    this.inAppEnabled,
    this.quietStartHour,
    this.quietEndHour,
    this.children = const [],
  });

  /// Set both or neither.
  final int? reportHour;
  final int? reportMinute;
  final int? weeklyDay;
  final bool? pushEnabled;
  final bool? inAppEnabled;
  final int? quietStartHour;
  final int? quietEndHour;
  final List<ChildScheduleUpdate> children;

  /// The preferences with this change applied (for an optimistic update).
  ReportPreferences applyTo(ReportPreferences p) => p.copyWith(
    reportHour: reportHour,
    reportMinute: reportMinute,
    weeklyDay: weeklyDay,
    pushEnabled: pushEnabled,
    inAppEnabled: inAppEnabled,
    quietStartHour: quietStartHour,
    quietEndHour: quietEndHour,
  );

  @override
  List<Object?> get props => [
    reportHour,
    reportMinute,
    weeklyDay,
    pushEnabled,
    inAppEnabled,
    quietStartHour,
    quietEndHour,
    children,
  ];
}

/// A change to one child's goal or schedule. A schedule is saved as a whole: [studyDays] and the
/// time together; no days or no time clears it.
class ChildScheduleUpdate extends Equatable {
  const ChildScheduleUpdate({
    required this.studentId,
    this.dailyGoalMinutes,
    this.studyDays,
    this.studyHour,
    this.studyMinute,
    this.clearStudyTime = false,
  });

  final String studentId;
  final int? dailyGoalMinutes;
  final List<int>? studyDays;
  final int? studyHour;
  final int? studyMinute;

  /// Sends `studyTime: null` (removes the schedule).
  final bool clearStudyTime;

  @override
  List<Object?> get props => [
    studentId,
    dailyGoalMinutes,
    studyDays,
    studyHour,
    studyMinute,
    clearStudyTime,
  ];
}

/// Report preferences and every child's schedule.
class ParentPreferences extends Equatable {
  const ParentPreferences({required this.reports, required this.children});

  final ReportPreferences reports;
  final List<ChildStudySchedule> children;

  @override
  List<Object?> get props => [reports, children];
}

/// Settings tab read model.
class ParentSettings extends Equatable {
  const ParentSettings({required this.profile, required this.preferences});

  final ParentProfile profile;
  final ParentPreferences preferences;

  ReportPreferences get reports => preferences.reports;
  List<ChildStudySchedule> get schedules => preferences.children;

  ParentSettings copyWith({
    ParentPreferences? preferences,
    ParentProfile? profile,
  }) => ParentSettings(
    profile: profile ?? this.profile,
    preferences: preferences ?? this.preferences,
  );

  @override
  List<Object?> get props => [profile, preferences];
}

/// The parent's recorded consent (DPDP Act verifiable parental consent).
class ConsentRecord extends Equatable {
  const ConsentRecord({
    required this.noticeVersion,
    required this.acceptedAt,
    this.withdrawnAt,
  });

  final String noticeVersion;
  final DateTime acceptedAt;
  final DateTime? withdrawnAt;

  bool get active => withdrawnAt == null;

  @override
  List<Object?> get props => [noticeVersion, acceptedAt, withdrawnAt];
}

class PrivacySettings extends Equatable {
  const PrivacySettings({
    required this.consent,
    required this.dataRegion,
    required this.voiceRetentionDays,
    required this.keepTutorChats,
  });

  final ConsentRecord consent;

  /// Where data is stored, e.g. "India".
  final String dataRegion;
  final int voiceRetentionDays;
  final bool keepTutorChats;

  PrivacySettings copyWith({ConsentRecord? consent, bool? keepTutorChats}) =>
      PrivacySettings(
        consent: consent ?? this.consent,
        dataRegion: dataRegion,
        voiceRetentionDays: voiceRetentionDays,
        keepTutorChats: keepTutorChats ?? this.keepTutorChats,
      );

  @override
  List<Object?> get props => [
    consent,
    dataRegion,
    voiceRetentionDays,
    keepTutorChats,
  ];
}

/// Extra profile details the parent sees for one child (beyond `Student`).
class ChildDetails extends Equatable {
  const ChildDetails({
    required this.fullName,
    required this.joinedOn,
    required this.dailyGoalHours,
    this.dailyGoalMinutes,
  });

  final String fullName;

  /// When the profile was created; null when the backend does not provide it.
  final DateTime? joinedOn;
  final int dailyGoalHours;

  /// Exact daily goal from the profile (`dailyGoalMinutes`); null = app default.
  final int? dailyGoalMinutes;

  @override
  List<Object?> get props => [
    fullName,
    joinedOn,
    dailyGoalHours,
    dailyGoalMinutes,
  ];
}

/// A child's pending deletion: this session's change when there is one ([sessionChanges], from
/// `ParentSettingsRepository.childDeletions`; null = cancelled), else the child's
/// `deletionRequestedAt` from `GET /students` with the due date = request + [deletionGraceDays].
ChildDeletion? effectiveChildDeletion(
  Student child,
  Map<String, ChildDeletion?> sessionChanges,
) {
  if (sessionChanges.containsKey(child.id)) return sessionChanges[child.id];
  final at = child.deletionRequestedAt;
  if (at == null) return null;
  return ChildDeletion(
    studentId: child.id,
    requestedAt: at,
    dueAt: at.add(deletionGraceDuration),
  );
}
