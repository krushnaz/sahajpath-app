import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/child_setup/domain/entities/setup_options.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/setup_options_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/widgets/setup_widgets.dart';
import 'package:sahajpath_app/features/child_setup/presentation/child_setup_strings.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/edit_student_cubit.dart';
import 'package:sahajpath_app/features/student_profile/presentation/student_profile_strings.dart';

/// Edit a child profile: name, school, board → class (classes filtered by the board), medium
/// and interests. Board, class, medium and interest choices come from the Master Admin setup
/// options (`GET /setup-options`). Pops with `true` once saved.
class EditStudentPage extends StatelessWidget {
  const EditStudentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<EditStudentCubit, EditStudentState>(
      listenWhen: (a, b) =>
          a.status != b.status || (b.failure != null && a.failure != b.failure),
      listener: (context, state) {
        final messenger = ScaffoldMessenger.of(context);
        if (state.status == EditStudentStatus.saved) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              const SnackBar(content: Text(StudentProfileStrings.saved)),
            );
          if (context.canPop()) context.pop(true);
        } else if (state.failure != null &&
            state.status == EditStudentStatus.ready) {
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(failureMessage(l10n, state.failure!))),
            );
        }
      },
      builder: (context, state) {
        final cubit = context.read<EditStudentCubit>();
        return AppPage(
          header: PageHeader(
            title: StudentProfileStrings.editTitle,
            subtitle: state.original == null
                ? null
                : StudentProfileStrings.editSubtitle(state.original!.name),
          ),
          bottom:
              state.status == EditStudentStatus.ready ||
                  state.status == EditStudentStatus.saving ||
                  state.status == EditStudentStatus.saved
              ? PrimaryButton(
                  key: const ValueKey('edit-student-save'),
                  label: StudentProfileStrings.save,
                  trailingArrow: false,
                  loading: state.busy,
                  onPressed: state.canSave
                      ? () {
                          FocusScope.of(context).unfocus();
                          cubit.save();
                        }
                      : null,
                )
              : null,
          children: [
            switch (state.status) {
              EditStudentStatus.loading => const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                child: LoadingView(layout: SkeletonLayout.form),
              ),
              EditStudentStatus.loadFailed => ErrorView(
                message: failureMessage(l10n, state.failure!),
                onRetry: cubit.load,
              ),
              _ => _Form(state: state),
            },
          ],
        );
      },
    );
  }
}

class _Form extends StatefulWidget {
  const _Form({required this.state});

  final EditStudentState state;

  @override
  State<_Form> createState() => _FormState();
}

class _FormState extends State<_Form> {
  late final _name = TextEditingController(text: widget.state.name);
  late final _school = TextEditingController(text: widget.state.school);

  @override
  void dispose() {
    _name.dispose();
    _school.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final cubit = context.read<EditStudentCubit>();
    final enabled = !state.busy;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Gap.xs,
        _Label(StudentProfileStrings.nameLabel),
        TextField(
          key: const ValueKey('edit-student-name'),
          controller: _name,
          enabled: enabled,
          textCapitalization: TextCapitalization.words,
          maxLength: EditStudentState.maxName,
          inputFormatters: [FilteringTextInputFormatter.deny(RegExp(r'[0-9]'))],
          onChanged: cubit.setName,
          decoration: InputDecoration(
            hintText: StudentProfileStrings.nameHint,
            counterText: '',
            errorText: state.nameInvalid
                ? StudentProfileStrings.nameInvalid
                : null,
            prefixIcon: const Icon(
              Icons.person_outline_rounded,
              color: AppColors.textSubtle,
            ),
          ),
        ),
        Gap.md,
        _Label(ChildSetupStrings.genderLabel),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (gender, label, emoji) in const [
              (Gender.male, ChildSetupStrings.boy, '👦'),
              (Gender.female, ChildSetupStrings.girl, '👧'),
              (Gender.other, ChildSetupStrings.preferNotToSay, '🙂'),
            ])
              SelectChip(
                label: label,
                emoji: emoji,
                selected: state.gender == gender,
                onTap: enabled ? () => cubit.setGender(gender) : null,
              ),
          ],
        ),
        Gap.xs,
        Text(ChildSetupStrings.genderHelp, style: AppText.caption),
        Gap.md,
        _Label(StudentProfileStrings.schoolLabel),
        TextField(
          key: const ValueKey('edit-student-school'),
          controller: _school,
          enabled: enabled,
          textCapitalization: TextCapitalization.words,
          maxLength: EditStudentState.maxSchool,
          onChanged: cubit.setSchool,
          decoration: const InputDecoration(
            hintText: StudentProfileStrings.schoolHint,
            counterText: '',
            prefixIcon: Icon(
              Icons.school_outlined,
              color: AppColors.textSubtle,
            ),
          ),
        ),
        Gap.lg,
        BlocBuilder<SetupOptionsCubit, LoadState<SetupOptions>>(
          builder: (context, options) => switch (options.status) {
            LoadStatus.loading => const Padding(
              padding: EdgeInsets.all(AppSpacing.lg),
              child: LoadingView(layout: SkeletonLayout.form),
            ),
            LoadStatus.failure => ErrorView(
              message: failureMessage(
                AppLocalizations.of(context),
                options.failure!,
              ),
              onRetry: () => context.read<SetupOptionsCubit>().load(),
            ),
            LoadStatus.success => _OptionFields(
              state: state,
              options: options.data!,
              enabled: enabled,
            ),
          },
        ),
      ],
    );
  }
}

