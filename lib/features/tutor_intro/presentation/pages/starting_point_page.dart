import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';
import 'package:sahajpath_app/features/tutor_intro/domain/entities/warmup.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/bloc/warmup_cubits.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/tutor_intro_strings.dart';

/// "Aarav's starting point": per-subject level after the warm-up, and today's plan.
class StartingPointPage extends StatelessWidget {
  const StartingPointPage({super.key});

  @override
  Widget build(BuildContext context) {
    final name =
        context.select<ActiveStudentCubit, Student?>((c) => c.state)?.name ??
        '';
    return Scaffold(
      body: LoadStateView<StartingPointCubit, StartingPoint>(
        skeleton: SkeletonLayout.detail,
        builder: (context, result) => AppPage(
          bottom: PrimaryButton(
            label: TutorIntroStrings.startPlan,
            onPressed: () => context.go(Routes.home),
          ),
          children: [
            Gap.xs,
            const _Banner(),
            Gap.lg,
            AccentHeadline([
              TutorIntroStrings.startingTitleA(name),
              TutorIntroStrings.startingTitleB,
            ], style: AppText.display.copyWith(fontSize: 28)),
            Gap.xxs,
            Text(TutorIntroStrings.startingBody, style: AppText.body),
            Gap.md,
            for (final subject in result.subjects) ...[
              _SubjectResult(subject: subject),
              Gap.xs,
            ],
            Gap.xs,
            Callout(
              color: AppColors.primaryTint,
              child: Row(
                children: [
                  const Icon(
                    Icons.event_available_rounded,
                    color: AppColors.primary,
                    size: 26,
                  ),
                  Gap.sm,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          TutorIntroStrings.planReady,
                          style: AppText.labelSmall,
                        ),
                        Text(
                          TutorIntroStrings.planMeta(
                            result.planLessons,
                            result.planPractice,
                            result.planMinutes,
                          ),
                          style: AppText.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: SizedBox(
        height: 176,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: AppColors.headerSky),
            Image.asset(
              AppAssets.profileReady,
              fit: BoxFit.cover,
              alignment: const Alignment(0, 0.2),
              excludeFromSemantics: true,
            ),
            const Positioned(
              left: AppSpacing.sm,
              top: AppSpacing.md,
              child: FloatingTag(
                label: TutorIntroStrings.warmupDone,
                angle: 0.05,
                leading: TagCheck(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubjectResult extends StatelessWidget {
  const _SubjectResult({required this.subject});

  final SubjectStartingPoint subject;

  @override
  Widget build(BuildContext context) {
    final (kind, label, color) = switch (subject.level) {
      SubjectLevel.practising => (
        StatusKind.practising,
        TutorIntroStrings.practising,
        AppColors.primary,
      ),
      SubjectLevel.needsSupport => (
        StatusKind.needsSupport,
        TutorIntroStrings.needsSupport,
        AppColors.sun,
      ),
      SubjectLevel.improving => (
        StatusKind.improving,
        TutorIntroStrings.improving,
        AppColors.success,
      ),
    };
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Row(
        children: [
          ProgressRing(
            value: subject.percent,
            size: 40,
            strokeWidth: 4.5,
            color: color,
            labelStyle: AppText.caption.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(subject.subject, style: AppText.labelSmall),
                Text(subject.note, style: AppText.caption),
              ],
            ),
          ),
          StatusBadge(kind: kind, label: label),
        ],
      ),
    );
  }
}
