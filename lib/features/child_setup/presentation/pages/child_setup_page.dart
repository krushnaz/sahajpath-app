import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/child_setup/domain/entities/learning_preferences.dart';
import 'package:sahajpath_app/features/child_setup/domain/entities/setup_options.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/child_setup_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/setup_options_cubit.dart';
import 'package:sahajpath_app/features/child_setup/presentation/child_setup_strings.dart';
import 'package:sahajpath_app/features/child_setup/presentation/widgets/setup_widgets.dart';
import 'package:sahajpath_app/features/learn/data/repositories/learn_repository_impl.dart';
import 'package:sahajpath_app/features/learn/domain/entities/learn_entities.dart';
import 'package:sahajpath_app/features/profile_selection/presentation/widgets/child_avatar.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';

const _tilt = 3 * math.pi / 180;

/// Child setup, steps 1-6 (name → board & medium → class → interests → subjects → goal).
/// Classes are filtered by the chosen board.
/// One route; the header artwork and body change with the step.
class ChildSetupPage extends StatefulWidget {
  const ChildSetupPage({super.key});

  @override
  State<ChildSetupPage> createState() => _ChildSetupPageState();
}

class _ChildSetupPageState extends State<ChildSetupPage> {
  late final _name = TextEditingController(
    text: context.read<ChildSetupCubit>().state.name,
  );

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _back() {
    FocusScope.of(context).unfocus();
    if (context.read<ChildSetupCubit>().back()) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.consent);
    }
  }

  void _next() {
    FocusScope.of(context).unfocus();
    context.read<ChildSetupCubit>().next();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final height = MediaQuery.sizeOf(context).height;
    return BlocConsumer<ChildSetupCubit, ChildSetupState>(
      listenWhen: (a, b) =>
          (a.created == null && b.created != null) || a.failure != b.failure,
      listener: (context, state) {
        if (state.created != null) {
          context.go(Routes.setPin);
        } else if (state.failure != null) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(content: Text(failureMessage(l10n, state.failure!))),
            );
        }
      },
      builder: (context, state) {
        final header = _headerFor(state);
        // A name typed elsewhere (e.g. reset by "Add another child") keeps the field in sync.
        if (_name.text != state.name && state.step == SetupStep.name) {
          _name.text = state.name;
        }
        return PopScope(
          canPop: state.step == SetupStep.name,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) context.read<ChildSetupCubit>().back();
          },
          child: IllustratedScaffold(
            key: ValueKey(state.step),
            illustration: header.asset,
            headerColor: header.tint,
            headerHeight: height * header.heightFactor,
            illustrationAlignment: header.alignment,
            leading: AppBackButton(onPressed: _back),
            trailing: StepPill(
              step: state.stepNumber,
              total: ChildSetupState.stepCount,
              label: ChildSetupStrings.stepOf(state.stepNumber),
            ),
            tags: header.tags,
            body: _withOptions(state),
            bottom: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (state.step == SetupStep.interests) ...[
                  state.interests.length >= ChildSetupState.minInterests
                      ? StatusLine(
                          text: ChildSetupStrings.picked(
                            state.interests.length,
                          ),
                        )
                      : StatusLine(
                          text: ChildSetupStrings.pickMore(
                            state.interests.length,
                          ),
                          color: AppColors.textSubtle,
                          icon: Icons.add_rounded,
                        ),
                  Gap.sm,
                ],
                PrimaryButton(
                  label: ChildSetupStrings.continueLabel,
                  loading: state.busy,
                  onPressed: state.canContinue ? _next : null,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  _Header _headerFor(ChildSetupState state) {
    final name = state.trimmedName;
    return switch (state.step) {
      SetupStep.name => _Header(
        asset: AppAssets.boyWave,
        tint: AppColors.headerSky,
        heightFactor: 0.44,
        tags: [
          PositionedTag(
            left: AppSpacing.page,
            top: 64,
            child: FloatingTag(
              label: ChildSetupStrings.hiName(name),
              emoji: '👋',
              angle: _tilt,
              leading: const Text('😊', style: TextStyle(fontSize: 14)),
            ),
          ),
          const PositionedTag(
            right: AppSpacing.page,
            top: 100,
            child: FloatingTag(
              label: ChildSetupStrings.personalTutor,
              angle: -_tilt,
              leading: Icon(
                Icons.star_rounded,
                size: 16,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
      SetupStep.grade => const _Header(
        asset: AppAssets.classBooks,
        tint: AppColors.headerMint,
        heightFactor: 0.36,
        alignment: Alignment(0, 0.6),
        tags: [
          PositionedTag(
            left: AppSpacing.page,
            top: 64,
            child: FloatingTag(
              label: ChildSetupStrings.schoolBooks,
              angle: _tilt,
              leading: Icon(
                Icons.description_rounded,
                size: 16,
                color: AppColors.success,
              ),
            ),
          ),
        ],
      ),
      SetupStep.board => const _Header(
        asset: AppAssets.boardBackpack,
        tint: AppColors.headerCream,
        heightFactor: 0.27,
        tags: [
          PositionedTag(
            left: AppSpacing.page,
            top: 64,
            child: FloatingTag(
              label: ChildSetupStrings.matchesTextbook,
              angle: _tilt,
              leading: TagCheck(),
            ),
          ),
        ],
      ),
      SetupStep.interests => const _Header(
        asset: AppAssets.interests,
        tint: AppColors.headerSky,
        heightFactor: 0.22,
        alignment: Alignment(0, 0.4),
        tags: [
          PositionedTag(
            left: AppSpacing.page,
            top: 56,
            child: FloatingTag(
              label: ChildSetupStrings.cricketStyle,
              emoji: '🏏',
              angle: _tilt,
              leading: Icon(
                Icons.star_rounded,
                size: 16,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
      SetupStep.subjects => const _Header(
        asset: AppAssets.subjects,
        tint: AppColors.headerMint,
        heightFactor: 0.33,
        alignment: Alignment(0, 0.4),
        tags: [
          PositionedTag(
            left: AppSpacing.page,
            top: 64,
            child: FloatingTag(
              label: ChildSetupStrings.toughTopics,
              angle: _tilt,
              leading: Icon(
                Icons.trending_up_rounded,
                size: 16,
                color: AppColors.success,
              ),
            ),
          ),
        ],
      ),
      SetupStep.goal => _Header(
        asset: AppAssets.goalClock,
        tint: AppColors.headerCream,
        heightFactor: 0.25,
        alignment: const Alignment(0.6, 0.6),
        tags: [
          PositionedTag(
            left: AppSpacing.page,
            top: 60,
            child: _GoalTag(minutes: state.dailyGoalMinutes),
          ),
        ],
      ),
    };
  }

  /// Steps that list options wait for the Master Admin options (with retry on error).
  Widget _withOptions(ChildSetupState state) {
    if (state.step == SetupStep.name || state.step == SetupStep.goal) {
      return _bodyFor(state, null);
    }
    return BlocBuilder<SetupOptionsCubit, LoadState<SetupOptions>>(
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
        LoadStatus.success => _bodyFor(state, options.data),
      },
    );
  }

  Widget _bodyFor(ChildSetupState state, SetupOptions? loaded) {
    final options = loaded ?? _noOptions;
    final cubit = context.read<ChildSetupCubit>();
    final name = state.trimmedName;
    return switch (state.step) {
      SetupStep.name => _StepColumn(
        title: const [
          ChildSetupStrings.nameTitleA,
          ChildSetupStrings.nameTitleB,
        ],
        body: ChildSetupStrings.nameBody,
        children: [
          Text(ChildSetupStrings.nameLabel, style: AppText.labelSmall),
          Gap.xs,
          TextField(
            controller: _name,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.givenName],
            maxLength: 40,
            inputFormatters: [
              FilteringTextInputFormatter.deny(RegExp(r'[0-9]')),
            ],
            style: AppText.label.copyWith(fontWeight: FontWeight.w500),
            onChanged: cubit.setName,
            onSubmitted: (_) => _next(),
            decoration: InputDecoration(
              hintText: ChildSetupStrings.nameHint,
              counterText: '',
              errorText: state.nameInvalid
                  ? ChildSetupStrings.nameInvalid
                  : null,
              prefixIcon: const Icon(
                Icons.person_outline_rounded,
                color: AppColors.textSubtle,
              ),
            ),
          ),
          Gap.sm,
          Text(
            ChildSetupStrings.nameHelp,
            style: AppText.caption.copyWith(fontSize: 13),
          ),
          Gap.lg,
          _GenderPicker(
            name: name,
            selected: state.gender,
            onSelect: cubit.setGender,
          ),
        ],
      ),
      SetupStep.grade => _StepColumn(
        title: [
          ChildSetupStrings.gradeTitleA,
          ChildSetupStrings.gradeTitleB,
          ChildSetupStrings.gradeTitleC(name),
        ],
        body: ChildSetupStrings.gradeBody,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final grade in options.gradesFor(state.board))
                SelectChip(
                  key: ValueKey('grade-${grade.number}'),
                  label: ChildSetupStrings.classLabel(grade.number),
                  selected: state.grade == grade.number,
                  onTap: () => cubit.setGrade(grade.number),
                ),
            ],
          ),
          if (options.gradesFor(state.board).isEmpty)
            Text(ChildSetupStrings.noClassesForBoard, style: AppText.body),
        ],
      ),
      SetupStep.board => _StepColumn(
        title: const [
          ChildSetupStrings.boardTitleA,
          ChildSetupStrings.boardTitleB,
        ],
        body: ChildSetupStrings.boardBody(name),
        children: [
          Text(ChildSetupStrings.boardLabel, style: AppText.labelSmall),
          Gap.xs,
          TwoColumnGrid(
            children: [
              for (final board in options.boards)
                OptionCard(
                  key: ValueKey('board-${board.code}'),
                  title: board.name,
                  subtitle: board.name == board.code ? null : board.code,
                  selected: state.board == board.code,
                  onTap: () => cubit.setBoard(board.code),
                ),
            ],
          ),
          Gap.md,
          Text(ChildSetupStrings.mediumLabel, style: AppText.labelSmall),
          Gap.xs,
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final language in options.languages)
                SelectChip(
                  label: language.label,
                  selected: state.medium == language.code,
                  onTap: () => cubit.setMedium(language.code),
                ),
            ],
          ),
        ],
      ),
      SetupStep.interests => _StepColumn(
        title: [
          '${ChildSetupStrings.interestsTitleA}$name${ChildSetupStrings.interestsTitleC}',
          ChildSetupStrings.interestsTitleB,
        ],
        body: ChildSetupStrings.interestsBody,
        children: [
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final interest in options.interests)
                SelectChip(
                  label: interest.label,
                  emoji: interest.emoji,
                  selected: state.interests.contains(interest.label),
                  onTap: () => cubit.toggleInterest(interest.label),
                ),
            ],
          ),
        ],
      ),
      SetupStep.subjects => _StepColumn(
        title: [
          ChildSetupStrings.subjectsTitleA(name),
          ChildSetupStrings.subjectsTitleB,
        ],
        body: ChildSetupStrings.subjectsBody,
        children: [
          for (final s in options.subjectsFor(state.board, state.grade))
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.xs),
              child: _SubjectRow(
                subject: SetupChoice(s.id, s.name, icon: _subjectIcon(s)),
                feeling: state.subjects[s.id] ?? SubjectFeeling.none,
                onToggle: (feeling) => cubit.toggleSubject(s.id, feeling),
              ),
            ),
        ],
      ),
      SetupStep.goal => _StepColumn(
        title: const [
          ChildSetupStrings.goalTitleA,
          ChildSetupStrings.goalTitleB,
        ],
        body: ChildSetupStrings.goalBody,
        children: [
          TwoColumnGrid(
            children: [
              for (final goal in SetupChoices.goals)
                OptionCard(
                  title: goal.label,
                  subtitle: goal.subtitle,
                  selected: state.dailyGoalMinutes == goal.value,
                  onTap: () => cubit.setDailyGoal(goal.value),
                ),
            ],
          ),
          Gap.md,
          Text(ChildSetupStrings.bestTime, style: AppText.labelSmall),
          Gap.xs,
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final time in SetupChoices.times)
                SelectChip(
                  label: time.label,
                  emoji: time.emoji,
                  selected: state.bestTime == time.value,
                  onTap: () => cubit.setBestTime(time.value),
                ),
            ],
          ),
          Gap.sm,
          MergeSemantics(
            child: Row(
              children: [
                Switch(
                  value: state.reminderEnabled,
                  onChanged: cubit.setReminder,
                ),
                Gap.sm,
                Expanded(
                  child: Text(
                    ChildSetupStrings.remind(
                      name,
                      ChildSetupStrings.reminderTime(state.bestTime),
                    ),
                    style: AppText.label.copyWith(fontWeight: FontWeight.w500),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    };
  }
}

class _Header {
  const _Header({
    required this.asset,
    required this.tint,
    required this.heightFactor,
    this.tags = const [],
    this.alignment = Alignment.bottomCenter,
  });

  final String asset;
  final Color tint;
  final double heightFactor;
  final List<PositionedTag> tags;
  final Alignment alignment;
}

/// Headline + body + step content. Odd parts of [title] are accented (see [AccentHeadline]).
class _StepColumn extends StatelessWidget {
  const _StepColumn({
    required this.title,
    required this.body,
    required this.children,
  });

  final List<String> title;
  final String body;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AccentHeadline(title),
        Gap.xs,
        Text(body, style: AppText.body),
        Gap.lg,
        ...children,
      ],
    );
  }
}

