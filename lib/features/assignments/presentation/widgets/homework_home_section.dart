import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/assignments/domain/assignment.dart';
import 'package:sahajpath_app/features/assignments/presentation/assignment_cubits.dart';
import 'package:sahajpath_app/features/assignments/presentation/assignments_strings.dart';
import 'package:sahajpath_app/features/assignments/presentation/widgets/assignment_tile.dart';

/// Child Home: open homework (up to [maxItems]) with "See all". Shows nothing while loading,
/// on error, when there is no open homework, or when the feature is not registered (widget
/// tests), so Home never waits on or breaks because of it.
class HomeworkHomeSection extends StatelessWidget {
  const HomeworkHomeSection({
    super.key,
    required this.studentId,
    this.maxItems = 3,
    this.reloadSignal,
  });

  final String studentId;
  final int maxItems;

  /// Changes when Home reloads (pull to refresh); the list reloads with it.
  final Object? reloadSignal;

  @override
  Widget build(BuildContext context) {
    if (!sl.isRegistered<AssignmentRepository>()) {
      return const SizedBox.shrink();
    }
    return BlocProvider(
      key: ValueKey('homework-$studentId-$reloadSignal'),
      create: (_) =>
          AssignmentsCubit(sl<AssignmentRepository>(), studentId)..load(),
      child: BlocBuilder<AssignmentsCubit, LoadState<AssignmentList>>(
        builder: (context, state) {
          final open = state.data?.open ?? const <Assignment>[];
          if (open.isEmpty) return const SizedBox.shrink();
          final now = DateTime.now();
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(
                  title: AssignmentsStrings.homework,
                  actionLabel: AssignmentsStrings.seeAll,
                  onAction: () => context.push(Routes.homework),
                ),
                Gap.sm,
                for (final a in open.take(maxItems)) ...[
                  AssignmentTile(
                    assignment: a,
                    now: now,
                    onTap: () => context.push(Routes.testIntro(a.setId)),
                  ),
                  Gap.xs,
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
