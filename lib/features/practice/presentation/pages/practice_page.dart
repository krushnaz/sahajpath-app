import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/assignments/presentation/widgets/homework_link_card.dart';
import 'package:sahajpath_app/features/practice/domain/entities/practice_entities.dart';
import 'package:sahajpath_app/features/practice/presentation/bloc/practice_cubits.dart';
import 'package:sahajpath_app/features/practice/presentation/practice_strings.dart';

/// Practice tab: due today, weak-spot practice and upcoming work. Shows "All caught up" when
/// nothing is due.
class PracticePage extends StatelessWidget {
  const PracticePage({super.key});

  @override
  Widget build(BuildContext context) {
    return LoadStateView<PracticeCubit, PracticeOverview>(
      skeleton: SkeletonLayout.list,
      builder: (context, data) => data.allCaughtUp
          ? (data.library
                ? const _EmptyLibraryView()
                : _CaughtUpView(data: data))
          : _PracticeView(data: data),
    );
  }
}

class _PracticeView extends StatefulWidget {
  const _PracticeView({required this.data});

  final PracticeOverview data;

  @override
  State<_PracticeView> createState() => _PracticeViewState();
}

class _PracticeViewState extends State<_PracticeView> {
  static const _collapsedUpcoming = 2;
  var _filter = const PracticeFilter();
  var _showAll = false;

  bool _matches(PracticeTask t) => _filter.matches(t);

  Future<void> _pickFilter() async {
    final picked = await showModalBottomSheet<PracticeFilter>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) =>
          _FilterSheet(initial: _filter, tasks: widget.data.all),
    );
    if (picked != null && mounted) setState(() => _filter = picked);
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final due = data.dueToday.where(_matches).toList();
    final upcomingAll = data.upcoming.where(_matches).toList();
    final upcoming = _showAll
        ? upcomingAll
        : upcomingAll.take(_collapsedUpcoming).toList();
    final weakSpot = data.weakSpot;

    return AppPage(
      // Pinned title bar; the rest scrolls.
      header: _TitleBar(
        trailing: CircleIconButton(
          icon: _filter.isEmpty
              ? Icons.filter_alt_outlined
              : Icons.filter_alt_rounded,
          tooltip: PracticeStrings.filter,
          onPressed: _pickFilter,
        ),
      ),
      children: [
        Text(
          data.library
              ? PracticeStrings.libraryTitle
              : PracticeStrings.subtitle,
          style: AppText.bodySmall.copyWith(fontSize: 15),
        ),
        Gap.sm,
        _CountPills(data: data),
        Gap.lg,
        const HomeworkLinkCard(),
        Gap.lg,
        if (due.isNotEmpty) ...[
          SectionHeader(
            title: data.library
                ? PracticeStrings.todoHeader
                : PracticeStrings.dueTodayHeader,
          ),
          Gap.sm,
          for (final task in due) ...[
            _TaskCard(task: task, due: !data.library, library: data.library),
            Gap.sm,
          ],
        ],
        if (weakSpot != null && _filter.isEmpty) ...[
          _WeakSpotCard(weakSpot: weakSpot),
          Gap.lg,
        ],
        if (upcomingAll.isNotEmpty) ...[
          SectionHeader(
            title: data.library
                ? PracticeStrings.doneHeader
                : PracticeStrings.upcomingHeader,
            actionLabel: upcomingAll.length > _collapsedUpcoming
                ? (_showAll ? PracticeStrings.showLess : PracticeStrings.seeAll)
                : null,
            onAction: () => setState(() => _showAll = !_showAll),
          ),
          Gap.sm,
          for (final task in upcoming) ...[
            _TaskCard(task: task, library: data.library),
            Gap.sm,
          ],
        ],
        if (due.isEmpty && upcomingAll.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xl),
            child: Text(
              PracticeStrings.nothingForFilter,
              textAlign: TextAlign.center,
              style: AppText.bodySmall,
            ),
          ),
      ],
    );
  }
}

