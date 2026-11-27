import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/practice/domain/entities/test_entities.dart';
import 'package:sahajpath_app/features/practice/presentation/bloc/practice_cubits.dart';
import 'package:sahajpath_app/features/practice/presentation/practice_strings.dart';

/// "Checking your answers…" while the backend marks the submission; opens the result when done.
class TestCheckingPage extends StatelessWidget {
  const TestCheckingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<CheckingCubit, CheckingState>(
      listenWhen: (a, b) => !a.done && b.done,
      listener: (context, state) => context.pushReplacement(
        Routes.testResult(context.read<CheckingCubit>().testId),
      ),
      builder: (context, state) {
        final progress = state.progress;
        return PopScope(
          // Marking cannot be cancelled; the child waits a few seconds.
          canPop: state.failure != null,
          child: Scaffold(
            backgroundColor: AppColors.background,
            body: SafeArea(
              child: state.failure != null
                  ? ErrorView(
                      message: failureMessage(l10n, state.failure!),
                      onRetry: () => context.read<CheckingCubit>().start(),
                    )
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.page,
                        AppSpacing.xxl + AppSpacing.lg,
                        AppSpacing.page,
                        AppSpacing.xl,
                      ),
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                          child: AspectRatio(
                            aspectRatio: 1.35,
                            child: Image.asset(
                              AppAssets.checkingAnswers,
                              fit: BoxFit.cover,
                              alignment: const Alignment(0, 0.3),
                              excludeFromSemantics: true,
                            ),
                          ),
                        ),
                        Gap.lg,
                        const AccentHeadline([
                          PracticeStrings.checkingA,
                          PracticeStrings.checkingB,
                          PracticeStrings.checkingC,
                        ]),
                        Gap.xs,
                        Text(PracticeStrings.checkingBody, style: AppText.body),
                        Gap.md,
                        _StepsCard(progress: progress),
                        Gap.md,
                        AppProgressBar(
                          value: progress?.fraction ?? 0.05,
                          height: 8,
                        ),
                        Gap.sm,
                        Text(
                          PracticeStrings.usually,
                          textAlign: TextAlign.center,
                          style: AppText.caption,
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}

enum _StepState { done, active, pending }

class _StepsCard extends StatelessWidget {
  const _StepsCard({required this.progress});

  final MarkingProgress? progress;

  @override
  Widget build(BuildContext context) {
    final p = progress;
    final mcqDone = p != null && p.mcqMarked >= p.mcqTotal;
    final writtenDone = p != null && p.writtenRead >= p.writtenTotal;
    final mcqState = mcqDone ? _StepState.done : _StepState.active;
    final writtenState = writtenDone
        ? _StepState.done
        : mcqDone
        ? _StepState.active
        : _StepState.pending;
    final matchState = p?.textbookMatched ?? false
        ? _StepState.done
        : writtenDone
        ? _StepState.active
        : _StepState.pending;

    return Semantics(
      liveRegion: true,
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Column(
          children: [
            _StepRow(
              state: mcqState,
              label: PracticeStrings.mcqsMarked,
              trailing: PracticeStrings.ofCount(
                p?.mcqMarked ?? 0,
                p?.mcqTotal ?? 0,
              ),
            ),
            _StepRow(
              state: writtenState,
              label: PracticeStrings.readingWritten,
              trailing: PracticeStrings.ofCount(
                // While reading, show the answer being read ("1 of 2").
                writtenState == _StepState.active
                    ? (p!.writtenRead + 1).clamp(1, p.writtenTotal)
                    : p?.writtenRead ?? 0,
                p?.writtenTotal ?? 0,
              ),
            ),
            _StepRow(
              state: matchState,
              label: PracticeStrings.matching(p?.chapterLabel ?? ''),
              trailing: matchState == _StepState.done
                  ? '✓'
                  : PracticeStrings.stepNext,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({
    required this.state,
    required this.label,
    required this.trailing,
  });

  final _StepState state;
  final String label;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    final (icon, iconColor, trailingColor) = switch (state) {
      _StepState.done => (
        Icons.check_circle_rounded,
        AppColors.success,
        AppColors.success,
      ),
      _StepState.active => (
        Icons.auto_awesome_rounded,
        AppColors.primary,
        AppColors.primary,
      ),
      _StepState.pending => (
        Icons.watch_outlined,
        AppColors.textSubtle,
        AppColors.textSubtle,
      ),
    };
    final trailingText = state == _StepState.pending
        ? PracticeStrings.stepNext
        : trailing;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: iconColor),
          Gap.sm,
          Expanded(
            child: Text(
              label,
              style: AppText.labelSmall.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: state == _StepState.pending
                    ? AppColors.textMuted
                    : AppColors.ink,
              ),
            ),
          ),
          Text(
            trailingText,
            style: AppText.caption.copyWith(
              color: trailingColor,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
