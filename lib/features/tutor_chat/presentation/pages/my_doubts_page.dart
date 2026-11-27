import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/tutor_chat/domain/entities/chat.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/bloc/tutor_chat_cubit.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/tutor_chat_strings.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/widgets/chat_widgets.dart';

/// "My doubts": this month's doubts grouped by day, filterable by subject.
class MyDoubtsPage extends StatelessWidget {
  const MyDoubtsPage({super.key, this.now});

  /// Clock for Today/Yesterday grouping (tests pass a fixed time).
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LoadStateView<DoubtHistoryCubit, DoubtHistory>(
          skeleton: SkeletonLayout.list,
          builder: (context, history) =>
              _DoubtsView(history: history, now: now ?? DateTime.now),
        ),
      ),
    );
  }
}

class _DoubtsView extends StatefulWidget {
  const _DoubtsView({required this.history, required this.now});

  final DoubtHistory history;
  final DateTime Function() now;

  @override
  State<_DoubtsView> createState() => _DoubtsViewState();
}

class _DoubtsViewState extends State<_DoubtsView> {
  /// Selected subject; null = all.
  String? _subject;

  @override
  Widget build(BuildContext context) {
    final h = widget.history;
    final items = h.recent
        .where((d) => _subject == null || d.subject == _subject)
        .toList();
    final now = widget.now();
    final groups = <String, List<DoubtHistoryItem>>{};
    for (final d in items) {
      groups
          .putIfAbsent(TutorChatStrings.dayLabel(d.askedAt, now), () => [])
          .add(d);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: TutorChatStrings.myDoubts,
          subtitle: TutorChatStrings.monthSummary(
            h.totalThisMonth,
            h.allAnswered,
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: AppSpacing.pagePadding,
          child: Row(
            children: [
              SelectChip(
                label: TutorChatStrings.all(h.totalThisMonth),
                selected: _subject == null,
                dense: true,
                onTap: () => setState(() => _subject = null),
              ),
              for (final entry in h.subjectCounts.entries) ...[
                Gap.xs,
                SelectChip(
                  label: TutorChatStrings.subjectFilter(entry.key, entry.value),
                  selected: _subject == entry.key,
                  dense: true,
                  onTap: () => setState(() => _subject = entry.key),
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const EmptyView(
                  icon: Icons.forum_outlined,
                  title: TutorChatStrings.noDoubts,
                  body: TutorChatStrings.noDoubtsBody,
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.md,
                    AppSpacing.page,
                    AppSpacing.xl,
                  ),
                  children: [
                    for (final group in groups.entries) ...[
                      Overline(group.key, color: AppColors.textSubtle),
                      Gap.xs,
                      AppCard(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (var i = 0; i < group.value.length; i++) ...[
                              if (i > 0) const Divider(),
                              _DoubtRow(
                                doubt: group.value[i],
                                onTap: () => context.push(Routes.tutorChat),
                              ),
                            ],
                          ],
                        ),
                      ),
                      Gap.md,
                    ],
                  ],
                ),
        ),
      ],
    );
  }
}

class _DoubtRow extends StatelessWidget {
  const _DoubtRow({required this.doubt, required this.onTap});

  final DoubtHistoryItem doubt;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          children: [
            const DoubtIcon(),
            Gap.md,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(doubt.question, style: AppText.labelSmall),
                  const SizedBox(height: 2),
                  Text(TutorChatStrings.source(doubt), style: AppText.caption),
                ],
              ),
            ),
            Gap.sm,
            const Icon(
              Icons.arrow_forward_rounded,
              size: 20,
              color: AppColors.inkSoft,
            ),
          ],
        ),
      ),
    );
  }
}
