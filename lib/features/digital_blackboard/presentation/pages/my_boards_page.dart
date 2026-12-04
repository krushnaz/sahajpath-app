import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/digital_blackboard/domain/board_session.dart';
import 'package:sahajpath_app/features/digital_blackboard/presentation/board_strings.dart';
import 'package:sahajpath_app/features/digital_blackboard/presentation/bloc/board_cubits.dart';

/// Child app: boards the tutor wrote in past conversations, newest first. A tap replays one.
class MyBoardsPage extends StatelessWidget {
  const MyBoardsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageHeader(title: BoardStrings.myBoards),
            Expanded(
              child:
                  LoadStateView<BoardSessionsCubit, List<BoardSessionSummary>>(
                    builder: (context, boards) => _BoardList(boards: boards),
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BoardList extends StatelessWidget {
  const _BoardList({required this.boards});

  final List<BoardSessionSummary> boards;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<BoardSessionsCubit>();
    return RefreshIndicator(
      onRefresh: cubit.load,
      child: boards.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 80),
                EmptyView(
                  icon: Icons.draw_outlined,
                  title: BoardStrings.emptyTitle,
                  body: BoardStrings.emptyBody,
                ),
              ],
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: AppSpacing.pagePadding,
              itemCount: boards.length,
              separatorBuilder: (_, _) => Gap.xs,
              itemBuilder: (context, i) => _BoardTile(
                board: boards[i],
                onTap: () =>
                    context.push(Routes.boardReplay(boards[i].sessionId)),
              ),
            ),
    );
  }
}

class _BoardTile extends StatelessWidget {
  const _BoardTile({required this.board, required this.onTap});

  final BoardSessionSummary board;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final created = board.createdAt;
    final meta = [
      ?board.subjectName,
      BoardStrings.steps(board.stepCount),
      if (created != null) DateFormat('d MMM').format(created.toLocal()),
    ].join(' · ');
    return AppCard(
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF1F3A2E),
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Icon(Icons.draw_rounded, color: Colors.white),
          ),
          Gap.sm,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  board.chapterName ?? BoardStrings.untitled,
                  style: AppText.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (board.preview != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    board.preview!,
                    style: AppText.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 2),
                Text(meta, style: AppText.caption),
              ],
            ),
          ),
          const Icon(
            Icons.play_circle_outline_rounded,
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }
}
