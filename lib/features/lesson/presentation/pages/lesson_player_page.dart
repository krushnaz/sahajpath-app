import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/ai_tutor/domain/live_tutor.dart';
import 'package:sahajpath_app/features/ai_tutor/presentation/live_tutor_cubit.dart';
import 'package:sahajpath_app/features/ai_tutor/presentation/live_tutor_sheet.dart';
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

  /// The video has shown moving frames; until then the uploaded thumbnail stays on top (the
  /// paused first frame is usually black).
  bool _hasPlayed = false;

  /// Sound off (kept when the video is recreated, e.g. after "next lesson").
  bool _muted = false;

  void _toggleMute() {
    setState(() => _muted = !_muted);
    _video?.setVolume(_muted ? 0 : 1);
  }

  /// Mute is offered only for a real, playable video.
  VoidCallback? get _muteAction =>
      _video != null && !_videoFailed ? _toggleMute : null;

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
      _hasPlayed = false;
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(source.url),
      );
      _video = controller;
      controller
        ..addListener(_onVideoChanged)
        ..initialize().then(
          (_) {
            if (!mounted || _video != controller) return;
            controller.setVolume(_muted ? 0 : 1);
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
    if (!_hasPlayed && value.isPlaying && value.position > Duration.zero) {
      setState(() => _hasPlayed = true);
    }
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
    final poster = lesson!.posterUrl;
    if (controller != null && controller.value.isInitialized) {
      return ColoredBox(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: AspectRatio(
                aspectRatio: controller.value.aspectRatio,
                child: VideoPlayer(controller),
              ),
            ),
            // Thumbnail until playback really starts, then it fades away.
            if (poster != null)
              IgnorePointer(
                child: AnimatedOpacity(
                  opacity: _hasPlayed ? 0 : 1,
                  duration: const Duration(milliseconds: 250),
                  child: Image.network(
                    poster,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
          ],
        ),
      );
    }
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
      case LessonPanel.live:
        cubit.closeLive();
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
        // Phone turned sideways outside full screen: the portrait layout cannot fit (the video
        // would be taller than the screen), so show full screen at once and make it official.
        final rotated =
            MediaQuery.orientationOf(context) == Orientation.landscape &&
            !state.fullscreen &&
            state.panel == LessonPanel.none;
        if (rotated) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && !cubit.state.fullscreen) cubit.setFullscreen(true);
          });
        }
        final blocking =
            rotated ||
            state.panel != LessonPanel.none ||
            state.breakStatus != BreakStatus.none ||
            state.fullscreen;
        return PopScope(
          canPop: !blocking,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _handleBack(state);
          },
          child: AnnotatedRegion<SystemUiOverlayStyle>(
            // The video sits under the status bar: white icons there, normal nav bar below.
            value: AppTheme.systemBarsOnDark,
            child: state.fullscreen || rotated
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
        muted: _muted,
        onToggleMute: _muteAction,
      ),
    );
  }

  Widget _portrait(BuildContext context, LessonState state, LessonCubit cubit) {
    final media = MediaQuery.of(context);
    final playerHeight = media.padding.top + playerHeightFor(media.size.width);
    final sheetMax = media.size.height - playerHeight + 12;
    final live = state.panel == LessonPanel.live;
    final scrimOverPlayer =
        live ||
        state.panel == LessonPanel.dailyLimit ||
        state.breakStatus != BreakStatus.none;

    // The live tutor draws its own sheet at a fixed 85% of the screen so the face is large.
    Widget? sheet = live
        ? null
        : switch (state.panel) {
            LessonPanel.none => null,
            LessonPanel.ask => AskDoubtSheet(state: state),
            LessonPanel.answer => AnswerSheet(state: state),
            LessonPanel.quickCheck => QuickCheckSheet(state: state),
            LessonPanel.dailyLimit => DailyLimitSheet(
              state: state,
              onAskParent: () => _showMessage(LessonStrings.askParentSent),
            ),
            LessonPanel.live => null,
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
                muted: _muted,
                onToggleMute: _muteAction,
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
          if (sheet != null || live || state.breakStatus != BreakStatus.none)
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
          if (live)
            Positioned.fill(
              child: LayoutBuilder(
                // 85% of the screen, or less when the keyboard leaves less room.
                builder: (context, box) => Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    height: (media.size.height * 0.85).clamp(
                      0.0,
                      box.maxHeight - media.padding.top,
                    ),
                    child: BlocProvider(
                      create: (_) => sl<LiveTutorCubit>(
                        param1: LiveTutorTarget.lesson(
                          state.lesson!.id,
                          state.position,
                        ),
                      ),
                      child: LiveTutorSheet(
                        onFinished: cubit.finishLive,
                        onTypeInstead: cubit.typeInsteadOfLive,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (state.breakStatus != BreakStatus.none)
            Center(child: BreakDialog(state: state)),
        ],
      ),
    );
  }
}
