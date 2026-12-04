import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/progress/domain/entities/progress_entities.dart';
import 'package:sahajpath_app/features/progress/presentation/bloc/progress_cubits.dart';
import 'package:sahajpath_app/features/progress/presentation/progress_strings.dart';
import 'package:sahajpath_app/features/progress/presentation/widgets/mastery_widgets.dart';

/// Concept mastery for one subject ("Science concepts"), grouped by chapter.
class ConceptsPage extends StatelessWidget {
  const ConceptsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.successTint,
      body: LoadStateView<ConceptsCubit, SubjectConcepts>(
        skeleton: SkeletonLayout.list,
        builder: (context, data) => _ConceptsView(data: data),
      ),
    );
  }
}

enum _Filter { all, needsSupport, toRevise }

class _ConceptsView extends StatefulWidget {
  const _ConceptsView({required this.data});

  final SubjectConcepts data;

  @override
  State<_ConceptsView> createState() => _ConceptsViewState();
}

class _ConceptsViewState extends State<_ConceptsView> {
  var _filter = _Filter.all;

  static const _legendOrder = [
    MasteryLevel.mastered,
    MasteryLevel.improving,
    MasteryLevel.practising,
    MasteryLevel.learning,
    MasteryLevel.needsSupport,
    MasteryLevel.notStarted,
  ];

  bool _matches(Concept c) => switch (_filter) {
    _Filter.all => true,
    _Filter.needsSupport => c.level == MasteryLevel.needsSupport,
    _Filter.toRevise => _toRevise(c),
  };

  /// "To revise": a spaced-revision review is due (API), or the concept is still being
  /// practised.
  static bool _toRevise(Concept c) =>
      c.revisionDue || c.level == MasteryLevel.practising;

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final counts = data.counts;
    final chapters = [
      for (final chapter in data.chapters)
        (chapter.title, chapter.concepts.where(_matches).toList()),
    ].where((c) => c.$2.isNotEmpty).toList();

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: ProgressStrings.conceptsTitle(data.subjectName),
            subtitle: ProgressStrings.conceptsSubtitle(
              data.total,
              data.classLabel,
            ),
          ),
          Padding(
            padding: AppSpacing.pagePadding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SegmentBar(counts: counts, order: _legendOrder),
                Gap.sm,
                Wrap(
                  spacing: 14,
                  runSpacing: 6,
                  children: [
                    for (final level in _legendOrder)
                      _LegendItem(level: level, count: counts[level] ?? 0),
                  ],
                ),
              ],
            ),
          ),
          Gap.md,
          Expanded(
            child: Container(
              decoration: const BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(AppRadius.sheet),
                ),
              ),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.md,
                  AppSpacing.page,
                  AppSpacing.xl,
                ),
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      SelectChip(
                        label: ProgressStrings.filterAll(data.total),
                        selected: _filter == _Filter.all,
                        dense: true,
                        onTap: () => setState(() => _filter = _Filter.all),
                      ),
                      SelectChip(
                        label: ProgressStrings.filterNeedsSupport(
                          counts[MasteryLevel.needsSupport] ?? 0,
                        ),
                        selected: _filter == _Filter.needsSupport,
                        dense: true,
                        onTap: () =>
                            setState(() => _filter = _Filter.needsSupport),
                      ),
                      SelectChip(
                        label: ProgressStrings.filterToRevise(
                          data.chapters
                              .expand((c) => c.concepts)
                              .where(_toRevise)
                              .length,
                        ),
                        selected: _filter == _Filter.toRevise,
                        dense: true,
                        onTap: () => setState(() => _filter = _Filter.toRevise),
                      ),
                    ],
                  ),
                  if (chapters.isEmpty) ...[
                    Gap.xl,
                    Text(
                      ProgressStrings.noConcepts,
                      textAlign: TextAlign.center,
                      style: AppText.bodySmall,
                    ),
                  ],
                  for (final (title, concepts) in chapters) ...[
                    Gap.sm,
                    Overline(title, color: AppColors.textSubtle),
                    Gap.xs,
                    for (final concept in concepts) ...[
                      _ConceptTile(concept: concept),
                      Gap.xs,
                    ],
                  ],
                  Gap.xs,
                  PrimaryButton(
                    label: ProgressStrings.reviseWeak,
                    trailingArrow: false,
                    leading: const Icon(Icons.bolt_rounded, size: 20),
                    onPressed: () => context.go(Routes.practice),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SegmentBar extends StatelessWidget {
  const _SegmentBar({required this.counts, required this.order});

  final Map<MasteryLevel, int> counts;
  final List<MasteryLevel> order;

  @override
  Widget build(BuildContext context) {
    final levels = order.where((l) => (counts[l] ?? 0) > 0).toList();
    return SizedBox(
      height: 12,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < levels.length; i++) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              flex: counts[levels[i]]!,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: masteryColor(levels[i]),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.level, required this.count});

  final MasteryLevel level;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: masteryColor(level),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          '${ProgressStrings.level(level)} $count',
          style: AppText.caption.copyWith(color: AppColors.textMuted),
        ),
      ],
    );
  }
}

class _ConceptTile extends StatelessWidget {
  const _ConceptTile({required this.concept});

  final Concept concept;

  @override
  Widget build(BuildContext context) {
    final needsSupport = concept.level == MasteryLevel.needsSupport;
    final note = ProgressStrings.conceptNote(concept);
    return AppCard(
      color: needsSupport ? AppColors.dangerTint : AppColors.background,
      borderColor: null,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  concept.name,
                  style: AppText.labelSmall.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    note,
                    style: AppText.caption.copyWith(
                      fontSize: 13,
                      color: needsSupport
                          ? AppColors.danger
                          : AppColors.textSubtle,
                    ),
                  ),
                ],
              ],
            ),
          ),
          MasteryBadge(concept.level),
        ],
      ),
    );
  }
}