class _SubjectRow extends StatelessWidget {
  const _SubjectRow({
    required this.subject,
    required this.feeling,
    required this.onToggle,
  });

  final SetupChoice<String> subject;
  final SubjectFeeling feeling;
  final ValueChanged<SubjectFeeling> onToggle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconTile(
          icon: subject.icon!,
          color: AppColors.inkSoft,
          background: AppColors.surfaceMuted,
          size: 36,
        ),
        Gap.sm,
        Expanded(
          child: Text(
            subject.label,
            style: AppText.labelSmall.copyWith(fontWeight: FontWeight.w500),
          ),
        ),
        SelectChip(
          label: ChildSetupStrings.love,
          emoji: '❤️',
          dense: true,
          selected: feeling == SubjectFeeling.love,
          onTap: () => onToggle(SubjectFeeling.love),
        ),
        Gap.xs,
        SelectChip(
          label: ChildSetupStrings.tough,
          emoji: '😓',
          dense: true,
          selected: feeling == SubjectFeeling.tough,
          onTap: () => onToggle(SubjectFeeling.tough),
        ),
      ],
    );
  }
}

/// "(3h) Daily goal / 90 hrs a month" card floating over the step 6 header.
class _GoalTag extends StatelessWidget {
  const _GoalTag({required this.minutes});