/// Practice filter: subject, type and difficulty. The choices come from the loaded practice
/// list (never a hardcoded catalogue), so only values that exist are offered.
class PracticeFilter {
  const PracticeFilter({this.subject, this.kind, this.difficulty});

  final String? subject;
  final PracticeKind? kind;
  final String? difficulty;

  bool get isEmpty => subject == null && kind == null && difficulty == null;

  bool matches(PracticeTask t) =>
      (subject == null || t.subject == subject) &&
      (kind == null || t.kind == kind) &&
      (difficulty == null || t.difficulty == difficulty);
}

String _kindLabel(PracticeKind kind) => switch (kind) {
  PracticeKind.practice => PracticeStrings.kindPractice,
  PracticeKind.quiz => PracticeStrings.kindQuiz,
  PracticeKind.test => PracticeStrings.kindTest,
  PracticeKind.homework => PracticeStrings.kindHomework,
};

/// Filter sheet: sized to its content (up to 85% of the screen), options scroll, and
/// Reset / Apply stay pinned above the system gesture bar.
class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial, required this.tasks});

  final PracticeFilter initial;
  final List<PracticeTask> tasks;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String? _subject = widget.initial.subject;
  late PracticeKind? _kind = widget.initial.kind;
  late String? _difficulty = widget.initial.difficulty;

  Widget _group<T extends Object>(
    String title,
    List<T> values,
    T? selected,
    String Function(T) label,
    ValueChanged<T?> onSelect,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppText.labelSmall),
          Gap.xs,
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text(PracticeStrings.anyOption),
                selected: selected == null,
                onSelected: (_) => onSelect(null),
              ),
              for (final v in values)
                ChoiceChip(
                  key: ValueKey('filter-$title-$v'),
                  label: Text(label(v)),
                  selected: selected == v,
                  onSelected: (_) => onSelect(v),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bottomInset = media.viewInsets.bottom + media.padding.bottom;
    final tasks = widget.tasks;
    final subjects = {for (final t in tasks) ?t.subject}.toList()..sort();
    final kinds = {for (final t in tasks) t.kind}.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    const order = ['EASY', 'MEDIUM', 'HARD'];
    final difficulties = {for (final t in tasks) ?t.difficulty}.toList()
      ..sort((a, b) => order.indexOf(a).compareTo(order.indexOf(b)));
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: AppSpacing.pagePadding,
            child: Text(PracticeStrings.filterTitle, style: AppText.titleLarge),
          ),
          Gap.xxs,
          Padding(
            padding: AppSpacing.pagePadding,
            child: Text(PracticeStrings.filterBody, style: AppText.bodySmall),
          ),
          Gap.md,
          Flexible(
            child: SingleChildScrollView(
              padding: AppSpacing.pagePadding,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (subjects.length > 1)
                    _group<String>(
                      PracticeStrings.filterSubject,
                      subjects,
                      _subject,
                      (s) => s,
                      (v) => setState(() => _subject = v),
                    ),
                  if (kinds.length > 1)
                    _group<PracticeKind>(
                      PracticeStrings.filterType,
                      kinds,
                      _kind,
                      _kindLabel,
                      (v) => setState(() => _kind = v),
                    ),
                  if (difficulties.length > 1)
                    _group<String>(
                      PracticeStrings.filterDifficulty,
                      difficulties,
                      _difficulty,
                      PracticeStrings.difficultyLabel,
                      (v) => setState(() => _difficulty = v),
                    ),
                  if (subjects.length < 2 &&
                      kinds.length < 2 &&
                      difficulties.length < 2)
                    Text(
                      PracticeStrings.nothingToFilter,
                      style: AppText.bodySmall,
                    ),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.sm,
              AppSpacing.page,
              AppSpacing.md + bottomInset,
            ),
            child: Row(
              children: [
                Expanded(
                  child: SecondaryButton(
                    label: PracticeStrings.filterReset,
                    onPressed: () =>
                        Navigator.of(context).pop(const PracticeFilter()),
                  ),
                ),
                Gap.sm,
                Expanded(
                  child: PrimaryButton(
                    label: PracticeStrings.filterApply,
                    trailingArrow: false,
                    onPressed: () => Navigator.of(context).pop(
                      PracticeFilter(
                        subject: _subject,
                        kind: _kind,
                        difficulty: _difficulty,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Empty practice library: nothing published for the child's class yet.
class _EmptyLibraryView extends StatelessWidget {
  const _EmptyLibraryView();

  @override
  Widget build(BuildContext context) {
    return AppPage(
      header: const _TitleBar(),
      children: [
        Gap.xl,
        const Icon(
          Icons.assignment_outlined,
          size: 64,
          color: AppColors.textDisabled,
        ),
        Gap.md,
        Text(
          PracticeStrings.emptyTitle,
          textAlign: TextAlign.center,
          style: AppText.headline,
        ),
        Gap.xs,
        Text(
          PracticeStrings.emptyBody,
          textAlign: TextAlign.center,
          style: AppText.body,
        ),
        Gap.lg,
        Center(
          child: LinkButton(
            label: PracticeStrings.reviseChapter,
            onPressed: () => context.go(Routes.learn),
            style: AppText.label.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

class _CountPills extends StatelessWidget {
  const _CountPills({required this.data, this.caughtUp = false});

  final PracticeOverview data;
  final bool caughtUp;

  @override
  Widget build(BuildContext context) {
    if (data.library) {
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          InfoPill(
            label: PracticeStrings.toDo(data.dueCount),
            background: AppColors.warningTint,
            foreground: AppColors.warningText,
          ),
          InfoPill(label: PracticeStrings.done(data.upcomingCount)),
          InfoPill(
            label: PracticeStrings.thisWeek(data.doneThisWeek),
            background: AppColors.successTint,
            foreground: AppColors.success,
          ),
        ],
      );
    }
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        InfoPill(
          label: caughtUp
              ? PracticeStrings.due(data.dueCount)
              : PracticeStrings.dueToday(data.dueCount),
          background: caughtUp ? AppColors.successTint : AppColors.warningTint,
          foreground: caughtUp ? AppColors.success : AppColors.warningText,
        ),
        InfoPill(label: PracticeStrings.upcoming(data.upcomingCount)),
        InfoPill(
          label: PracticeStrings.doneThisWeek(data.doneThisWeek),
          background: AppColors.successTint,
          foreground: AppColors.success,
        ),
      ],
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({required this.task, this.due = false, this.library = false});

  final PracticeTask task;
  final bool due;

  /// Practice library: tapping a done set starts it again; "Review" opens the last result.
  final bool library;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch ((task.kind, task.state)) {
      (_, PracticeState.checked) => (
        Icons.check_circle_rounded,
        AppColors.success,
      ),
      (PracticeKind.quiz, _) => (Icons.checklist_rounded, AppColors.warning),
      (PracticeKind.test, _) => (
        Icons.assignment_rounded,
        AppColors.primaryBright,
      ),
      (PracticeKind.homework, _) => (
        Icons.menu_book_rounded,
        AppColors.primaryBright,
      ),
      (PracticeKind.practice, _) => (
        Icons.edit_note_rounded,
        AppColors.primaryBright,
      ),
    };
    final badge = task.badge;
    final (badgeBg, badgeFg) = switch (task.state) {
      PracticeState.notStarted => (
        AppColors.warningTint,
        AppColors.warningText,
      ),
      PracticeState.scheduled => (AppColors.surfaceMuted, AppColors.textMuted),
      PracticeState.checked => (AppColors.successTint, AppColors.success),
    };
    void review() => context.push(Routes.testResult(task.id));
    void open() => library || task.state != PracticeState.checked
        ? context.push(Routes.testIntro(task.id))
        : review();

    final action = switch (task.state) {
      PracticeState.notStarted => PillButton(
        label: PracticeStrings.start,
        onPressed: open,
      ),
      PracticeState.scheduled => SizedBox(
        height: 36,
        child: SecondaryButton(
          label: PracticeStrings.open,
          expand: false,
          height: 36,
          onPressed: open,
        ),
      ),
      PracticeState.checked => LinkButton(
        label: PracticeStrings.review,
        onPressed: review,
        style: AppText.labelSmall.copyWith(fontWeight: FontWeight.w700),
      ),
    };

    return AppCard(
      onTap: open,
      borderColor: due ? AppColors.warning : AppColors.border,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconTile(icon: icon, color: color, size: 44),
              Gap.sm,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      task.title,
                      style: AppText.label.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      task.detail,
                      style: AppText.caption.copyWith(fontSize: 13),
                    ),
                  ],
                ),
              ),
              if (badge != null) ...[
                Gap.xs,
                InfoPill(
                  label: badge,
                  background: badgeBg,
                  foreground: badgeFg,
                ),
              ],
            ],
          ),
          Gap.xs,
          Row(
            children: [
              Expanded(
                child: Text(
                  task.footnote,
                  style: AppText.caption.copyWith(fontSize: 13),
                ),
              ),
              action,
            ],
          ),
        ],
      ),
    );
  }
}

class _WeakSpotCard extends StatelessWidget {
  const _WeakSpotCard({required this.weakSpot});

  final WeakSpotPractice weakSpot;

  @override
  Widget build(BuildContext context) {
    void open() => context.push(Routes.testIntro(weakSpot.testId));
    return AppCard(
      color: AppColors.primaryTint,
      borderColor: null,
      onTap: open,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          const IconTile(
            icon: Icons.bolt_rounded,
            color: AppColors.primaryBright,
            background: AppColors.surface,
            size: 44,
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  PracticeStrings.weakSpot,
                  style: AppText.label.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  weakSpot.description,
                  style: AppText.caption.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
          Gap.xs,
          PillButton(label: PracticeStrings.go, onPressed: open),
        ],
      ),
    );
  }
}

/// "All caught up! 🎉" — nothing is due.
class _CaughtUpView extends StatelessWidget {
  const _CaughtUpView({required this.data});

  final PracticeOverview data;

  @override
  Widget build(BuildContext context) {
    final weakSpot = data.weakSpot;
    return AppPage(
      header: const _TitleBar(),
      children: [
        Gap.xs,
        _CountPills(data: data, caughtUp: true),
        Gap.md,
        const HomeworkLinkCard(),
        Gap.md,
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          child: AspectRatio(
            aspectRatio: 1.4,
            child: Image.asset(
              AppAssets.trophy,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
            ),
          ),
        ),
        Gap.lg,
        Text(
          PracticeStrings.caughtUpTitle,
          textAlign: TextAlign.center,
          style: AppText.headline,
        ),
        Gap.xs,
        Text(
          PracticeStrings.caughtUpBody,
          textAlign: TextAlign.center,
          style: AppText.body,
        ),
        Gap.lg,
        if (weakSpot != null)
          PrimaryButton(
            label: PracticeStrings.tryWeakSpot,
            trailingArrow: false,
            leading: const Icon(Icons.bolt_rounded, size: 20),
            onPressed: () => context.push(Routes.testIntro(weakSpot.testId)),
          ),
        Gap.xs,
        Center(
          child: LinkButton(
            label: PracticeStrings.reviseChapter,
            onPressed: () => context.go(Routes.learn),
            style: AppText.label.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }
}

/// "Practice" title (and optional action), pinned above the scrolling content.
class _TitleBar extends StatelessWidget {
  const _TitleBar({this.trailing});

  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(PracticeStrings.title, style: AppText.display),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
