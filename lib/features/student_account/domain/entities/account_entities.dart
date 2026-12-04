import 'package:equatable/equatable.dart';

/// AchievementBadge artwork shown in the round badge tile.
enum BadgeIcon {
  streak,
  quizStar,
  firstDoubt,
  earlyBird,
  chapterChamp,
  fractionPro,
  locked,
}

class AchievementBadge extends Equatable {
  const AchievementBadge({
    required this.id,
    required this.title,
    required this.caption,
    required this.earned,
    required this.icon,
  });

  final String id;
  final String title;

  /// Date earned ("Nov 21") or the unlock requirement ("Ask 25 doubts").
  final String caption;
  final bool earned;
  final BadgeIcon icon;

  @override
  List<Object?> get props => [id, title, caption, earned, icon];
}

/// Read model for "My profile".
class AccountProfile extends Equatable {
  const AccountProfile({
    required this.fullName,
    required this.classLine,
    required this.streakDays,
    required this.hoursThisMonth,
    required this.mastered,
    required this.badges,
    required this.interests,
    required this.tutorLanguage,
    required this.dailyGoal,
    required this.tutorVoice,
    required this.otherChildren,
  });

  final String fullName;

  /// "Class 6 · CBSE · English medium".
  final String classLine;
  final int streakDays;
  final int hoursThisMonth;

  /// Topics mastered; null while the server does not compute it (the tile is hidden).
  final int? mastered;

  /// First three badges (earned first) for the preview row.
  final List<AchievementBadge> badges;
  final List<InterestOption> interests;
  final String tutorLanguage;
  final String dailyGoal;
  final bool tutorVoice;

  /// Names of the other children on this family account ("Anya").
  final List<String> otherChildren;

  AccountProfile copyWith({bool? tutorVoice}) => AccountProfile(
    fullName: fullName,
    classLine: classLine,
    streakDays: streakDays,
    hoursThisMonth: hoursThisMonth,
    mastered: mastered,
    badges: badges,
    interests: interests,
    tutorLanguage: tutorLanguage,
    dailyGoal: dailyGoal,
    tutorVoice: tutorVoice ?? this.tutorVoice,
    otherChildren: otherChildren,
  );

  @override
  List<Object?> get props => [
    fullName,
    classLine,
    streakDays,
    hoursThisMonth,
    mastered,
    badges,
    interests,
    tutorLanguage,
    dailyGoal,
    tutorVoice,
    otherChildren,
  ];
}

/// Read model for the Achievements screen.
class AchievementsOverview extends Equatable {
  const AchievementsOverview({
    required this.earnedCount,
    required this.totalCount,
    required this.nextUpTitle,
    required this.nextUpCurrent,
    required this.nextUpTarget,
    required this.nextUpHint,
    required this.badges,
  });

  final int earnedCount;
  final int totalCount;
  final String nextUpTitle;
  final int nextUpCurrent;
  final int nextUpTarget;
  final String nextUpHint;
  final List<AchievementBadge> badges;

  @override
  List<Object?> get props => [
    earnedCount,
    totalCount,
    nextUpTitle,
    nextUpCurrent,
    nextUpTarget,
    nextUpHint,
    badges,
  ];
}

class InterestOption extends Equatable {
  const InterestOption({
    required this.id,
    required this.label,
    required this.emoji,
  });

  final String id;
  final String label;

  /// Null when the option list has no emoji for this interest.
  final String? emoji;

  @override
  List<Object?> get props => [id, label, emoji];
}

enum SubjectFeeling { none, love, tough }

class SubjectPreference extends Equatable {
  const SubjectPreference({
    required this.subject,
    required this.feeling,
    this.subjectId,
  });

  final String subject;
  final SubjectFeeling feeling;

  /// Curriculum subject id (real mode); feelings are saved by id.
  final String? subjectId;

  SubjectPreference copyWith(SubjectFeeling feeling) => SubjectPreference(
    subject: subject,
    feeling: feeling,
    subjectId: subjectId,
  );

  @override
  List<Object?> get props => [subject, feeling, subjectId];
}

/// Everything the "My interests" screen edits.
class InterestsSettings extends Equatable {
  const InterestsSettings({
    required this.options,
    required this.selected,
    required this.subjects,
  });

  final List<InterestOption> options;
  final Set<String> selected;
  final List<SubjectPreference> subjects;

  InterestsSettings copyWith({
    Set<String>? selected,
    List<SubjectPreference>? subjects,
  }) => InterestsSettings(
    options: options,
    selected: selected ?? this.selected,
    subjects: subjects ?? this.subjects,
  );

  @override
  List<Object?> get props => [options, selected, subjects];
}

/// [other] is an inbox kind this build does not know (Full Step 5).
enum NotificationKind { homework, streak, badge, practice, other }

/// Where a notification's action button goes.
/// [openRoute] opens the inbox item's server `route` (Full Step 5).
enum NotificationAction { startTest, studyNow, seeBadge, practise, openRoute }

class AccountNotification extends Equatable {
  const AccountNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.timeLabel,
    required this.actionLabel,
    required this.action,
    this.titleEmoji,
    this.targetId,
    this.read = false,
    this.route,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String? titleEmoji;
  final String body;
  final String timeLabel;
  final String actionLabel;
  final NotificationAction action;

  /// e.g. the test id for [NotificationAction.startTest].
  final String? targetId;
  final bool read;

  /// Server route for [NotificationAction.openRoute]; null for demo items.
  final String? route;

  AccountNotification markRead() => AccountNotification(
    id: id,
    kind: kind,
    title: title,
    titleEmoji: titleEmoji,
    body: body,
    timeLabel: timeLabel,
    actionLabel: actionLabel,
    action: action,
    targetId: targetId,
    read: true,
    route: route,
  );

  @override
  List<Object?> get props => [
    id,
    kind,
    title,
    titleEmoji,
    body,
    timeLabel,
    actionLabel,
    action,
    targetId,
    read,
    route,
  ];
}