  final int? minutes;

  @override
  Widget build(BuildContext context) {
    final m = minutes;
    final ringLabel = m == null ? '–' : (m < 60 ? '${m}m' : '${m ~/ 60}h');
    return Transform.rotate(
      angle: _tilt,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.md),
          boxShadow: AppShadows.card,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ProgressRing(
              value: m == null ? 0 : m / 180,
              size: 38,
              strokeWidth: 4,
              color: AppColors.sun,
              label: ringLabel,
              labelStyle: AppText.caption.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            Gap.xs,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ChildSetupStrings.dailyGoal, style: AppText.labelSmall),
                if (m != null)
                  Text(
                    ChildSetupStrings.hrsAMonth(m * 30 ~/ 60),
                    style: AppText.caption,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Steps that do not list options (name, goal) build without them.
const _noOptions = SetupOptions(boards: [], languages: [], interests: []);

/// Icon for a Master Admin subject, guessed from its name/code (display only).
IconData _subjectIcon(SetupSubject subject) =>
    switch (LearnRepositoryImpl.subjectKind(subject.name, subject.code)) {
      SubjectKind.maths => Icons.insert_chart_outlined_rounded,
      SubjectKind.science => Icons.science_outlined,
      SubjectKind.english => Icons.assignment_outlined,
      SubjectKind.hindi => Icons.translate_rounded,
      SubjectKind.socialScience => Icons.public_rounded,
      SubjectKind.computer => Icons.desktop_windows_outlined,
      _ => Icons.menu_book_outlined,
    };

/// Step 1: boy / girl / prefer not to say, with a live preview of the profile avatar it gives
/// (boy or girl artwork, or the name's initial).
class _GenderPicker extends StatelessWidget {
  const _GenderPicker({
    required this.name,
    required this.selected,
    required this.onSelect,
  });

  final String name;
  final Gender? selected;
  final ValueChanged<Gender> onSelect;

  @override
  Widget build(BuildContext context) {
    final preview = Student(
      id: '',
      name: name.isEmpty ? '?' : name,
      board: '',
      grade: 1,
      language: 'en',
      gender: selected,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: ChildAvatar(
                key: ValueKey(selected),
                student: preview,
                size: 52,
              ),
            ),
            Gap.sm,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ChildSetupStrings.genderLabel,
                    style: AppText.labelSmall,
                  ),
                  Gap.xxs,
                  Text(
                    ChildSetupStrings.genderHelp,
                    style: AppText.caption.copyWith(fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
        Gap.sm,
        // Full width, so even "Prefer not to say" fits on small phones.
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
                selected: selected == gender,
                onTap: () => onSelect(gender),
              ),
          ],
        ),
      ],
    );
  }
}
