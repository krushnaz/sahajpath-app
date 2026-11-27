import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/learn/domain/entities/learn_entities.dart';
import 'package:sahajpath_app/features/learn/presentation/bloc/learn_cubits.dart';
import 'package:sahajpath_app/features/learn/presentation/learn_strings.dart';
import 'package:sahajpath_app/features/learn/presentation/widgets/learn_widgets.dart';

/// Search lessons, concepts and the child's doubts.
class SearchPage extends StatefulWidget {
  const SearchPage({super.key, this.initialQuery = ''});

  final String initialQuery;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  late final _controller = TextEditingController(text: widget.initialQuery);

  @override
  void initState() {
    super.initState();
    final cubit = context.read<SearchCubit>();
    if (widget.initialQuery.isNotEmpty &&
        cubit.state.query != widget.initialQuery) {
      cubit.search(widget.initialQuery);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SearchCubit>();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.xs,
                AppSpacing.page,
                AppSpacing.sm,
              ),
              child: Row(
                children: [
                  const AppBackButton(size: 40),
                  Gap.sm,
                  Expanded(
                    child: _SearchField(
                      controller: _controller,
                      onChanged: cubit.search,
                      onClear: () {
                        _controller.clear();
                        cubit.search('');
                      },
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: BlocBuilder<SearchCubit, SearchState>(
                builder: (context, state) => _Results(state: state),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final pill = BorderRadius.circular(AppRadius.pill);
    return TextField(
      controller: controller,
      autofocus: controller.text.isEmpty,
      textInputAction: TextInputAction.search,
      onChanged: onChanged,
      style: AppText.label.copyWith(fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        hintText: LearnStrings.searchHint,
        hintStyle: AppText.bodySmall.copyWith(color: AppColors.textDisabled),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        prefixIcon: const Icon(Icons.search_rounded, color: AppColors.primary),
        suffixIcon: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => controller.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  tooltip: LearnStrings.clear,
                  onPressed: onClear,
                  icon: const Icon(
                    Icons.cancel_outlined,
                    color: AppColors.textSubtle,
                  ),
                ),
        ),
        border: OutlineInputBorder(
          borderRadius: pill,
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: pill,
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: pill,
          borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
        ),
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({required this.state});

  final SearchState state;

  String _lessonMeta(LessonSummary lesson) => LearnStrings.searchLessonMeta(
    lesson.subjectName ?? '',
    lesson.chapterNumber ?? 0,
    lesson.status == ProgressStatus.inProgress
        ? LearnStrings.resumeAtLower(lesson.resumeAt ?? '')
        : LearnStrings.minutes(lesson.minutes ?? 0),
  );

  @override
  Widget build(BuildContext context) {
    if (state.failure != null) {
      return ErrorView(
        message: failureMessage(AppLocalizations.of(context), state.failure!),
        onRetry: () => context.read<SearchCubit>().search(state.query),
      );
    }
    if (state.query.isEmpty) {
      return const EmptyView(
        icon: Icons.search_rounded,
        title: LearnStrings.searchEmptyTitle,
        body: LearnStrings.searchEmptyBody,
      );
    }
    if (state.loading && state.results.isEmpty) {
      return const LoadingView(layout: SkeletonLayout.list);
    }
    final results = state.results;
    if (results.isEmpty) {
      return const EmptyView(
        icon: Icons.search_off_rounded,
        title: LearnStrings.noResultsTitle,
        body: LearnStrings.noResultsBody,
      );
    }
    final cubit = context.read<SearchCubit>();
    Widget filter(SearchFilter f, String label) => Padding(
      padding: const EdgeInsets.only(right: AppSpacing.xs),
      child: SelectChip(
        label: label,
        dense: true,
        selected: state.filter == f,
        showCheck: true,
        onTap: () => cubit.setFilter(f),
      ),
    );
    Widget section(String label) => Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.md,
        AppSpacing.page,
        AppSpacing.xs,
      ),
      child: SectionLabel(label),
    );
    Widget padded(Widget child) => Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        0,
        AppSpacing.page,
        AppSpacing.xs,
      ),
      child: child,
    );

    return ListView(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: AppSpacing.pagePadding,
          child: Row(
            children: [
              filter(SearchFilter.all, LearnStrings.all),
              filter(
                SearchFilter.lessons,
                LearnStrings.lessonsCount(results.lessons.length),
              ),
              filter(
                SearchFilter.concepts,
                LearnStrings.conceptsCount(results.concepts.length),
              ),
              filter(
                SearchFilter.doubts,
                LearnStrings.doubtsCount(results.doubts.length),
              ),
            ],
          ),
        ),
        if (state.show(SearchFilter.lessons) && results.lessons.isNotEmpty) ...[
          section(LearnStrings.lessons),
          for (final lesson in results.lessons)
            padded(
              LessonTile(
                lesson: lesson,
                subtitle: _lessonMeta(lesson),
                onTap: () => context.push(Routes.lesson(lesson.id)),
              ),
            ),
        ],
        if (state.show(SearchFilter.concepts) &&
            results.concepts.isNotEmpty) ...[
          section(LearnStrings.concepts),
          for (final concept in results.concepts)
            padded(
              AppCard(
                onTap: () => context.go(Routes.concepts(concept.subjectId)),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(concept.name, style: AppText.labelSmall),
                    ),
                    StatusBadge(
                      kind: conceptStatusKind(concept.level),
                      label: conceptLabel(concept.level),
                    ),
                  ],
                ),
              ),
            ),
        ],
        if (state.show(SearchFilter.doubts) && results.doubts.isNotEmpty) ...[
          section(LearnStrings.doubts),
          for (final doubt in results.doubts)
            padded(
              AppCard(
                onTap: () => context.push(Routes.myDoubts),
                child: Row(
                  children: [
                    const IconTile(icon: Icons.chat_bubble_outline_rounded),
                    Gap.sm,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(doubt.question, style: AppText.labelSmall),
                          Text(doubt.meta, style: AppText.caption),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: AppColors.textSubtle,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ],
    );
  }
}
