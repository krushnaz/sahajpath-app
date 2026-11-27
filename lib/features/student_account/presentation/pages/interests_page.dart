import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/student_account/domain/entities/account_entities.dart';
import 'package:sahajpath_app/features/student_account/presentation/bloc/account_cubits.dart';
import 'package:sahajpath_app/features/student_account/presentation/student_account_strings.dart';

/// "My interests": interests the tutor uses in examples, and Love / Tough per subject.
class InterestsPage extends StatelessWidget {
  const InterestsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<InterestsCubit, InterestsState>(
      listenWhen: (a, b) => a.status != b.status || a.failure != b.failure,
      listener: (context, state) {
        final messenger = ScaffoldMessenger.of(context);
        if (state.status == InterestsStatus.saved) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(content: Text(StudentAccountStrings.saved)),
            );
          if (context.canPop()) context.pop();
        } else if (state.failure != null &&
            state.status == InterestsStatus.ready) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(failureMessage(l10n, state.failure!))),
            );
        }
      },
      builder: (context, state) {
        final cubit = context.read<InterestsCubit>();
        final settings = state.settings;
        final header = const PageHeader(
          title: StudentAccountStrings.myInterests,
          subtitle: StudentAccountStrings.interestsSub,
        );
        if (state.status == InterestsStatus.loading) {
          return Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  header,
                  const Expanded(
                    child: LoadingView(layout: SkeletonLayout.grid),
                  ),
                ],
              ),
            ),
          );
        }
        if (settings == null) {
          return Scaffold(
            body: SafeArea(
              child: Column(
                children: [
                  header,
                  Expanded(
                    child: ErrorView(
                      message: failureMessage(l10n, state.failure!),
                      onRetry: cubit.load,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return AppPage(
          header: header,
          bottom: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PrimaryButton(
                label: StudentAccountStrings.saveChanges,
                trailingArrow: false,
                loading: state.status == InterestsStatus.saving,
                onPressed: cubit.save,
              ),
              Gap.xs,
              Text(
                StudentAccountStrings.pickedNote(settings.selected.length),
                style: AppText.caption,
              ),
            ],
          ),
          children: [
            Gap.xs,
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final option in settings.options)
                  SelectChip(
                    label: option.label,
                    emoji: option.emoji,
                    selected: settings.selected.contains(option.id),
                    onTap: () => cubit.toggleInterest(option.id),
                  ),
              ],
            ),
            Gap.xl,
            Semantics(
              header: true,
              child: Text(StudentAccountStrings.subjects, style: AppText.title),
            ),
            Gap.sm,
            for (final pref in settings.subjects)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        pref.subject,
                        style: AppText.labelSmall.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    SelectChip(
                      label: StudentAccountStrings.love,
                      emoji: '❤️',
                      dense: true,
                      selected: pref.feeling == SubjectFeeling.love,
                      onTap: () =>
                          cubit.setFeeling(pref.subject, SubjectFeeling.love),
                    ),
                    Gap.xs,
                    SelectChip(
                      label: StudentAccountStrings.tough,
                      emoji: '😓',
                      dense: true,
                      selected: pref.feeling == SubjectFeeling.tough,
                      onTap: () =>
                          cubit.setFeeling(pref.subject, SubjectFeeling.tough),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
