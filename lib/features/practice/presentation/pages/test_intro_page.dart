import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/practice/domain/entities/test_entities.dart';
import 'package:sahajpath_app/features/practice/presentation/bloc/practice_cubits.dart';
import 'package:sahajpath_app/features/practice/presentation/practice_strings.dart';

/// Before a test: what it covers, the rules and "Start test".
class TestIntroPage extends StatelessWidget {
  const TestIntroPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: LoadStateView<TestIntroCubit, TestPaper>(
        skeleton: SkeletonLayout.detail,
        builder: (context, paper) => _IntroView(paper: paper),
      ),
    );
  }
}

class _IntroView extends StatelessWidget {
  const _IntroView({required this.paper});

  final TestPaper paper;

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.sizeOf(context).height;
    final words = paper.title.split(' ');
    final titleA = words.length > 1
        ? '${words.sublist(0, words.length - 1).join(' ')} '
        : '';
    final titleB = words.last;
    final minutes = paper.timeLimit.inMinutes;

    return IllustratedScaffold(
      illustration: AppAssets.testIntro,
      headerColor: AppColors.headerCream,
      headerHeight: height * 0.34,
      illustrationAlignment: const Alignment(0.4, 0.6),
      leading: const AppBackButton(),
      tags: [
        PositionedTag(
          left: AppSpacing.page,
          top: 64,
          child: FloatingTag(
            label: paper.timed
                ? PracticeStrings.timed(minutes)
                : PracticeStrings.untimed,
            angle: 3 * math.pi / 180,
            leading: const Icon(
              Icons.timer_rounded,
              size: 16,
              color: AppColors.warning,
            ),
          ),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AccentHeadline([titleA, titleB]),
          Gap.xs,
          if (paper.description.isNotEmpty)
            Text(paper.description, style: AppText.body),
          Gap.md,
          Row(
            children: [
              Expanded(
                child: _IntroStat(
                  icon: Icons.checklist_rounded,
                  color: AppColors.primary,
                  value: '${paper.questions.length}',
                  label: PracticeStrings.questions,
                ),
              ),
              Gap.xs,
              Expanded(
                child: _IntroStat(
                  icon: Icons.timer_rounded,
                  color: AppColors.warning,
                  value: paper.timed
                      ? PracticeStrings.minutes(minutes)
                      : PracticeStrings.noLimit,
                  label: PracticeStrings.timeLimit,
                ),
              ),
              Gap.xs,
              Expanded(
                child: _IntroStat(
                  icon: Icons.edit_rounded,
                  color: AppColors.success,
                  value: '${paper.writtenCount}',
                  label: PracticeStrings.written,
                ),
              ),
            ],
          ),
          Gap.md,
          const _Rule(
            icon: Icons.check_circle_rounded,
            color: AppColors.success,
            text: PracticeStrings.ruleSkip,
          ),
          const _Rule(
            icon: Icons.flag_rounded,
            color: AppColors.warning,
            text: PracticeStrings.ruleFlag,
          ),
          const _Rule(
            icon: Icons.auto_awesome_rounded,
            color: AppColors.primary,
            text: PracticeStrings.ruleFeedback,
          ),
        ],
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PrimaryButton(
            label: PracticeStrings.startTest,
            onPressed: () =>
                context.pushReplacement(Routes.testAttempt(paper.id)),
          ),
          if (paper.dueLabel.isNotEmpty) ...[
            Gap.xs,
            Text(
              paper.dueLabel,
              style: AppText.caption.copyWith(color: AppColors.warningText),
            ),
          ],
        ],
      ),
    );
  }
}

class _IntroStat extends StatelessWidget {
  const _IntroStat({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.background,
      padding: const EdgeInsets.all(AppSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(5),
            ),
            child: Icon(icon, size: 14, color: Colors.white),
          ),
          Gap.xs,
          Text(value, style: AppText.label.copyWith(fontSize: 17)),
          Text(label, style: AppText.caption),
        ],
      ),
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          Gap.sm,
          Expanded(
            child: Text(
              text,
              style: AppText.bodySmall.copyWith(color: AppColors.ink),
            ),
          ),
        ],
      ),
    );
  }
}
