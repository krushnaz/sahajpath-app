import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/assignments/domain/assignment.dart';
import 'package:sahajpath_app/features/assignments/presentation/assignment_cubits.dart';
import 'package:sahajpath_app/features/assignments/presentation/assignments_strings.dart';
import 'package:sahajpath_app/features/assignments/presentation/widgets/assignment_tile.dart';
import 'package:sahajpath_app/features/practice/domain/entities/practice_entities.dart';

/// Parent app: one child's homework. The parent gives a published set (optional due date and
/// note) and removes open homework; the server checks the child is theirs.
class ParentHomeworkPage extends StatelessWidget {
  const ParentHomeworkPage({super.key, this.childName = ''});

  final String childName;

  Future<void> _give(BuildContext context) async {
    final cubit = context.read<AssignmentsCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final given = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          BlocProvider.value(value: cubit, child: const _GiveHomeworkSheet()),
    );
    // Cancelled or failed: the sheet already showed its own error.
    if (given ?? false) {
      messenger.showSnackBar(
        const SnackBar(content: Text(AssignmentsStrings.assigned)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PageHeader(title: AssignmentsStrings.parentTitle(childName)),
            Expanded(
              child: LoadStateView<AssignmentsCubit, AssignmentList>(
                builder: (context, list) =>
                    _ParentList(list: list, childName: childName),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.xs,
                AppSpacing.page,
                AppSpacing.md,
              ),
              child: PrimaryButton(
                label: AssignmentsStrings.giveHomework,
                trailingArrow: false,
                leading: const Icon(Icons.add_rounded, size: 20),
                onPressed: () => _give(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ParentList extends StatelessWidget {
  const _ParentList({required this.list, required this.childName});

  final AssignmentList list;
  final String childName;

  Future<void> _remove(BuildContext context, Assignment a) async {
    final cubit = context.read<AssignmentsCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AssignmentsStrings.removeTitle, style: AppText.title),
        content: Text(
          AssignmentsStrings.removeBody(a.title),
          style: AppText.bodySmall,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(AssignmentsStrings.keep),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(AssignmentsStrings.remove),
          ),
        ],
      ),
    );
    if (!(ok ?? false)) return;
    final failure = await cubit.remove(a.id);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          failure == null
              ? AssignmentsStrings.removed
              : failureMessage(l10n, failure),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AssignmentsCubit>();
    if (list.isEmpty) {
      return RefreshIndicator(
        onRefresh: cubit.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 60),
            EmptyView(
              icon: Icons.assignment_outlined,
              title: AssignmentsStrings.parentEmptyTitle,
              body: AssignmentsStrings.parentEmptyBody(
                childName.isEmpty ? 'your child' : childName,
              ),
            ),
          ],
        ),
      );
    }
    final now = DateTime.now();
    return RefreshIndicator(
      onRefresh: cubit.refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: AppSpacing.pagePadding,
        children: [
          if (list.open.isNotEmpty) ...[
            const SectionHeader(title: AssignmentsStrings.open),
            Gap.sm,
            for (final a in list.open) ...[
              AssignmentTile(
                assignment: a,
                now: now,
                parentView: true,
                trailing: IconButton(
                  tooltip: AssignmentsStrings.remove,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.inkSoft,
                  ),
                  onPressed: () => _remove(context, a),
                ),
              ),
              Gap.xs,
            ],
            Gap.md,
          ],
          if (list.recent.isNotEmpty) ...[
            const SectionHeader(title: AssignmentsStrings.doneRecently),
            Gap.sm,
            for (final a in list.recent) ...[
              AssignmentTile(assignment: a, now: now, parentView: true),
              Gap.xs,
            ],
          ],
          Gap.lg,
        ],
      ),
    );
  }
}

/// Pick a set, an optional due date (today … 59 days ahead, due at the end of that day) and an
/// optional note. Pops `true` once the homework is given.
class _GiveHomeworkSheet extends StatefulWidget {
  const _GiveHomeworkSheet();

