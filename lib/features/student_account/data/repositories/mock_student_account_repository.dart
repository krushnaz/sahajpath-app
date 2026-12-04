import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/student_account/domain/entities/account_entities.dart';
import 'package:sahajpath_app/features/student_account/domain/repositories/student_account_repository.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/domain/repositories/student_repository.dart';

/// Demo data for the child's profile area (values from the approved design).
class MockStudentAccountRepository implements StudentAccountRepository {
  MockStudentAccountRepository(this._students);

  /// Children come from the shared profile repository, so only the account's own children
  /// resolve. The real backend must enforce the same ownership check.
  final StudentRepository _students;
  static const _latency = Duration(milliseconds: 250);

  static const interestOptions = [
    InterestOption(id: 'cricket', label: 'Cricket', emoji: '🏏'),
    InterestOption(id: 'drawing', label: 'Drawing', emoji: '🎨'),
    InterestOption(id: 'space', label: 'Space', emoji: '🚀'),
    InterestOption(id: 'music', label: 'Music', emoji: '🎵'),
    InterestOption(id: 'coding', label: 'Coding', emoji: '💻'),
    InterestOption(id: 'animals', label: 'Animals', emoji: '🐶'),
    InterestOption(id: 'stories', label: 'Stories', emoji: '📚'),
    InterestOption(id: 'football', label: 'Football', emoji: '⚽'),
    InterestOption(id: 'experiments', label: 'Experiments', emoji: '🧪'),
    InterestOption(id: 'games', label: 'Games', emoji: '🎮'),
  ];

  static const _allBadges = [
    AchievementBadge(
      id: 'streak7',
      title: '7-day streak',
      caption: 'Nov 21',
      earned: true,
      icon: BadgeIcon.streak,
    ),
    AchievementBadge(
      id: 'quizstar',
      title: 'Quiz star',
      caption: 'Nov 23',
      earned: true,
      icon: BadgeIcon.quizStar,
    ),
    AchievementBadge(
      id: 'firstdoubt',
      title: 'First doubt',
      caption: 'Nov 19',
      earned: true,
      icon: BadgeIcon.firstDoubt,
    ),
    AchievementBadge(
      id: 'earlybird',
      title: 'Early bird',
      caption: 'Nov 20',
      earned: true,
      icon: BadgeIcon.earlyBird,
    ),
    AchievementBadge(
      id: 'chapterchamp',
      title: 'Chapter champ',
      caption: 'Nov 22',
      earned: true,
      icon: BadgeIcon.chapterChamp,
    ),
    AchievementBadge(
      id: 'fractionpro',
      title: 'Fraction pro',
      caption: 'Nov 23',
      earned: true,
      icon: BadgeIcon.fractionPro,
    ),
    AchievementBadge(
      id: 'doubtmaster',
      title: 'Doubt master',
      caption: 'Ask 25 doubts',
      earned: false,
      icon: BadgeIcon.locked,
    ),
    AchievementBadge(
      id: 'streak30',
      title: '30-day streak',
      caption: 'Study 30 days',
      earned: false,
      icon: BadgeIcon.locked,
    ),
    AchievementBadge(
      id: 'perfect',
      title: 'Perfect score',
      caption: '100% in a test',
      earned: false,
      icon: BadgeIcon.locked,
    ),
  ];

  final Map<String, InterestsSettings> _interests = {};
  final Map<String, bool> _voice = {};
  final Map<String, List<AccountNotification>> _notifications = {};

  Future<Student> _student(String studentId) async {
    final students = await _students.list();
    final student = students.where((s) => s.id == studentId).firstOrNull;
    if (student == null) {
      throw const Failure(code: 'NOT_FOUND', message: 'Profile not found.');
    }
    return student;
  }

  InterestsSettings _interestsFor(
    Student student,
  ) => _interests[student.id] ??= InterestsSettings(
    options: interestOptions,
    selected: {
      for (final o in interestOptions)
        if (student.interests.contains(o.label) ||
            (student.id == DemoStudents.aarav.id && o.id == 'experiments'))
          o.id,
    },
    subjects: student.id == DemoStudents.aarav.id
        ? const [
            SubjectPreference(subject: 'Maths', feeling: SubjectFeeling.love),
            SubjectPreference(subject: 'Science', feeling: SubjectFeeling.love),
            SubjectPreference(subject: 'Hindi', feeling: SubjectFeeling.tough),
            SubjectPreference(subject: 'English', feeling: SubjectFeeling.none),
          ]
        : const [
            SubjectPreference(subject: 'Maths', feeling: SubjectFeeling.none),
            SubjectPreference(subject: 'English', feeling: SubjectFeeling.none),
            SubjectPreference(subject: 'Hindi', feeling: SubjectFeeling.none),
          ],
  );

