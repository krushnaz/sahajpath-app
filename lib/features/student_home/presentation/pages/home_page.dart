import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/assignments/presentation/widgets/homework_home_section.dart';
import 'package:sahajpath_app/features/authentication/presentation/widgets/account_actions.dart';
import 'package:sahajpath_app/features/learn/data/repositories/learn_repository_impl.dart';
import 'package:sahajpath_app/features/learn/presentation/widgets/learn_widgets.dart';
import 'package:sahajpath_app/features/profile_selection/presentation/widgets/child_avatar.dart'
    as avatar;
import 'package:sahajpath_app/features/student_home/domain/entities/home_overview.dart';
import 'package:sahajpath_app/features/student_home/presentation/bloc/home_cubit.dart';
import 'package:sahajpath_app/features/student_home/presentation/student_home_strings.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

/// Child app Home tab: greeting header with streak and today's minutes, daily goal ring,
/// continue learning, today's plan, subjects with progress, suggested practice and help.
///
/// Every section copes with missing data (no lesson to resume, no subjects, no suggestions),
/// so partial backend responses still render a complete screen.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LoadStateView<HomeCubit, HomeView>(
        skeleton: SkeletonLayout.dashboard,
        builder: (context, view) => _HomeContent(view: view),
      ),
    );
  }
}

/// The child's avatar: boy/girl artwork from the gender chosen at setup, otherwise the initial
/// (see [defaultAvatarAsset]).
Widget avatarFor(Student? child, {double size = 48}) => child == null
    ? SizedBox.square(dimension: size)
    : avatar.ChildAvatar(student: child, size: size);

Color toneColor(SubjectTone tone) => switch (tone) {
  SubjectTone.blue => AppColors.primary,
  SubjectTone.yellow => AppColors.sun,
  SubjectTone.green => AppColors.success,
  SubjectTone.orange => AppColors.warning,
};

Color _toneTint(SubjectTone tone) => switch (tone) {
  SubjectTone.blue => AppColors.primaryTint,
  SubjectTone.yellow || SubjectTone.orange => AppColors.warningTint,
  SubjectTone.green => AppColors.successTint,
};

/// Icon colour for a tone: yellow uses orange text colour for contrast on light tints.
Color _toneInk(SubjectTone tone) => switch (tone) {
  SubjectTone.yellow => AppColors.warningText,
  _ => toneColor(tone),
};

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.view});

  final HomeView view;

  @override
  Widget build(BuildContext context) {
    final child = context.select<ActiveStudentCubit, Student?>((c) => c.state);
    final overview = view.overview;
    final section = AppSpacing.pagePadding;
    // The avatar/greeting bar stays pinned; everything below it scrolls (and refreshes).
    return Column(
      children: [
        _HeaderBar(child: child, period: view.period, overview: overview),
        Expanded(
          child: RefreshIndicator(
            onRefresh: context.read<HomeCubit>().load,
            child: _HomeScroll(overview: overview, section: section),
          ),
        ),
      ],
    );
  }
}

class _HomeScroll extends StatelessWidget {
  const _HomeScroll({required this.overview, required this.section});

