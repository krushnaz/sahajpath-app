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

/// Learn tab: subjects grid and recently watched; offline it shows downloaded lessons.
class LearnPage extends StatelessWidget {
  const LearnPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<LearnCubit, LearnState>(
        builder: (context, state) => switch (state.status) {
          LearnStatus.loading => const _MessageLayout(
            key: ValueKey('learn-loading'),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.xxl),
              child: LoadingView(layout: SkeletonLayout.grid),
            ),
          ),
          LearnStatus.failure => _MessageLayout(
            key: const ValueKey('learn-error'),
            child: MessageCard(
              icon: Icons.cloud_off_rounded,
              iconColor: AppColors.danger,
              iconBackground: AppColors.dangerTint,
              title: LearnStrings.loadErrorTitle,
              body: failureMessage(
                AppLocalizations.of(context),
                state.failure!,
              ),
              action: SecondaryButton(
                label: LearnStrings.tryAgain,
                expand: false,
                height: 46,
                leading: const Icon(Icons.refresh_rounded, size: 20),
                onPressed: context.read<LearnCubit>().load,
              ),
            ),
          ),
          LearnStatus.offline => _OfflineView(downloads: state.downloads),
          LearnStatus.success =>
            state.overview!.subjects.isEmpty &&
                    state.overview!.recentlyWatched.isEmpty
                ? _MessageLayout(
                    key: const ValueKey('learn-empty'),
                    subtitle: _classLine(state.overview!),
                    child: MessageCard(
                      icon: Icons.auto_stories_rounded,
                      title: LearnStrings.emptyTitle,
                      body: LearnStrings.emptyBody(state.overview!.grade),
                      action: SecondaryButton(
                        label: LearnStrings.refresh,
                        expand: false,
                        height: 46,
                        leading: const Icon(Icons.refresh_rounded, size: 20),
                        onPressed: context.read<LearnCubit>().load,
                      ),
                    ),
                  )
                : _OnlineView(overview: state.overview!),
        },
      ),
    );
  }
}

String _classLine(LearnOverview overview) =>
    LearnStrings.classLine(overview.grade, overview.board, overview.medium);

/// Title + search, then one centred message (loading, error or nothing published yet).
/// Pull-to-refresh reloads, so an empty tab is never a dead end.
class _MessageLayout extends StatelessWidget {
  const _MessageLayout({super.key, required this.child, this.subtitle});

