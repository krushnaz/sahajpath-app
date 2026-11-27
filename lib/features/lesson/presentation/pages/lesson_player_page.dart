import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/lesson/presentation/bloc/lesson_cubit.dart';
import 'package:sahajpath_app/features/lesson/presentation/lesson_strings.dart';
import 'package:sahajpath_app/features/lesson/presentation/widgets/lesson_details.dart';
import 'package:sahajpath_app/features/lesson/presentation/widgets/lesson_player.dart';
import 'package:sahajpath_app/features/lesson/presentation/widgets/lesson_sheets.dart';
import 'package:video_player/video_player.dart';

/// Watch → Ask → Understand, quick checks, break reminder, daily limit and full screen.
class LessonPlayerPage extends StatefulWidget {
  const LessonPlayerPage({super.key});

  @override
  State<LessonPlayerPage> createState() => _LessonPlayerPageState();
}

class _LessonPlayerPageState extends State<LessonPlayerPage> {
  /// Real video (Video library lessons only). The cubit decides play/pause/seek; this widget
  /// follows it and reports the player's position back ([LessonCubit.onVideoPosition]).
  VideoPlayerController? _video;
  String? _videoUrl;
  bool _videoFailed = false;

  @override
  void dispose() {
    _video?.removeListener(_onVideoChanged);
    _video?.dispose();
    _setLandscape(false);
    super.dispose();
  }