  final HomeOverview overview;
  final EdgeInsets section;

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        // The blue header background stops part-way down the goal card, so the card
        // overlaps it without leaving a gap below.
        Stack(
          children: [
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              bottom: _goalOverlap,
              child: _HeaderBackground(),
            ),
            Column(
              children: [
                _HeaderStats(overview: overview),
                Padding(
                  padding: section,
                  child: _GoalCard(overview: overview),
                ),
              ],
            ),
          ],
        ),
        Gap.xl,
        Padding(
          padding: section,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionHeader(
                title: StudentHomeStrings.continueLearning,
                actionLabel: StudentHomeStrings.seeAll,
                onAction: () => context.go(Routes.learn),
              ),
              Gap.sm,
              if (overview.continueLesson != null)
                _ContinueCard(lesson: overview.continueLesson!)
              else
                const _StartLearningCard(),
              Gap.xl,
              if (overview.upNext != null) ...[
                _UpNextCard(next: overview.upNext!),
                Gap.xl,
              ],
              if (overview.plan.items.isNotEmpty) ...[
                _PlanCard(plan: overview.plan),
                Gap.xl,
              ],
              // Open homework (Full Step 3); hidden when there is none.
              if (context.select<ActiveStudentCubit, String?>(
                    (c) => c.state?.id,
                  )
                  case final studentId?)
                HomeworkHomeSection(
                  studentId: studentId,
                  reloadSignal: identityHashCode(overview),
                ),
              SectionHeader(
                title: StudentHomeStrings.yourSubjects,
                actionLabel: StudentHomeStrings.all,
                onAction: () => context.go(Routes.learn),
              ),
              Gap.sm,
              if (overview.subjects.isEmpty)
                const _InlineNote(
                  icon: Icons.auto_stories_rounded,
                  text: StudentHomeStrings.noSubjects,
                )
              else
                _SubjectGrid(subjects: overview.subjects),
              if (overview.suggestedPractice.isNotEmpty) ...[
                Gap.xl,
                SectionHeader(
                  title: StudentHomeStrings.suggestedPractice,
                  actionLabel: StudentHomeStrings.seeAll,
                  onAction: () => context.go(Routes.practice),
                ),
                Gap.sm,
                for (final p in overview.suggestedPractice) ...[
                  _SuggestedCard(practice: p),
                  Gap.xs,
                ],
              ],
              Gap.lg,
              const _HelpCallout(),
            ],
          ),
        ),
      ],
    );
  }
}

/// How far up from the bottom of the goal card the blue header ends.
const _goalOverlap = 56.0;

class _HeaderBackground extends StatelessWidget {
  const _HeaderBackground();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: _headerGradient,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(AppRadius.sheet),
        ),
      ),
    );
  }
}

const _headerGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [AppColors.primary, AppColors.primaryBright],
);

/// Pinned top bar on blue: avatar, greeting, name, class/board and quick actions.
class _HeaderBar extends StatelessWidget {
  const _HeaderBar({
    required this.child,
    required this.period,
    required this.overview,
  });

