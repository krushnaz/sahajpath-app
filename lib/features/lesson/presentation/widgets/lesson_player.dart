import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/lesson.dart';
import 'package:sahajpath_app/features/lesson/presentation/lesson_strings.dart';
import 'package:sahajpath_app/features/lesson/presentation/widgets/lesson_glyphs.dart';

/// Player height in portrait for a given width (design: 360 × 204 dp).
double playerHeightFor(double width) => width * 204 / 360;

/// Portrait lesson player: frame, chapter tag, paused overlay, controls and seek bar.
///
/// The frame is the real video [surface] when the lesson has one (Video library), otherwise
/// the poster image with simulated playback (demo data). Controls are the same for both.
class LessonPlayer extends StatelessWidget {
  const LessonPlayer({
    super.key,
    required this.lesson,
    required this.position,
    required this.playing,
    required this.onTogglePlay,
    required this.onSeek,
    required this.onFullscreen,
    required this.onBack,
    this.surface,
    this.muted = false,
    this.onToggleMute,
  });

  final Lesson lesson;
  final Duration position;
  final bool playing;
  final VoidCallback onTogglePlay;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onFullscreen;
  final VoidCallback onBack;

  /// Real video surface; null shows the poster (simulated playback).
  final Widget? surface;

  /// Sound off (the video keeps playing). [onToggleMute] null: no real video, button disabled.
  final bool muted;
  final VoidCallback? onToggleMute;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final height = playerHeightFor(constraints.maxWidth);
            return SizedBox(
              height: height,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _Frame(
                    image: lesson.posterImage,
                    split: 0.5,
                    surface: surface,
                  ),
                  Positioned(
                    left: 10,
                    top: 10,
                    child: ChapterTag(
                      label: LessonStrings.chapterTag(
                        lesson.chapterNumber,
                        lesson.title,
                      ),
                      onBack: onBack,
                    ),
                  ),
                  if (!playing)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: height * 0.29,
                      child: _PausedBadge(
                        position: position,
                        onPlay: onTogglePlay,
                      ),
                    ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 22,
                    child: PlayerControls(
                      playing: playing,
                      position: position,
                      duration: lesson.duration,
                      onTogglePlay: onTogglePlay,
                      onFullscreen: onFullscreen,
                      muted: muted,
                      onToggleMute: onToggleMute,
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 2,
                    child: SeekBar(
                      position: position,
                      duration: lesson.duration,
                      markers: [for (final c in lesson.quickChecks) c.at],
                      onSeek: onSeek,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Landscape full-screen player with caption and an "Ask a doubt" button.
class FullscreenLessonPlayer extends StatelessWidget {
  const FullscreenLessonPlayer({
    super.key,
    required this.lesson,
    required this.position,
    required this.playing,
    required this.caption,
    required this.onTogglePlay,
    required this.onSeek,
    required this.onExit,
    required this.onAsk,
    this.surface,
    this.muted = false,
    this.onToggleMute,
  });

  final Lesson lesson;
  final Duration position;
  final bool playing;
  final String? caption;
  final VoidCallback onTogglePlay;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onExit;
  final VoidCallback onAsk;

  /// Real video surface; null shows the poster (simulated playback).
  final Widget? surface;

  final bool muted;
  final VoidCallback? onToggleMute;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _Frame(image: lesson.posterImage, split: 0.75, surface: surface),
          Positioned(
            left: 16,
            top: 10,
            child: ChapterTag(
              label: LessonStrings.chapterTag(
                lesson.chapterNumber,
                lesson.title,
              ),
            ),
          ),
          Positioned(
            right: 12,
            top: 4,
            child: IconButton(
              tooltip: LessonStrings.exitFullscreen,
              onPressed: onExit,
              icon: const Icon(Icons.close_rounded, color: Colors.white),
            ),
          ),
          Positioned(
            right: 24,
            top: 56,
            child: AskDoubtButton(onPressed: onAsk, compact: true),
          ),
          if (caption != null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 56,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.ink.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(AppRadius.xs),
                  ),
                  child: Text(
                    caption!,
                    style: AppText.bodySmall.copyWith(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: PlayerControls(
              playing: playing,
              position: position,
              duration: lesson.duration,
              onTogglePlay: onTogglePlay,
              onFullscreen: onExit,
              fullscreen: true,
              muted: muted,
              onToggleMute: onToggleMute,
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: -4,
            child: SeekBar(
              position: position,
              duration: lesson.duration,
              markers: [for (final c in lesson.quickChecks) c.at],
              onSeek: onSeek,
            ),
          ),
        ],
      ),
    );
  }
}

/// Poster frame; the lower part fades to the black control band as in the design.
class _Frame extends StatelessWidget {
  const _Frame({required this.image, required this.split, this.surface});

  final String image;

  /// Fraction of the height where the frame ends and the control band begins.
  final double split;

  /// Real video. It fills the frame, so only a light fade sits under the controls.
  final Widget? surface;

  @override
  Widget build(BuildContext context) {
    if (surface != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          surface!,
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black54,
                ],
                stops: [0, 0.65, 1],
              ),
            ),
          ),
        ],
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          image,
          fit: BoxFit.cover,
          alignment: Alignment.topCenter,
          excludeFromSemantics: true,
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: const [
                Colors.transparent,
                Colors.transparent,
                Colors.black,
                Colors.black,
              ],
              stops: [0, split - 0.02, split + 0.01, 1],
            ),
          ),
        ),
      ],
    );
  }
}

