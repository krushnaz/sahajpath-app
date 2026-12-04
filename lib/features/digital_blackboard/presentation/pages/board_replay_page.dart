import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/digital_blackboard/domain/board_session.dart';
import 'package:sahajpath_app/features/digital_blackboard/presentation/board_strings.dart';
import 'package:sahajpath_app/features/digital_blackboard/presentation/bloc/board_cubits.dart';
import 'package:webview_flutter/webview_flutter.dart';

const _boardColor = Color(0xFF1F3A2E);

/// Replay page served by the backend (no data or secrets in it); same server as the API, like
/// the live tutor page.
Uri boardReplayUrl() => Uri.parse(
  '${AppConfig.apiBaseUrl.replaceAll(RegExp(r'/+$'), '')}/tutor/board-replay',
);

/// The message that hands a saved board to the replay page (public for tests).
Map<String, dynamic> boardReplayMessage(BoardSessionDetail board) => {
  'type': 'replay',
  'steps': board.steps,
  'animate': true,
};

/// Child app: one saved board drawn again, step by step (BRD-05). The app loads the board and
/// hands it to the replay page over the bridge when the page says it is ready.
class BoardReplayPage extends StatelessWidget {
  const BoardReplayPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LoadStateView<BoardReplayCubit, BoardSessionDetail>(
          builder: (context, board) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              PageHeader(
                title: board.summary.chapterName ?? BoardStrings.untitled,
                subtitle: board.summary.subjectName,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    0,
                    AppSpacing.page,
                    AppSpacing.md,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    child: _ReplayView(board: board),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReplayView extends StatefulWidget {
  const _ReplayView({required this.board});

  final BoardSessionDetail board;

  @override
  State<_ReplayView> createState() => _ReplayViewState();
}

class _ReplayViewState extends State<_ReplayView> {
  late final WebViewController _web = _create(boardReplayUrl());
  bool _failed = false;

  WebViewController _create(Uri url) {
    final controller = WebViewController();
    controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(_boardColor)
      ..addJavaScriptChannel(
        'SahajpathBridge',
        onMessageReceived: (message) => _onPageMessage(message.message),
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          // The replay page never navigates; block anything that tries to leave it.
          onNavigationRequest: (request) {
            final target = Uri.tryParse(request.url);
            final sameOrigin =
                target != null &&
                target.scheme == url.scheme &&
                target.host == url.host &&
                target.port == url.port;
            return sameOrigin || !request.isMainFrame
                ? NavigationDecision.navigate
                : NavigationDecision.prevent;
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame ?? true) {
              if (mounted) setState(() => _failed = true);
            }
          },
        ),
      )
      ..loadRequest(url);
    return controller;
  }

  void _onPageMessage(String raw) {
    final Object? msg;
    try {
      msg = jsonDecode(raw);
    } on FormatException {
      return;
    }
    if (msg is Map && msg['type'] == 'ready' && mounted) {
      _web.runJavaScript(
        'window.sahajpath && window.sahajpath.receive('
        '${jsonEncode(boardReplayMessage(widget.board))});',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_failed) {
      return const ColoredBox(
        color: AppColors.surface,
        child: EmptyView(
          icon: Icons.cloud_off_rounded,
          title: BoardStrings.replayFailed,
        ),
      );
    }
    return WebViewWidget(controller: _web);
  }
}