  /// Creates the player for [source] once, then keeps it in step with the cubit state.
  void _syncVideo(LessonState state) {
    final source = state.lesson?.video;
    if (source == null) return;
    if (_videoUrl != source.url) {
      _video?.removeListener(_onVideoChanged);
      _video?.dispose();
      _videoUrl = source.url;
      _videoFailed = false;
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(source.url),
      );
      _video = controller;
      controller
        ..addListener(_onVideoChanged)
        ..initialize().then(
          (_) {
            if (!mounted || _video != controller) return;
            setState(() {});
            _syncVideo(context.read<LessonCubit>().state);
          },
          onError: (Object _) {
            if (!mounted || _video != controller) return;
            setState(() => _videoFailed = true);
            context.read<LessonCubit>().pause();
          },
        );
      return;
    }
    final controller = _video;
    if (controller == null || !controller.value.isInitialized) return;
    final value = controller.value;
    final drift = (value.position - state.position).abs();
    if (drift > const Duration(milliseconds: 1500)) {
      controller.seekTo(state.position); // user seek or "Rewatch"
    }
    if (state.playing && !value.isPlaying && !state.completed) {
      controller.play();
    } else if (!state.playing && value.isPlaying) {
      controller.pause();
    }
  }

  void _onVideoChanged() {
    final controller = _video;
    if (controller == null || !mounted) return;
    final value = controller.value;
    final cubit = context.read<LessonCubit>();
    if (value.hasError && !_videoFailed) {
      setState(() => _videoFailed = true);
      cubit.pause();
      return;
    }
    if (!value.isInitialized) return;
    if (value.isCompleted) {
      cubit.onVideoEnded();
    } else if (value.isPlaying) {
      cubit.onVideoPosition(value.position);
    }
  }

  /// The real video, its poster while loading, or an error; null for demo lessons.
  Widget? _surface(LessonState state) {
    final lesson = state.lesson;
    if (lesson?.video == null) return null;
    final controller = _video;
    if (_videoFailed) {
      return ColoredBox(
        color: Colors.black,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Text(
              LessonStrings.videoFailed,
              textAlign: TextAlign.center,
              style: AppText.body.copyWith(color: Colors.white),
            ),
          ),
        ),
      );
    }
    if (controller != null && controller.value.isInitialized) {
      return ColoredBox(
        color: Colors.black,
        child: Center(
          child: AspectRatio(
            aspectRatio: controller.value.aspectRatio,
            child: VideoPlayer(controller),
          ),
        ),
      );
    }
    final poster = lesson!.posterUrl;
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (poster != null)
            Image.network(
              poster,
              fit: BoxFit.cover,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          const Center(child: CircularProgressIndicator(color: Colors.white)),
        ],
      ),
    );
  }

  static void _setLandscape(bool landscape) {
    if (landscape) {
      SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
  }

  void _showMessage(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.learn);
    }
  }

  /// Back closes the open panel or full screen before leaving the lesson.
  bool _handleBack(LessonState state) {
    final cubit = context.read<LessonCubit>();
    if (state.fullscreen) {
      cubit.setFullscreen(false);
      return true;
    }
    switch (state.panel) {
      case LessonPanel.ask:
        cubit.cancelAsk();
        return true;
      case LessonPanel.answer:
        if (!state.answering) cubit.resumeAfterAnswer();
        return true;
      case LessonPanel.dailyLimit:
        cubit.closeDailyLimit();
        return true;
      case LessonPanel.quickCheck || LessonPanel.none:
        return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocConsumer<LessonCubit, LessonState>(
      listenWhen: (a, b) =>
          a.fullscreen != b.fullscreen ||
          a.completed != b.completed ||
          (b.actionFailure != null && a.actionFailure != b.actionFailure),
      listener: (context, state) {
        if (state.actionFailure != null) {
          _showMessage(failureMessage(l10n, state.actionFailure!));
        }
        _setLandscape(state.fullscreen);
        if (state.completed) {
          context.pushReplacement(
            Routes.lessonComplete(context.read<LessonCubit>().lessonId),
          );
        }
      },
      builder: (context, state) {
        final cubit = context.read<LessonCubit>();
        // Keep the real video in step after this frame (play/pause/seek follow the cubit).
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _syncVideo(cubit.state);
        });
        if (state.status == LoadStatus.loading) {
          return const Scaffold(
            body: LoadingView(layout: SkeletonLayout.video),
          );
        }
        if (state.status == LoadStatus.failure) {
          return Scaffold(
            body: SafeArea(
              child: ErrorView(
                message: failureMessage(l10n, state.failure!),
                onRetry: cubit.load,
              ),
            ),
          );
        }
        final blocking =
            state.panel != LessonPanel.none ||
            state.breakStatus != BreakStatus.none ||
            state.fullscreen;
        return PopScope(
          canPop: !blocking,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _handleBack(state);
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            value: SystemUiOverlayStyle.light,
            child: state.fullscreen
                ? _fullscreen(state, cubit)
                : _portrait(context, state, cubit),
          ),
        );
      },
    );
  }

  Widget _fullscreen(LessonState state, LessonCubit cubit) {
    final lesson = state.lesson!;
    final line = state.activeLine;
    return Scaffold(
      backgroundColor: Colors.black,
      body: FullscreenLessonPlayer(
        lesson: lesson,
        position: state.position,
        playing: state.playing,
        caption: line < 0 ? null : lesson.transcript[line].text,
        onTogglePlay: cubit.togglePlay,
        onSeek: cubit.seek,
        onExit: () => cubit.setFullscreen(false),
        onAsk: cubit.openAsk,
        surface: _surface(state),
      ),
    );
  }

  Widget _portrait(BuildContext context, LessonState state, LessonCubit cubit) {
    final media = MediaQuery.of(context);
    final playerHeight = media.padding.top + playerHeightFor(media.size.width);
    final sheetMax = media.size.height - playerHeight + 12;
    final scrimOverPlayer =
        state.panel == LessonPanel.dailyLimit ||
        state.breakStatus != BreakStatus.none;

    Widget? sheet = switch (state.panel) {
      LessonPanel.none => null,
      LessonPanel.ask => AskDoubtSheet(state: state),
      LessonPanel.answer => AnswerSheet(state: state),
      LessonPanel.quickCheck => QuickCheckSheet(state: state),
      LessonPanel.dailyLimit => DailyLimitSheet(
        state: state,
        onAskParent: () => _showMessage(LessonStrings.askParentSent),
      ),
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          Column(
            children: [
              LessonPlayer(
                lesson: state.lesson!,
                position: state.position,
                playing: state.playing,
                onTogglePlay: cubit.togglePlay,
                onSeek: cubit.seek,
                onFullscreen: () => cubit.setFullscreen(true),
                onBack: _leave,
                surface: _surface(state),
              ),
              Expanded(
                child: LessonDetails(
                  state: state,
                  onOpenLesson: (id) =>
                      context.pushReplacement(Routes.lesson(id)),
                ),
              ),
            ],
          ),
          if (state.panel == LessonPanel.none &&
              state.breakStatus == BreakStatus.none)
            Positioned(
              right: AppSpacing.page,
              bottom: media.padding.bottom + AppSpacing.md,
              child: AskDoubtButton(onPressed: cubit.openAsk),
            ),
          if (sheet != null || state.breakStatus != BreakStatus.none)
            Positioned.fill(
              top: scrimOverPlayer ? 0 : playerHeight,
              child: GestureDetector(
                onTap: state.panel == LessonPanel.ask ? cubit.cancelAsk : null,
                child: ColoredBox(color: AppColors.ink.withValues(alpha: 0.5)),
              ),
            ),
          if (sheet != null)
            Align(
              alignment: Alignment.bottomCenter,
              child: LessonSheet(maxHeight: sheetMax, child: sheet),
            ),
          if (state.breakStatus != BreakStatus.none)
            Center(child: BreakDialog(state: state)),
        ],
      ),
    );
  }
}
