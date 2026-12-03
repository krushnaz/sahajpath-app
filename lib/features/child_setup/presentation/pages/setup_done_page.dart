import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/child_setup/domain/entities/learning_preferences.dart';
import 'package:sahajpath_app/features/child_setup/domain/entities/setup_options.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/child_setup_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/setup_options_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/child_setup_strings.dart';
import 'package:sahajpath_app/features/profile_selection/presentation/widgets/child_avatar.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

/// "Aarav's tutor is ready!" — a summary of what setup collected.
class SetupDonePage extends StatelessWidget {
  const SetupDonePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ChildSetupCubit>().state;
    final student = state.created;
    final prefs = state.preferences;
    if (student == null || prefs == null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => context.go(Routes.profiles),
      );
      return const Scaffold(body: LoadingView(layout: SkeletonLayout.detail));
    }
    final height = MediaQuery.sizeOf(context).height;
    return IllustratedScaffold(
      illustration: AppAssets.profileReady,
      headerColor: AppColors.headerSky,
      headerHeight: height * 0.3,
      illustrationAlignment: const Alignment(0, 0.4),
      leading: AppBackButton(onPressed: () => context.go(Routes.profiles)),
      tags: const [
        PositionedTag(
          left: AppSpacing.page,
          top: 64,
          child: FloatingTag(
            label: ChildSetupStrings.profileReady,
            angle: 3 * math.pi / 180,
            leading: TagCheck(),
          ),
        ),
        PositionedTag(
          right: 40,
          top: 92,
          child: FloatingTag(
            label: ChildSetupStrings.day1,
            angle: -3 * math.pi / 180,
            background: AppColors.sun,
            leading: Text('🔥', style: TextStyle(fontSize: 13)),
          ),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AccentHeadline([
            ChildSetupStrings.readyTitleA(student.name),
            ChildSetupStrings.readyTitleB,
          ]),
          Gap.xs,
          Text(ChildSetupStrings.readyBody, style: AppText.body),
          Gap.lg,
          _SummaryCard(student: student, prefs: prefs),
        ],
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            label: ChildSetupStrings.startWarmup,
            onPressed: () {
              context.read<ActiveStudentCubit>().select(student);
              // Straight to the quick warm-up (the "Meet your AI tutor" intro was dropped).
              context.go(Routes.warmupIntro);
            },
          ),
          Gap.xs,
          LinkButton(
            label: ChildSetupStrings.addAnother,
            icon: Icons.person_add_alt_outlined,
            style: AppText.label,
            onPressed: () {
              context.read<ChildSetupCubit>().startAnother();
              context.go(Routes.childSetup);
            },
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.student, required this.prefs});

  final Student student;
  final LearningPreferences prefs;

  @override
  Widget build(BuildContext context) {
    // Master Admin names for the stored codes (codes are shown if options are unavailable).
    final options =
        context.watch<SetupOptionsCubit>().state.data ??
        const SetupOptions(boards: [], languages: [], interests: []);
    final loves = [
      for (final e in prefs.subjectFeelings.entries)
        if (e.value == SubjectFeeling.love) e.key,
    ];
    final toughs = [
      for (final e in prefs.subjectFeelings.entries)
        if (e.value == SubjectFeeling.tough) e.key,
    ];
    return AppCard(
      color: AppColors.background,
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              ChildAvatar(student: student, size: 56),
              Gap.sm,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(student.name, style: AppText.title),
                    Text(
                      '${ChildSetupStrings.classLabel(student.grade)} · '
                      '${options.boardName(student.board)} · '
                      '${options.languageName(prefs.medium)} medium',
                      style: AppText.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Divider(),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final interest in student.interests)
                InfoPill(
                  label: interest,
                  emoji: options.interestEmoji(interest),
                  background: AppColors.primaryTint,
                  foreground: AppColors.primary,
                ),
              for (final s in loves)
                InfoPill(
                  label: options.subjectName(s),
                  emoji: '❤️',
                  background: AppColors.successTint,
                  foreground: AppColors.success,
                ),
              for (final s in toughs)
                InfoPill(
                  label: options.subjectName(s),
                  emoji: '😓',
                  background: AppColors.warningTint,
                  foreground: AppColors.warningText,
                ),
            ],
          ),
          Gap.sm,
          Row(
            children: [
              const Icon(
                Icons.watch_outlined,
                size: 16,
                color: AppColors.textSubtle,
              ),
              Gap.xs,
              Expanded(
                child: Text(
                  ChildSetupStrings.summaryLine(
                    prefs.dailyGoalMinutes,
                    prefs.bestTime,
                    prefs.reminderEnabled,
                  ),
                  style: AppText.caption,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