/// Dark translucent "Ch 4 · Laws of reflection" tag; with [onBack] it also leaves the lesson.
class ChapterTag extends StatelessWidget {
  const ChapterTag({super.key, required this.label, this.onBack});

  final String label;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.45),
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onBack,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onBack != null) ...[
                Icon(
                  Icons.arrow_back_rounded,
                  size: 14,
                  color: Colors.white,
                  semanticLabel: MaterialLocalizations.of(context)
                      .backButtonTooltip,
                ),
                const SizedBox(width: 4),
              ],
              Text(label, style: AppText.caption.copyWith(color: Colors.white)),
            ],
          ),
        ),
      ),
    );
  }
}

class _PausedBadge extends StatelessWidget {
  const _PausedBadge({required this.position, required this.onPlay});

  final Duration position;
  final VoidCallback onPlay;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: Colors.white,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPlay,
            child: const SizedBox.square(
              dimension: 60,
              child: Icon(
                Icons.play_arrow_rounded,
                size: 36,
                color: AppColors.primary,
                semanticLabel: LessonStrings.play,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          LessonStrings.pausedAt(position),
          style: AppText.caption.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// Play/pause, "04:12 / 11:30", sound and full-screen buttons.
class PlayerControls extends StatelessWidget {
  const PlayerControls({
    super.key,
    required this.playing,
    required this.position,
    required this.duration,
    required this.onTogglePlay,
    required this.onFullscreen,
    this.fullscreen = false,
    this.muted = false,
    this.onToggleMute,
  });

  final bool playing;
  final Duration position;
  final Duration duration;
  final VoidCallback onTogglePlay;
  final VoidCallback onFullscreen;
  final bool fullscreen;
  final bool muted;
  final VoidCallback? onToggleMute;

  @override
  Widget build(BuildContext context) {
    return IconTheme(
      data: const IconThemeData(color: Colors.white, size: 22),
      child: Row(
        children: [
          _ControlButton(
            tooltip: playing ? LessonStrings.pause : LessonStrings.play,
            onPressed: onTogglePlay,
            child: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: 26,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            LessonStrings.timeOf(position, duration),
            style: AppText.caption.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
          const Spacer(),
          _ControlButton(
            tooltip: muted ? LessonStrings.unmute : LessonStrings.mute,
            onPressed: onToggleMute,
            child: Icon(
              muted ? Icons.volume_off_outlined : Icons.volume_up_outlined,
            ),
          ),
          const SizedBox(width: 8),
          _ControlButton(
            tooltip: fullscreen
                ? LessonStrings.exitFullscreen
                : LessonStrings.fullscreen,
            onPressed: onFullscreen,
            child: const FullscreenGlyph(),
          ),
        ],
      ),
    );
  }
}

class _ControlButton extends StatelessWidget {
  const _ControlButton({
    required this.tooltip,
    required this.onPressed,
    required this.child,
  });

  final String tooltip;
  final VoidCallback? onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkResponse(
        onTap: onPressed,
        radius: 22,
        child: SizedBox.square(dimension: 32, child: Center(child: child)),
      ),
    );
  }
}

/// Seek bar: blue played part, white remainder, white thumb, yellow quick-check markers.
class SeekBar extends StatelessWidget {
  const SeekBar({
    super.key,
    required this.position,
    required this.duration,
    required this.onSeek,
    this.markers = const [],
  });

  final Duration position;
  final Duration duration;
  final List<Duration> markers;
  final ValueChanged<Duration> onSeek;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        double fraction(Duration d) => duration.inMilliseconds == 0
            ? 0
            : (d.inMilliseconds / duration.inMilliseconds).clamp(0, 1);
        void seekTo(double dx) => onSeek(
          Duration(
            milliseconds: (duration.inMilliseconds * (dx / width).clamp(0, 1))
                .round(),
          ),
        );
        final played = fraction(position) * width;
        return Semantics(
          slider: true,
          value: LessonStrings.timeOf(position, duration),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => seekTo(d.localPosition.dx),
            onHorizontalDragUpdate: (d) => seekTo(d.localPosition.dx),
            child: SizedBox(
              height: 18,
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 3,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Container(
                    width: played,
                    height: 3,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  for (final m in markers)
                    Positioned(
                      left: fraction(m) * width - 4,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: AppColors.sun,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                      ),
                    ),
                  Positioned(
                    left: played - 7,
                    child: Container(
                      width: 14,
                      height: 14,
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Floating "Ask AI Tutor" pill: brand-blue gradient with a sparkle, opens the live AI tutor.
class AskDoubtButton extends StatelessWidget {
  const AskDoubtButton({
    super.key,
    required this.onPressed,
    this.compact = false,
  });

  final VoidCallback onPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final height = compact ? 52.0 : 60.0;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.sky],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.35),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: Container(
            height: height,
            padding: const EdgeInsets.fromLTRB(8, 8, 24, 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: height - 16,
                  height: height - 16,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  LessonStrings.askADoubt,
                  style: AppText.label.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