/// Board → class → medium → interests, from the Master Admin options.
class _OptionFields extends StatelessWidget {
  const _OptionFields({
    required this.state,
    required this.options,
    required this.enabled,
  });

  final EditStudentState state;
  final SetupOptions options;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<EditStudentCubit>();
    final grades = options.gradesFor(state.board);
    // Interests saved earlier but no longer offered stay visible so they can be removed.
    final offered = {for (final i in options.interests) i.label};
    final extraInterests = state.interests.where((i) => !offered.contains(i));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Label(StudentProfileStrings.boardLabel),
        TwoColumnGrid(
          children: [
            for (final board in options.boards)
              OptionCard(
                key: ValueKey('edit-board-${board.code}'),
                title: board.name,
                subtitle: board.name == board.code ? null : board.code,
                selected: state.board == board.code,
                onTap: () {
                  if (enabled) cubit.setBoard(board.code);
                },
              ),
          ],
        ),
        Gap.md,
        _Label(StudentProfileStrings.classLabel),
        if (state.board == null)
          Text(StudentProfileStrings.pickBoardFirst, style: AppText.caption)
        else if (grades.isEmpty)
          Text(StudentProfileStrings.noClasses, style: AppText.caption)
        else ...[
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final grade in grades)
                SelectChip(
                  key: ValueKey('edit-grade-${grade.number}'),
                  label: StudentProfileStrings.classChip(grade.number),
                  selected: state.grade == grade.number,
                  onTap: () {
                    if (enabled) cubit.setGrade(grade.number);
                  },
                ),
            ],
          ),
          if (state.grade == null) ...[
            Gap.xs,
            Text(
              StudentProfileStrings.pickClass,
              style: AppText.caption.copyWith(color: AppColors.warningText),
            ),
          ],
        ],
        Gap.xs,
        Text(StudentProfileStrings.boardChangeNote, style: AppText.caption),
        Gap.lg,
        _Label(StudentProfileStrings.mediumLabel),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final language in options.languages)
              SelectChip(
                label: language.label,
                selected: state.language == language.code,
                onTap: () {
                  if (enabled) cubit.setLanguage(language.code);
                },
              ),
          ],
        ),
        Gap.lg,
        _Label(StudentProfileStrings.interestsLabel),
        Text(StudentProfileStrings.interestsHelp, style: AppText.caption),
        Gap.xs,
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final interest in options.interests)
              SelectChip(
                label: interest.label,
                emoji: interest.emoji,
                dense: true,
                selected: state.interests.contains(interest.label),
                onTap: () {
                  if (enabled) cubit.toggleInterest(interest.label);
                },
              ),
            for (final label in extraInterests)
              SelectChip(
                label: label,
                dense: true,
                selected: true,
                onTap: () {
                  if (enabled) cubit.toggleInterest(label);
                },
              ),
          ],
        ),
        Gap.lg,
        _Label(StudentProfileStrings.dailyGoalLabel),
        Text(StudentProfileStrings.dailyGoalHelp, style: AppText.caption),
        Gap.xs,
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            SelectChip(
              key: const ValueKey('edit-goal-default'),
              label: StudentProfileStrings.goalDefault,
              dense: true,
              selected: state.dailyGoalMinutes == null,
              onTap: () {
                if (enabled) cubit.setDailyGoal(null);
              },
            ),
            for (final minutes in {
              ...StudentProfileStrings.goalChoices,
              ?state.dailyGoalMinutes,
            }.toList()..sort())
              SelectChip(
                key: ValueKey('edit-goal-$minutes'),
                label: StudentProfileStrings.goalMinutes(minutes),
                dense: true,
                selected: state.dailyGoalMinutes == minutes,
                onTap: () {
                  if (enabled) cubit.setDailyGoal(minutes);
                },
              ),
          ],
        ),
        Gap.lg,
      ],
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.xs),
    child: Text(text, style: AppText.labelSmall),
  );
}
