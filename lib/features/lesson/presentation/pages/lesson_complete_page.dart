import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/lesson.dart';
import 'package:sahajpath_app/features/lesson/presentation/bloc/lesson_summary_cubit.dart';
import 'package:sahajpath_app/features/lesson/presentation/lesson_strings.dart';
import 'package:sahajpath_app/features/lesson/presentation/widgets/lesson_details.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

/// "Lesson complete": stats, concept stage change, up next (auto-plays) and practice.
class LessonCompletePage extends StatelessWidget {
  const LessonCompletePage({super.key, this.autoPlay = true});

  /// Auto-play the next lesson after [autoPlaySeconds]. Off in screenshot tests.
  final bool autoPlay;
  static const autoPlaySeconds = 5;

  void _close(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.learn);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LoadStateView<LessonSummaryCubit, LessonSummary>(
          skeleton: SkeletonLayout.detail,
          builder: (context, summary) => Column(
            children: [
              PageHeader(
                title: LessonStrings.lessonComplete,
                subtitle: LessonStrings.completeSubtitle(
                  summary.subjectName,
                  summary.chapterNumber,
                  summary.lessonTitle,
                ),
                showBack: false,
                leading: CircleIconButton(
                  icon: Icons.close_rounded,
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                  size: 40,
                  onPressed: () => _close(context),
                ),
              ),
              Expanded(
                child: _SummaryBody(summary: summary, autoPlay: autoPlay),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.xs,
                  AppSpacing.page,
                  AppSpacing.md,
                ),
                // No practice set for this lesson yet: go back instead of opening an empty test.
                child: summary.practiceQuestionCount > 0
                    ? PrimaryButton(
                        label: LessonStrings.practiseQuestions(
                          summary.practiceQuestionCount,
                        ),
                        onPressed: () => context.push(
                          Routes.testIntro(summary.practiceTestId),
                        ),
                      )
                    : PrimaryButton(
                        label: LessonStrings.backToLessons,
                        onPressed: () => context.canPop()
                            ? context.pop()
                            : context.go(Routes.learn),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummaryBody extends StatefulWidget {
  const _SummaryBody({required this.summary, required this.autoPlay});

  final LessonSummary summary;
  final bool autoPlay;

  @override
  State<_SummaryBody> createState() => _SummaryBodyState();
}

class _SummaryBodyState extends State<_SummaryBody> {
  Timer? _timer;
  var _secondsLeft = LessonCompletePage.autoPlaySeconds;

  @override
  void initState() {
    super.initState();
    if (widget.autoPlay && widget.summary.upNext != null) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (_secondsLeft <= 1) {
          timer.cancel();
          _openNext();
        } else {
          setState(() => _secondsLeft--);
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _openNext() {
    _timer?.cancel();
    final next = widget.summary.upNext;
    if (next != null && mounted) {
      context.pushReplacement(Routes.lesson(next.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.summary;
    final name = context.select((ActiveStudentCubit c) => c.state?.name);
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xs,
        AppSpacing.page,
        AppSpacing.md,
      ),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: SizedBox(
            height: 168,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  AppAssets.lessonComplete,
                  fit: BoxFit.cover,
                  alignment: const Alignment(0.4, 0.2),
                  excludeFromSemantics: true,
                ),
                Positioned(
                  left: 12,
                  top: 18,
                  child: FloatingTag(
                    label: LessonStrings.lessonDone(
                      s.lessonNumber,
                      s.lessonCount,
                    ),
                    leading: const TagCheck(),
                    angle: 3 * math.pi / 180,
                  ),
                ),
              ],
            ),
          ),
        ),
        Gap.lg,
        AccentHeadline([
          '',
          LessonStrings.niceWork,
          LessonStrings.niceWorkName(name),
        ], style: AppText.display.copyWith(fontSize: 28)),
        Gap.xs,
        Text(
          LessonStrings.summaryBody(
            s.doubtsAsked,
            s.checksRight,
            s.checksTotal,
          ),
          style: AppText.body,
        ),
        Gap.md,
        Row(
          children: [
            Expanded(
              child: StatTile(
                icon: Icons.schedule_rounded,
                value: LessonStrings.minutes(s.minutesWatched),
                label: LessonStrings.watched,
              ),
            ),
            Gap.xs,
            Expanded(
              child: StatTile(
                icon: Icons.sticky_note_2_rounded,
                iconColor: AppColors.warning,
                value: LessonStrings.doubts(s.doubtsAsked),
                label: LessonStrings.asked,
              ),
            ),
            Gap.xs,
            Expanded(
              child: StatTile(
                icon: Icons.check_circle_rounded,
                iconColor: AppColors.success,
                value: LessonStrings.checks(s.checksRight, s.checksTotal),
                label: LessonStrings.checksRight,
              ),
            ),
          ],
        ),
        Gap.sm,
        Callout(
          color: AppColors.primaryTint,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                LessonStrings.concept(s.conceptName),
                style: AppText.labelSmall,
              ),
              Gap.sm,
              Row(
                children: [
                  StageBadge(stage: s.conceptFrom),
                  Gap.sm,
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 18,
                    color: AppColors.inkSoft,
                  ),
                  Gap.sm,
                  StageBadge(stage: s.conceptTo),
                ],
              ),
            ],
          ),
        ),
        if (s.upNext != null) ...[
          Gap.sm,
          AppCard(
            padding: const EdgeInsets.all(10),
            onTap: _openNext,
            child: Row(
              children: [
                VideoThumbnail(
                  image: s.upNext!.posterImage,
                  duration: LessonStrings.countdown(s.upNext!.duration),
                ),
                Gap.sm,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        LessonStrings.upNextTitle(s.upNext!.title),
                        style: AppText.labelSmall,
                      ),
                      Gap.xxs,
                      Text(
                        LessonStrings.autoPlays(
                          s.upNext!.duration,
                          _secondsLeft,
                        ),
                        style: AppText.caption,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.play_circle_outline_rounded,
                  color: AppColors.textSubtle,
                  size: 28,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
