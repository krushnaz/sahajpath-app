import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/entities/parent_dashboard_entities.dart';
import 'package:sahajpath_app/features/parent_dashboard/domain/repositories/parent_dashboard_repository.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/domain/repositories/student_repository.dart';

/// Demo parent data (values from the approved design). Children resolve through the shared
/// [StudentRepository], so an id outside this family fails with NOT_FOUND — the same
/// ownership rule the backend must enforce.
class MockParentDashboardRepository implements ParentDashboardRepository {
  MockParentDashboardRepository(this._students);

  final StudentRepository _students;
  static const _latency = Duration(milliseconds: 250);

  /// The design's demo day: Monday, 23 November 2026.
  static final demoToday = DateTime(2026, 11, 23);

  var _alertsRead = false;
  final _readAlertIds = <String>{};

  bool _isRead(String id) => _alertsRead || _readAlertIds.contains(id);

  Future<Student> _child(String studentId) async {
    final match = (await _students.list())
        .where((s) => s.id == studentId)
        .firstOrNull;
    if (match == null) {
      throw const Failure(
        code: 'NOT_FOUND',
        message: 'This profile is not on your account.',
        statusCode: 404,
      );
    }
    return match;
  }

  @override
  Future<String> parentFirstName() async => 'Neha';

  @override
  Future<DateTime> today() async => demoToday;

  @override
  Future<ChildTodaySummary> todaySummary(String studentId) async {
    await Future<void>.delayed(_latency);
    final child = await _child(studentId);
    if (child.id == DemoStudents.aarav.id) {
      return ChildTodaySummary(
        studiedMinutes: 112,
        goalMinutes: 180,
        studyingNow: true,
        lessons: 3,
        quizScorePercent: 82,
        homeworkDone: 4,
        homeworkTotal: 5,
        alert: const SupportAlert(
          title: 'Hindi needs support',
          body: '45% in Ch 3 test · tutor added extra practice',
        ),
        strongIn: const ['Fractions', 'English grammar', 'Shadows'],
        workingOn: const ['Lateral inversion', 'Decimals', 'Hindi vyakaran'],
        weekMinutes: 850,
        totalMinutes: 3240,
        weekly: [
          for (final (i, m) in const [105, 140, 115, 160, 65, 175, 112].indexed)
            DayMinutes(
              date: demoToday.subtract(Duration(days: 6 - i)),
              minutes: m,
            ),
        ],
        streakDays: 7,
        lastActiveAt: demoToday.add(const Duration(hours: 18, minutes: 42)),
        averageScore: 78,
        attemptsCount: 12,
        subjects: const [
          ChildSubjectProgress(
            id: 'maths',
            name: 'Maths',
            minutes: 420,
            masteryPercent: 72,
            attemptsCount: 5,
            completedChapters: 9,
            totalChapters: 14,
          ),
          ChildSubjectProgress(
            id: 'science',
            name: 'Science',
            minutes: 380,
            masteryPercent: 48,
            attemptsCount: 4,
            completedChapters: 4,
            totalChapters: 12,
          ),
          ChildSubjectProgress(
            id: 'hindi',
            name: 'Hindi',
            minutes: 90,
            attemptsCount: 0,
            totalChapters: 10,
          ),
        ],
        recentActivity: [
          ChildActivity(
            type: ChildActivityType.practice,
            title: 'Reflection quiz',
            subject: 'Science',
            chapter: 'Light, shadows and reflection',
            minutes: 12,
            percent: 82,
            at: demoToday.add(const Duration(hours: 18, minutes: 42)),
          ),
          ChildActivity(
            type: ChildActivityType.lessonVideo,
            title: 'Laws of reflection',
            subject: 'Science',
            minutes: 11,
            at: demoToday.add(const Duration(hours: 18, minutes: 10)),
          ),
        ],
        recentAttempts: [
          ChildAttempt(
            id: 'att_1',
            setId: 'test_reflection_quiz',
            title: 'Reflection quiz',
            subject: 'Science',
            percent: 82,
            submittedAt: demoToday.add(const Duration(hours: 18, minutes: 42)),
          ),
        ],
        strongAreas: const [
          ConceptArea(topic: 'Fractions', subject: 'Maths', percent: 92),
        ],
        weakAreas: const [
          ConceptArea(
            topic: 'Lateral inversion',
            subject: 'Science',
            percent: 40,
          ),
        ],
        alerts: const [
          ChildAlert(code: ChildAlertCode.lowScore, warning: true, value: 1),
        ],
      );
    }
    if (child.id == DemoStudents.anya.id) {
      return const ChildTodaySummary(
        studiedMinutes: 40,
        goalMinutes: 60,
        studyingNow: false,
        lessons: 2,
        quizScorePercent: 90,
        homeworkDone: 2,
        homeworkTotal: 2,
        strongIn: ['Addition', 'Animals'],
        workingOn: ['Telling time'],
      );
    }
    return const ChildTodaySummary(
      studiedMinutes: 0,
      goalMinutes: 60,
      studyingNow: false,
      lessons: 0,
      quizScorePercent: null,
      homeworkDone: 0,
      homeworkTotal: 0,
      strongIn: [],
      workingOn: [],
    );
  }