  final Student? child;
  final GreetingPeriod period;
  final HomeOverview overview;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    final student = child;
    const onHeader = Colors.white;
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: _headerGradient),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          topInset + AppSpacing.sm,
          AppSpacing.xs,
          0,
        ),
        child: Row(
          children: [
            Semantics(
              button: true,
              label: StudentHomeStrings.myProfile,
              child: GestureDetector(
                onTap: () => _showAccountSheet(context),
                child: Container(
                  padding: const EdgeInsets.all(2.5),
                  decoration: const BoxDecoration(
                    color: onHeader,
                    shape: BoxShape.circle,
                  ),
                  child: avatarFor(student),
                ),
              ),
            ),
            Gap.sm,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    StudentHomeStrings.greeting(period),
                    style: AppText.caption.copyWith(
                      color: onHeader.withValues(alpha: 0.85),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    student?.name ?? '',
                    style: AppText.titleLarge.copyWith(color: onHeader),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (student != null)
                    Text(
                      StudentHomeStrings.classBoardLine(
                        student.grade,
                        student.board,
                      ),
                      style: AppText.caption.copyWith(
                        color: onHeader.withValues(alpha: 0.85),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            IconButton(
              tooltip: AccountActions.parentDashboard,
              onPressed: () => AccountActions.openParentDashboard(context),
              icon: const Icon(Icons.family_restroom_rounded, color: onHeader),
            ),
            IconButton(
              tooltip: StudentHomeStrings.notifications,
              onPressed: () => context.push(Routes.notifications),
              icon: Badge(
                isLabelVisible: overview.unreadNotifications > 0,
                backgroundColor: AppColors.sun,
                smallSize: 9,
                child: const Icon(
                  Icons.notifications_none_rounded,
                  color: onHeader,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Streak and today's minutes, on the blue background under the pinned bar.
class _HeaderStats extends StatelessWidget {
  const _HeaderStats({required this.overview});

  final HomeOverview overview;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        AppSpacing.lg,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              label: StudentHomeStrings.streakLabel(overview.streakDays),
              excludeSemantics: true,
              child: _HeaderStat(
                icon: Icons.local_fire_department_rounded,
                iconColor: AppColors.sun,
                value: '${overview.streakDays}',
                label: StudentHomeStrings.dayStreak,
              ),
            ),
          ),
          Gap.xs,
          Expanded(
            child: _HeaderStat(
              icon: Icons.timer_outlined,
              iconColor: AppColors.headerMint,
              value: '${overview.todayMinutes}',
              label: StudentHomeStrings.minToday,
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderStat extends StatelessWidget {
  const _HeaderStat({
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 22),
          Gap.xs,
          Text(
            value,
            style: AppText.title.copyWith(color: Colors.white, height: 1.1),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: AppText.caption.copyWith(
                color: Colors.white.withValues(alpha: 0.9),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Daily goal ring overlapping the header. Without a goal it tracks today's plan.
class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.overview});

  final HomeOverview overview;

  @override
  Widget build(BuildContext context) {
    final goal = overview.dailyGoalMinutes;
    final hasGoal = goal != null && goal > 0;
    final progress = overview.goalProgress;
    final reached = hasGoal && overview.todayMinutes >= goal;
    final title = hasGoal
        ? StudentHomeStrings.goalLine(overview.todayMinutes, goal)
        : StudentHomeStrings.doneOf(
            overview.plan.done,
            overview.plan.items.length,
          );
    final message = !hasGoal
        ? StudentHomeStrings.planOnlyBody
        : reached
        ? StudentHomeStrings.goalReached
        : StudentHomeStrings.goalLeft(goal - overview.todayMinutes);
    return AppCard(
      shadow: true,
      radius: AppRadius.xl,
      onTap: () => overview.plan.items.isEmpty
          ? context.go(Routes.progress)
          : context.push(Routes.todayPlan),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          ProgressRing(
            value: progress,
            size: 76,
            strokeWidth: 9,
            color: reached ? AppColors.success : AppColors.primary,
            labelStyle: AppText.label.copyWith(fontWeight: FontWeight.w800),
          ),
          Gap.md,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Overline(
                  hasGoal
                      ? StudentHomeStrings.dailyGoal
                      : StudentHomeStrings.todaysPlan,
                ),
                Gap.xxs,
                Text(title, style: AppText.title),
                Gap.xxs,
                Text(
                  message,
                  style: AppText.caption.copyWith(
                    color: reached ? AppColors.success : AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: AppColors.textSubtle),
        ],
      ),
    );
  }
}

/// Prominent resume card: big thumbnail with a play button, title and resume point.
class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.lesson});

  final ContinueLesson lesson;

  @override
  Widget build(BuildContext context) {
    final lessonId = lesson.lessonId;
    final subjectId = lesson.subjectId;
    final chapterId = lesson.chapterId;
    void open() {
      if (lessonId != null) {
        context.push(Routes.lesson(lessonId));
      } else if (subjectId != null && chapterId != null) {
        context.go(Routes.chapter(subjectId, chapterId));
      } else {
        context.go(Routes.learn);
      }
    }

    final style = SubjectStyle.of(
      LearnRepositoryImpl.subjectKind(lesson.subject, null),
    );
    final thumbnail = lesson.thumbnail;
    final resumeAt = lesson.resumeAt;
    final duration = lesson.duration;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: open,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AspectRatio(
                aspectRatio: 16 / 7,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (thumbnail != null)
                      Image.asset(
                        thumbnail,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                      )
                    else
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              style.color,
                              style.color.withValues(alpha: 0.6),
                            ],
                          ),
                        ),
                        child: Align(
                          alignment: const Alignment(0.85, 0),
                          child: Icon(
                            style.icon,
                            size: 72,
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                      ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00000000), Color(0x99000000)],
                        ),
                      ),
                    ),
                    Center(
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: AppShadows.floating,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          size: 36,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                    if (duration != null)
                      Positioned(
                        right: AppSpacing.sm,
                        bottom: AppSpacing.sm,
                        child: InfoPill(
                          label: duration,
                          background: const Color(0xB3000000),
                          foreground: Colors.white,
                        ),
                      ),
                    Positioned(
                      left: AppSpacing.sm,
                      top: AppSpacing.sm,
                      child: InfoPill(
                        label: lesson.subject,
                        background: Colors.white,
                        foreground: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            lesson.title,
                            style: AppText.label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Gap.xxs,
                          Text(
                            resumeAt != null
                                ? StudentHomeStrings.resume(
                                    lesson.subject,
                                    resumeAt,
                                  )
                                : StudentHomeStrings.pickUp(
                                    lesson.subject,
                                    lesson.detail,
                                  ),
                            style: AppText.caption.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Gap.xs,
                    PillButton(
                      label: StudentHomeStrings.resumeAction,
                      icon: Icons.play_arrow_rounded,
                      onPressed: open,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown when there is no lesson to resume yet.
class _StartLearningCard extends StatelessWidget {
  const _StartLearningCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.primaryTint,
      borderColor: null,
      radius: AppRadius.xl,
      onTap: () => context.go(Routes.learn),
      child: Row(
        children: [
          const IconTile(
            icon: Icons.rocket_launch_rounded,
            color: AppColors.primary,
            background: AppColors.surface,
            size: 48,
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(StudentHomeStrings.startTitle, style: AppText.labelSmall),
                Text(StudentHomeStrings.startBody, style: AppText.caption),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_rounded, color: AppColors.primary),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan});

  final TodayPlan plan;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      radius: AppRadius.xl,
      onTap: () => context.push(Routes.todayPlan),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Overline(StudentHomeStrings.todaysPlan),
                    Gap.xxs,
                    Text(
                      plan.goalMinutes != null
                          ? StudentHomeStrings.minutesDoneOf(
                              plan.doneMinutes,
                              plan.goalMinutes!,
                            )
                          : StudentHomeStrings.doneOf(
                              plan.done,
                              plan.items.length,
                            ),
                      style: AppText.title,
                    ),
                    Text(
                      plan.goalHours > 0
                          ? StudentHomeStrings.planMeta(
                              plan.minutesLeft,
                              plan.goalHours,
                            )
                          : StudentHomeStrings.minutesLeftToday(
                              plan.minutesLeft,
                            ),
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
              ProgressRing(
                value: plan.progress,
                size: 52,
                strokeWidth: 6,
                labelStyle: AppText.caption.copyWith(
                  color: AppColors.ink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Gap.xs,
          AppProgressBar(value: plan.progress, height: 6),
          Gap.xs,
          for (final item in plan.items) _PlanRow(item: item),
        ],
      ),
    );
  }
}

class _PlanRow extends StatelessWidget {
  const _PlanRow({required this.item});

  final PlanItem item;

  @override
  Widget build(BuildContext context) {
    final kind = switch (item.kind) {
      PlanItemKind.video => StudentHomeStrings.video,
      PlanItemKind.practice => StudentHomeStrings.practice,
      PlanItemKind.homework => StudentHomeStrings.homework,
    };
    final (
      Widget icon,
      String status,
      Color statusColor,
    ) = switch (item.status) {
      PlanItemStatus.done => (
        const Icon(
          Icons.check_circle_rounded,
          color: AppColors.success,
          size: 20,
        ),
        StudentHomeStrings.done,
        AppColors.success,
      ),
      PlanItemStatus.now => (
        const Icon(
          Icons.play_circle_fill_rounded,
          color: AppColors.primary,
          size: 20,
        ),
        StudentHomeStrings.now,
        AppColors.primary,
      ),
      PlanItemStatus.due || PlanItemStatus.upcoming => (
        const Icon(Icons.watch_outlined, color: AppColors.textSubtle, size: 20),
        item.dueLabel != null
            ? StudentHomeStrings.due(item.dueLabel!)
            : item.minutes != null && item.minutes! > 0
            ? StudentHomeStrings.minutes(item.minutes!)
            : '',
        item.dueLabel != null ? AppColors.warningText : AppColors.textSubtle,
      ),
    };
    final done = item.status == PlanItemStatus.done;
    final reason = item.reason;
    final row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          icon,
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$kind · ${item.title}',
                  style: AppText.labelSmall.copyWith(
                    fontWeight: FontWeight.w500,
                    color: done ? AppColors.textMuted : AppColors.ink,
                    decoration: done ? TextDecoration.lineThrough : null,
                    decorationColor: AppColors.textDisabled,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (reason != null && reason.isNotEmpty)
                  Text(
                    reason,
                    style: AppText.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          Gap.xs,
          Text(
            status,
            style: AppText.caption.copyWith(
              color: statusColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
    // Rows with a target open it; others fall through to the card (today's plan screen).
    if (!item.hasTarget) return row;
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      onTap: () => _openTarget(
        context,
        lessonId: item.lessonId,
        practiceSetId: item.practiceSetId,
      ),
      child: row,
    );
  }
}

/// Opens a tutor suggestion: a practice set wins over a lesson.
void _openTarget(
  BuildContext context, {
  String? lessonId,
  String? practiceSetId,
}) {
  if (practiceSetId != null) {
    context.push(Routes.testIntro(practiceSetId));
  } else if (lessonId != null) {
    context.push(Routes.lesson(lessonId));
  }
}

/// The tutor's top suggestion with its reason ("Time to revise Fractions").
class _UpNextCard extends StatelessWidget {
  const _UpNextCard({required this.next});

  final UpNext next;

  @override
  Widget build(BuildContext context) {
    void open() => _openTarget(
      context,
      lessonId: next.lessonId,
      practiceSetId: next.practiceSetId,
    );
    final style = SubjectStyle.of(
      LearnRepositoryImpl.subjectKind(next.subject, null),
    );
    final icon = switch (next.kind) {
      UpNextKind.revision => Icons.history_rounded,
      UpNextKind.remedial => Icons.bolt_rounded,
      UpNextKind.continueLesson || UpNextKind.nextTopic =>
        next.practiceSetId != null
            ? Icons.checklist_rounded
            : Icons.play_arrow_rounded,
    };
    final meta = StudentHomeStrings.upNextMeta(next.subject, next.minutes);
    return AppCard(
      radius: AppRadius.xl,
      onTap: open,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Overline(StudentHomeStrings.upNext),
          Gap.xs,
          Row(
            children: [
              IconTile(
                icon: icon,
                color: style.color,
                background: style.tint,
                size: 44,
              ),
              Gap.sm,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      next.topic,
                      style: AppText.labelSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (meta.isNotEmpty)
                      Text(
                        meta,
                        style: AppText.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    if (next.reason.isNotEmpty) ...[
                      Gap.xxs,
                      Text(
                        next.reason,
                        style: AppText.caption.copyWith(
                          color: AppColors.textMuted,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              Gap.xs,
              PillButton(label: StudentHomeStrings.start, onPressed: open),
            ],
          ),
        ],
      ),
    );
  }
}

/// Two-column grid of coloured subject tiles with progress.
class _SubjectGrid extends StatelessWidget {
  const _SubjectGrid({required this.subjects});

  final List<SubjectProgress> subjects;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = AppSpacing.sm;
        final width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final s in subjects)
              SizedBox(
                width: width,
                child: _SubjectTile(subject: s),
              ),
          ],
        );
      },
    );
  }
}

class _SubjectTile extends StatelessWidget {
  const _SubjectTile({required this.subject});

  final SubjectProgress subject;

  @override
  Widget build(BuildContext context) {
    final color = toneColor(subject.tone);
    final icon = SubjectStyle.of(
      LearnRepositoryImpl.subjectKind(subject.name, subject.id),
    ).icon;
    final done = subject.chaptersDone;
    final total = subject.chaptersTotal;
    return AppCard(
      color: _toneTint(subject.tone),
      borderColor: null,
      radius: AppRadius.xl,
      padding: const EdgeInsets.all(14),
      onTap: () => context.go(Routes.subject(subject.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconTile(
                icon: icon,
                color: _toneInk(subject.tone),
                background: AppColors.surface,
                size: 40,
              ),
              const Spacer(),
              Text(
                StudentHomeStrings.percent(subject.progress),
                style: AppText.labelSmall.copyWith(
                  color: _toneInk(subject.tone),
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          Gap.sm,
          Text(
            subject.name,
            style: AppText.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            done != null && total != null && total > 0
                ? StudentHomeStrings.chaptersLine(done, total)
                : StudentHomeStrings.keepGoing,
            style: AppText.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Gap.xs,
          AppProgressBar(
            value: subject.progress,
            height: 6,
            color: color,
            trackColor: AppColors.surface,
          ),
        ],
      ),
    );
  }
}

class _SuggestedCard extends StatelessWidget {
  const _SuggestedCard({required this.practice});

  final SuggestedPractice practice;

  @override
  Widget build(BuildContext context) {
    void open() => context.push(Routes.testIntro(practice.testId));
    final kind = LearnRepositoryImpl.subjectKind(practice.subject, null);
    final style = SubjectStyle.of(kind);
    final meta = StudentHomeStrings.practiceMeta(
      practice.subject,
      practice.questionCount,
      practice.minutes,
    );
    return AppCard(
      onTap: open,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          IconTile(
            icon: Icons.bolt_rounded,
            color: style.color,
            background: style.tint,
            size: 44,
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  practice.title,
                  style: AppText.labelSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  meta,
                  style: AppText.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (practice.reason != null) ...[
                  Gap.xxs,
                  InfoPill(
                    label: practice.reason!,
                    background: AppColors.warningTint,
                    foreground: AppColors.warningText,
                  ),
                ],
              ],
            ),
          ),
          Gap.xs,
          PillButton(label: StudentHomeStrings.start, onPressed: open),
        ],
      ),
    );
  }
}

class _HelpCallout extends StatelessWidget {
  const _HelpCallout();

  @override
  Widget build(BuildContext context) {
    return Callout(
      onTap: () => context.push(Routes.tutorChat),
      child: Row(
        children: [
          const IconTile(
            icon: Icons.chat_rounded,
            color: AppColors.warning,
            background: AppColors.surface,
            size: 44,
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(StudentHomeStrings.stuckTitle, style: AppText.labelSmall),
                Text(StudentHomeStrings.stuckBody, style: AppText.caption),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_rounded, color: AppColors.inkSoft),
        ],
      ),
    );
  }
}

class _InlineNote extends StatelessWidget {
  const _InlineNote({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.surfaceMuted,
      borderColor: null,
      child: Row(
        children: [
          Icon(icon, color: AppColors.textSubtle),
          Gap.sm,
          Expanded(child: Text(text, style: AppText.bodySmall)),
        ],
      ),
    );
  }
}

/// Avatar menu on Home, in the app's sheet style: the child's profile, hand the phone to
/// another child, or open the parent dashboard (behind a grown-ups check).
void _showAccountSheet(BuildContext context) {
  final child = context.read<ActiveStudentCubit>().state;
  showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      void run(void Function() action) {
        Navigator.pop(sheetContext);
        action();
      }

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            0,
            AppSpacing.page,
            AppSpacing.md,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  avatarFor(child),
                  Gap.sm,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(child?.name ?? '', style: AppText.title),
                        if (child != null)
                          Text(
                            StudentHomeStrings.classLine(child.grade),
                            style: AppText.caption,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              Gap.md,
              SettingsGroup(
                children: [
                  SettingsRow(
                    icon: Icons.person_outline_rounded,
                    title: StudentHomeStrings.myProfile,
                    onTap: () => run(() => context.push(Routes.myProfile)),
                  ),
                  SettingsRow(
                    icon: Icons.switch_account_rounded,
                    title: AccountActions.switchProfile,
                    subtitle: StudentHomeStrings.switchProfileHint,
                    onTap: () =>
                        run(() => AccountActions.switchToProfiles(context)),
                  ),
                  SettingsRow(
                    icon: Icons.family_restroom_rounded,
                    title: AccountActions.parentDashboard,
                    subtitle: StudentHomeStrings.parentDashboardHint,
                    onTap: () =>
                        run(() => AccountActions.openParentDashboard(context)),
                  ),
                  SettingsRow(
                    icon: Icons.logout_rounded,
                    title: AccountActions.logOut,
                    titleColor: AppColors.danger,
                    onTap: () =>
                        run(() => AccountActions.confirmSignOut(context)),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
}
