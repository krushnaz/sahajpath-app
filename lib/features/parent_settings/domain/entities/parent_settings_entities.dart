import 'package:equatable/equatable.dart';

enum StudyTimeOfDay { morning, afternoon, evening }

class ParentProfile extends Equatable {
  const ParentProfile({
    required this.name,
    required this.phone,
    this.email,
    this.language,
    this.childrenCount,
    this.memberSince,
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
  ];
}

/// Report notification preferences.
class ReportPreferences extends Equatable {
  const ReportPreferences({
    required this.dailyEnabled,
    required this.weeklyEnabled,
    required this.reportHour,
    required this.reportMinute,
  });

  final bool dailyEnabled;
  final bool weeklyEnabled;

  /// Local time the daily report is sent (24 h).
  final int reportHour;
  final int reportMinute;

  ReportPreferences copyWith({bool? dailyEnabled, bool? weeklyEnabled}) =>
      ReportPreferences(
        dailyEnabled: dailyEnabled ?? this.dailyEnabled,
        weeklyEnabled: weeklyEnabled ?? this.weeklyEnabled,
        reportHour: reportHour,
        reportMinute: reportMinute,
      );

  @override
  List<Object?> get props => [
    dailyEnabled,
    weeklyEnabled,
    reportHour,
    reportMinute,
  ];
}

class StudySchedule extends Equatable {
  const StudySchedule({
    required this.dailyGoalHours,
    required this.preferredTime,
  });

  final int dailyGoalHours;
  final StudyTimeOfDay preferredTime;

  @override
  List<Object?> get props => [dailyGoalHours, preferredTime];
}

/// Settings tab read model.
class ParentSettings extends Equatable {
  const ParentSettings({
    required this.profile,
    required this.reports,
    required this.schedule,
  });

  final ParentProfile profile;
  final ReportPreferences reports;
  final StudySchedule schedule;

  ParentSettings copyWith({
    ReportPreferences? reports,
    ParentProfile? profile,
  }) => ParentSettings(
    profile: profile ?? this.profile,
    reports: reports ?? this.reports,
    schedule: schedule,
  );

  @override
  List<Object?> get props => [profile, reports, schedule];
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