  @override
  Future<DailyReport> dailyReport(String studentId, DateTime date) async {
    await Future<void>.delayed(_latency);
    final child = await _child(studentId);
    final isAarav = child.id == DemoStudents.aarav.id;
    return DailyReport(
      studentId: child.id,
      childName: child.name,
      date: date,
      sentAtLabel: '8:00 PM',
      studiedMinutes: isAarav ? 112 : 0,
      goalMinutes: isAarav ? 180 : 60,
      quizScorePercent: isAarav ? 82 : null,
      doubts: isAarav ? 2 : 0,
      learnt: isAarav
          ? const [
              LearntItem(
                title: 'Laws of reflection',
                detail: 'Video · asked 1 doubt',
              ),
              LearntItem(title: 'Plane mirrors', detail: 'Video · 9 min'),
              LearntItem(title: 'Reflection quiz', detail: 'Homework · 82%'),
            ]
          : const [],
      tip: isAarav
          ? 'At dinner, ask Aarav why his mirror image raises its left hand when he raises his right.'
          : null,
    );
  }

  @override
  Future<List<ParentAlert>> alerts() async {
    await Future<void>.delayed(_latency);
    final aarav = DemoStudents.aarav.id;
    return [
      ParentAlert(
        id: 'a1',
        kind: AlertKind.lowScore,
        category: AlertCategory.scores,
        studentId: aarav,
        title: 'Low score in Hindi',
        body: '45% in Chapter 3 test. The tutor added 10 extra practice questions.',
        timeLabel: '2 h ago',
        actionLabel: 'View test',
        targetId: 'hindi-ch3-test',
        read: _isRead('a1'),
      ),
      ParentAlert(
        id: 'a2',
        kind: AlertKind.missedDay,
        category: AlertCategory.study,
        studentId: aarav,
        title: 'Missed study day',
        body: 'Aarav didn’t study on Saturday. Help him keep the streak going.',
        timeLabel: 'Sat',
        actionLabel: 'Remind Aarav',
        read: _isRead('a2'),
      ),
      ParentAlert(
        id: 'a3',
        kind: AlertKind.upcomingTest,
        category: AlertCategory.study,
        studentId: aarav,
        title: 'Chapter 4 test on Friday',
        body: 'Opens Friday at 5 PM · 15 questions · 25 min.',
        timeLabel: 'Today',
        actionLabel: 'Set reminder',
        targetId: 'science-ch4-test',
        read: _isRead('a3'),
      ),
      ParentAlert(
        id: 'a4',
        kind: AlertKind.weeklyReport,
        category: AlertCategory.scores,
        studentId: aarav,
        title: 'Weekly report ready',
        body: 'Week 47 report and PDF are ready to view.',
        timeLabel: 'Sun',
        actionLabel: 'Open',
        targetId: 'w47',
        read: _isRead('a4'),
      ),
    ];
  }

  @override
  Future<void> markAlertsRead() async {
    await Future<void>.delayed(_latency);
    _alertsRead = true;
  }

  @override
  Future<void> markAlertRead(String id) async {
    await Future<void>.delayed(_latency);
    _readAlertIds.add(id);
  }

  @override
  Future<void> remindChild(String studentId) async {
    await Future<void>.delayed(_latency);
    await _child(studentId);
  }

  @override
  Future<EveningSummary> eveningSummary() async {
    await Future<void>.delayed(_latency);
    return EveningSummary(
      sentAt: DateTime(2026, 11, 23, 20),
      studentId: DemoStudents.aarav.id,
      headline: 'Aarav’s day is ready',
      body: '1 h 52 m studied · Reflection quiz 82% · 2 doubts asked. Tap to see what he learnt today.',
      secondaryTitle: 'Reflection quiz done',
      secondaryTime: '6:42 PM',
    );
  }
}
