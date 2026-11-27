import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/features/student_home/domain/entities/home_overview.dart';
import 'package:sahajpath_app/features/student_home/domain/repositories/home_repository.dart';

/// Demo Home data (matches the approved design) until the learning-progress API exists.
class MockHomeRepository implements HomeRepository {
  static const _latency = Duration(milliseconds: 250);

  @override
  Future<HomeOverview> overview(String studentId) async {
    await Future<void>.delayed(_latency);
    return const HomeOverview(
      streakDays: 7,
      unreadNotifications: 4,
      todayMinutes: 35,
      dailyGoalMinutes: 60,
      suggestedPractice: [
        SuggestedPractice(
          testId: 'test_weak_decimals',
          title: 'Decimals',
          subject: 'Maths',
          questionCount: 5,
          minutes: 5,
          reason: 'Weak spot',
        ),
        SuggestedPractice(
          testId: 'test_reflection_quiz',
          title: 'Reflection quiz',
          subject: 'Science',
          questionCount: 10,
          minutes: 15,
          reason: 'Due today',
        ),
      ],
      plan: TodayPlan(
        minutesLeft: 45,
        goalHours: 90,
        items: [
          PlanItem(
            kind: PlanItemKind.video,
            title: 'What is light?',
            status: PlanItemStatus.done,
          ),
          PlanItem(
            kind: PlanItemKind.practice,
            title: 'Fractions',
            status: PlanItemStatus.done,
          ),
          PlanItem(
            kind: PlanItemKind.video,
            title: 'Laws of reflection',
            status: PlanItemStatus.now,
          ),
          PlanItem(
            kind: PlanItemKind.homework,
            title: 'Light quiz',
            status: PlanItemStatus.due,
            dueLabel: '7 PM',
          ),
        ],
      ),
      continueLesson: ContinueLesson(
        lessonId: 'sci-4-2',
        title: 'Laws of reflection',
        subject: 'Science',
        duration: '11:30',
        resumeAt: '4:12',
        thumbnail: AppAssets.lessonReflection,
      ),
      subjects: [
        SubjectProgress(
          id: 'maths',
          name: 'Maths',
          progress: 0.72,
          tone: SubjectTone.blue,
          chaptersDone: 9,
          chaptersTotal: 14,
        ),
        SubjectProgress(
          id: 'science',
          name: 'Science',
          progress: 0.48,
          tone: SubjectTone.yellow,
          chaptersDone: 4,
          chaptersTotal: 12,
        ),
        SubjectProgress(
          id: 'english',
          name: 'English',
          progress: 0.86,
          tone: SubjectTone.green,
          chaptersDone: 8,
          chaptersTotal: 10,
        ),
      ],
    );
  }
}
