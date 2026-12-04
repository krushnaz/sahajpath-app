import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/assignments/domain/assignment.dart';
import 'package:sahajpath_app/features/assignments/presentation/assignment_cubits.dart';
import 'package:sahajpath_app/features/assignments/presentation/assignments_strings.dart';
import 'package:sahajpath_app/features/assignments/presentation/widgets/assignment_tile.dart';

/// Child app: all homework. Open work (earliest due first, overdue marked) opens the set;
/// recently done work opens its result.
class HomeworkPage extends StatelessWidget {
  const HomeworkPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeader(title: AssignmentsStrings.homework),
            Expanded(
              child: LoadStateView<AssignmentsCubit, AssignmentList>(
                builder: (context, list) => _HomeworkList(list: list),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeworkList extends StatelessWidget {
  const _HomeworkList({required this.list});

  final AssignmentList list;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<AssignmentsCubit>();
    if (list.isEmpty) {
      return RefreshIndicator(
        onRefresh: cubit.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 80),
            EmptyView(
              icon: Icons.task_alt_rounded,
              title: AssignmentsStrings.emptyTitle,
              body: AssignmentsStrings.emptyBody,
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
            const SectionHeader(title: AssignmentsStrings.toDo),
            Gap.sm,
            for (final a in list.open) ...[
              AssignmentTile(
                assignment: a,
                now: now,
                onTap: () async {
                  await context.push(Routes.testIntro(a.setId));
                  await cubit.refresh();
                },
              ),
              Gap.xs,
            ],
            Gap.md,
          ],
          if (list.recent.isNotEmpty) ...[
            const SectionHeader(title: AssignmentsStrings.doneRecently),
            Gap.sm,
            for (final a in list.recent) ...[
              AssignmentTile(
                assignment: a,
                now: now,
                onTap: () => context.push(
                  a.attemptId == null
                      ? Routes.testResult(a.setId)
                      : Routes.attemptResult(a.setId, a.attemptId!),
                ),
              ),
              Gap.xs,
            ],
          ],
          Gap.lg,
        ],
      ),
    );
  }
}