  final Widget child;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          // Pinned: the title bar never scrolls away.
          TabTitle(
            title: LearnStrings.learn,
            subtitle: subtitle,
            trailing: CircleIconButton(
              icon: Icons.search_rounded,
              tooltip: LearnStrings.search,
              onPressed: () => context.push(Routes.learnSearch),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: context.read<LearnCubit>().load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                children: [
                  Gap.md,
                  Padding(padding: AppSpacing.pagePadding, child: child),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OnlineView extends StatelessWidget {
  const _OnlineView({required this.overview});

  final LearnOverview overview;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          // Pinned: the title bar never scrolls away.
          TabTitle(
            title: LearnStrings.learn,
            subtitle: _classLine(overview),
            trailing: CircleIconButton(
              icon: Icons.search_rounded,
              tooltip: LearnStrings.search,
              onPressed: () => context.push(Routes.learnSearch),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: context.read<LearnCubit>().load,
              child: ListView(
                padding: const EdgeInsets.only(bottom: AppSpacing.xl),
                children: [
                  Padding(
                    padding: AppSpacing.pagePadding,
                    child: GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: AppSpacing.sm,
                      crossAxisSpacing: AppSpacing.sm,
                      childAspectRatio: 1.08,
                      children: [
                        for (final subject in overview.subjects)
                          _SubjectCard(subject: subject),
                      ],
                    ),
                  ),
                  if (overview.recentlyWatched.isNotEmpty) ...[
                    Gap.lg,
                    const Padding(
                      padding: AppSpacing.pagePadding,
                      child: SectionHeader(title: LearnStrings.recentlyWatched),
                    ),
                    Gap.sm,
                    for (final lesson in overview.recentlyWatched)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          0,
                          AppSpacing.page,
                          AppSpacing.xs,
                        ),
                        child: LessonTile(
                          lesson: lesson,
                          subtitle: lesson.watchedLabel ?? LearnStrings.watched,
                          onTap: () => context.push(Routes.lesson(lesson.id)),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.subject});

  final LearnSubject subject;

  @override
  Widget build(BuildContext context) {
    final style = SubjectStyle.of(subject.kind);
    return AppCard(
      color: style.tint,
      borderColor: null,
      radius: AppRadius.xl,
      padding: const EdgeInsets.all(AppSpacing.md),
      onTap: () => context.push(Routes.subject(subject.id)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconTile(
            icon: style.icon,
            color: style.iconColor,
            background: AppColors.surface,
            size: 44,
          ),
          const Spacer(),
          Text(
            subject.name,
            style: AppText.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            LearnStrings.chapterOf(
              subject.currentChapter,
              subject.totalChapters,
            ),
            style: AppText.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Gap.xs,
          AppProgressBar(
            value: subject.progress,
            height: 4,
            color: style.color,
            trackColor: AppColors.surface,
          ),
        ],
      ),
    );
  }
}

class _OfflineView extends StatelessWidget {
  const _OfflineView({required this.downloads});

  final List<LessonSummary> downloads;

  @override
  Widget build(BuildContext context) {
    final retry = context.read<LearnCubit>().load;
    return Column(
      children: [
        Container(
          color: AppColors.ink,
          padding: EdgeInsets.fromLTRB(
            AppSpacing.page,
            MediaQuery.paddingOf(context).top + AppSpacing.xs,
            AppSpacing.xs,
            AppSpacing.xxs,
          ),
          child: Row(
            children: [
              const Icon(
                Icons.cloud_off_rounded,
                color: Colors.white,
                size: 16,
              ),
              Gap.xs,
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    LearnStrings.offlineBanner,
                    style: AppText.caption.copyWith(color: Colors.white),
                  ),
                ),
              ),
              TextButton(
                onPressed: retry,
                child: Text(
                  LearnStrings.retry,
                  style: AppText.caption.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const TabTitle(title: LearnStrings.learn),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            children: [
              Padding(
                padding: AppSpacing.pagePadding,
                child: AppCard(
                  radius: AppRadius.xl,
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceMuted,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.cloud_off_rounded,
                          size: 30,
                          color: AppColors.textDisabled,
                        ),
                      ),
                      Gap.md,
                      Text(LearnStrings.noInternet, style: AppText.title),
                      Gap.xs,
                      Text(
                        LearnStrings.noInternetBody,
                        style: AppText.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                      Gap.md,
                      SecondaryButton(
                        label: LearnStrings.tryAgain,
                        expand: false,
                        height: 46,
                        leading: const Icon(Icons.refresh_rounded, size: 20),
                        onPressed: retry,
                      ),
                    ],
                  ),
                ),
              ),
              Gap.lg,
              Padding(
                padding: AppSpacing.pagePadding,
                child: SectionLabel(
                  LearnStrings.downloadedCount(downloads.length),
                ),
              ),
              Gap.sm,
              if (downloads.isEmpty)
                Padding(
                  padding: AppSpacing.pagePadding,
                  child: Text(
                    LearnStrings.noDownloads,
                    style: AppText.bodySmall,
                  ),
                ),
              for (final lesson in downloads)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    0,
                    AppSpacing.page,
                    AppSpacing.xs,
                  ),
                  child: LessonTile(
                    lesson: lesson,
                    subtitle: LearnStrings.downloadedSize(
                      lesson.downloadSizeMb ?? 0,
                    ),
                    onTap: () => context.push(Routes.lesson(lesson.id)),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