  static String _medium(String code) => switch (code) {
    'hi' => 'Hindi medium',
    'mr' => 'Marathi medium',
    'bn' => 'Bengali medium',
    _ => 'English medium',
  };

  @override
  Future<AccountProfile> profile(String studentId) async {
    await Future<void>.delayed(_latency);
    final student = await _student(studentId);
    final isDemo = student.id == DemoStudents.aarav.id;
    final settings = _interestsFor(student);
    final others = await _students.list();
    return AccountProfile(
      fullName: isDemo ? 'Aarav Sharma' : student.name,
      classLine:
          'Class ${student.grade} · ${student.board} · ${_medium(student.language)}',
      streakDays: isDemo ? 7 : 0,
      hoursThisMonth: isDemo ? 54 : 0,
      mastered: isDemo ? 12 : 0,
      badges: isDemo
          ? [_allBadges[0], _allBadges[1], _allBadges[6]]
          : [_allBadges[6], _allBadges[7], _allBadges[8]],
      interests: [
        for (final o in interestOptions)
          if (settings.selected.contains(o.id) && o.id != 'experiments') o,
      ],
      tutorLanguage: 'English',
      dailyGoal: isDemo ? '3 hours' : '1 hour',
      tutorVoice: _voice[student.id] ?? true,
      otherChildren: [
        for (final s in others)
          if (s.id != student.id) s.name,
      ],
    );
  }

  @override
  Future<void> setTutorVoice(String studentId, {required bool enabled}) async {
    await Future<void>.delayed(_latency);
    await _student(studentId);
    _voice[studentId] = enabled;
  }

  @override
  Future<AchievementsOverview> achievements(String studentId) async {
    await Future<void>.delayed(_latency);
    final isDemo = (await _student(studentId)).id == DemoStudents.aarav.id;
    return AchievementsOverview(
      earnedCount: isDemo ? 6 : 0,
      totalCount: 15,
      nextUpTitle: 'Doubt master',
      nextUpCurrent: isDemo ? 18 : 0,
      nextUpTarget: 25,
      nextUpHint: isDemo
          ? 'Ask 7 more doubts to unlock it — curious minds learn faster!'
          : 'Ask 25 doubts to unlock it — curious minds learn faster!',
      badges: isDemo ? _allBadges : _allBadges.where((b) => !b.earned).toList(),
    );
  }

  @override
  Future<InterestsSettings> interests(String studentId) async {
    await Future<void>.delayed(_latency);
    return _interestsFor(await _student(studentId));
  }

  @override
  Future<void> saveInterests(
    String studentId,
    InterestsSettings settings,
  ) async {
    await Future<void>.delayed(_latency);
    await _student(studentId);
    _interests[studentId] = settings;
  }

  @override
  Future<List<AccountNotification>> notifications(String studentId) async {
    await Future<void>.delayed(_latency);
    final student = await _student(studentId);
    return _notifications[student.id] ??= student.id == DemoStudents.aarav.id
        ? const [
            AccountNotification(
              id: 'n1',
              kind: NotificationKind.homework,
              title: 'Homework due at 7 PM',
              body: 'Reflection quiz · 10 questions · 15 min.',
              timeLabel: '1 h ago',
              actionLabel: 'Start',
              action: NotificationAction.startTest,
              targetId: 'reflection-quiz',
            ),
            AccountNotification(
              id: 'n2',
              kind: NotificationKind.streak,
              title: 'Keep your streak alive',
              titleEmoji: '🔥',
              body: 'Study for just 10 minutes today to make it 8 days.',
              timeLabel: 'Today',
              actionLabel: 'Study now',
              action: NotificationAction.studyNow,
            ),
            AccountNotification(
              id: 'n3',
              kind: NotificationKind.badge,
              title: 'New badge: Quiz star',
              titleEmoji: '🌟',
              body: 'You scored 82% in the Reflection quiz. Shabash!',
              timeLabel: 'Today',
              actionLabel: 'See badge',
              action: NotificationAction.seeBadge,
            ),
            AccountNotification(
              id: 'n4',
              kind: NotificationKind.practice,
              title: 'Practice picked for you',
              body: '5 questions on Decimals — your weak spot.',
              timeLabel: 'Yesterday',
              actionLabel: 'Practise',
              action: NotificationAction.practise,
            ),
          ]
        : const [];
  }

  @override
  Future<void> markAllNotificationsRead(String studentId) async {
    await Future<void>.delayed(_latency);
    final list = await notifications(studentId);
    _notifications[studentId] = [for (final n in list) n.markRead()];
  }

  @override
  Future<void> markNotificationRead(String studentId, String id) async {
    await Future<void>.delayed(_latency);
    final list = await notifications(studentId);
    _notifications[studentId] = [
      for (final n in list) n.id == id ? n.markRead() : n,
    ];
  }
}