  @override
  State<_GiveHomeworkSheet> createState() => _GiveHomeworkSheetState();
}

class _GiveHomeworkSheetState extends State<_GiveHomeworkSheet> {
  late final Future<List<PracticeTask>> _sets = context
      .read<AssignmentsCubit>()
      .assignableSets();
  final _note = TextEditingController();
  String? _setId;
  DateTime? _dueDay;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDay ?? today.add(const Duration(days: 1)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 59)),
    );
    if (picked != null && mounted) setState(() => _dueDay = picked);
  }

  Future<void> _submit() async {
    final setId = _setId;
    if (setId == null) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    final day = _dueDay;
    final failure = await context.read<AssignmentsCubit>().assign(
      setId: setId,
      // End of the chosen day, on the parent's clock.
      dueAt: day == null
          ? null
          : DateTime(day.year, day.month, day.day, 23, 59),
      note: _note.text,
    );
    if (!mounted) return;
    if (failure == null) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _error = failure.statusCode == 409
          ? AssignmentsStrings.alreadyGiven
          : _message(l10n, failure);
    });
  }

  static String _message(AppLocalizations l10n, Failure failure) =>
      failureMessage(l10n, failure);

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page,
              AppSpacing.md,
              AppSpacing.page,
              AppSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(AssignmentsStrings.pickSet, style: AppText.title),
                Gap.sm,
                Flexible(
                  child: FutureBuilder<List<PracticeTask>>(
                    future: _sets,
                    builder: (context, snap) {
                      if (snap.hasError) {
                        final error = snap.error;
                        return Text(
                          error is Failure
                              ? failureMessage(
                                  AppLocalizations.of(context),
                                  error,
                                )
                              : AssignmentsStrings.noSets,
                          style: AppText.bodySmall,
                        );
                      }
                      final sets = snap.data;
                      if (sets == null) {
                        return const Padding(
                          padding: EdgeInsets.all(AppSpacing.lg),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      if (sets.isEmpty) {
                        return Text(
                          AssignmentsStrings.noSets,
                          style: AppText.bodySmall,
                        );
                      }
                      return RadioGroup<String>(
                        groupValue: _setId,
                        onChanged: (v) => setState(() => _setId = v),
                        child: ListView(
                          shrinkWrap: true,
                          children: [
                            for (final s in sets)
                              RadioListTile<String>(
                                value: s.id,
                                contentPadding: EdgeInsets.zero,
                                title: Text(s.title, style: AppText.labelSmall),
                                subtitle: Text(
                                  s.detail,
                                  style: AppText.caption,
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Gap.sm,
                Row(
                  children: [
                    const Icon(
                      Icons.event_rounded,
                      size: 20,
                      color: AppColors.inkSoft,
                    ),
                    Gap.xs,
                    Expanded(
                      child: Text(
                        _dueDay == null
                            ? AssignmentsStrings.noDueDate
                            : '${AssignmentsStrings.dueDate}: '
                                  '${AssignmentsStrings.dateLabel(_dueDay!)}',
                        style: AppText.bodySmall,
                      ),
                    ),
                    if (_dueDay != null)
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() => _dueDay = null),
                        child: const Text(AssignmentsStrings.clearDate),
                      ),
                    TextButton(
                      onPressed: _busy ? null : _pickDate,
                      child: const Text(AssignmentsStrings.pickDate),
                    ),
                  ],
                ),
                TextField(
                  controller: _note,
                  enabled: !_busy,
                  maxLength: 200,
                  decoration: const InputDecoration(
                    labelText: AssignmentsStrings.note,
                    hintText: AssignmentsStrings.noteHint,
                  ),
                ),
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: AppText.caption.copyWith(color: AppColors.danger),
                  ),
                  Gap.xs,
                ],
                Gap.xs,
                PrimaryButton(
                  label: AssignmentsStrings.assign,
                  loading: _busy,
                  trailingArrow: false,
                  onPressed: _setId == null || _busy ? null : _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
