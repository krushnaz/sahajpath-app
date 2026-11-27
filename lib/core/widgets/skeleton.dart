import 'package:flutter/material.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';

/// Shape of the page being loaded. Each preset mirrors the real layout of that kind of screen so
/// content appears in place instead of replacing a spinner.
enum SkeletonLayout {
  /// Greeting header, stat chips, a large hero card and a two-column tile grid (home, dashboards,
  /// progress).
  dashboard,

  /// Header and a list of rows with a leading icon (practice, alerts, notifications, reports).
  list,

  /// Header and two-column tiles (Learn subjects, achievements, profile chooser).
  grid,

  /// Hero card and stacked content sections (chapter, test intro/result, reports, summaries).
  detail,

  /// Avatar, name and grouped settings rows (profiles, settings).
  profile,

  /// Labelled fields and a primary button (setup, edit forms, PIN).
  form,

  /// Question card and answer options (tests, warm-up quiz, answer review).
  quiz,

  /// Alternating chat bubbles and an input bar (tutor chat).
  chat,

  /// 16:9 video area with the lesson details under it (lesson player).
  video,
}

/// Paints its child's shapes with a moving highlight. Children should be [SkeletonBox]es (or
/// anything painted in a solid colour); the gradient replaces their colour.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});

  final Widget child;

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      child: widget.child,
      builder: (context, child) {
        final t = _controller.value;
        return ShaderMask(
          blendMode: BlendMode.srcATop,
          shaderCallback: (bounds) => LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: const [_Skeleton.base, _Skeleton.highlight, _Skeleton.base],
            stops: const [0.35, 0.5, 0.65],
            transform: _SlideGradient(t),
          ).createShader(bounds),
          child: child,
        );
      },
    );
  }
}

class _SlideGradient extends GradientTransform {
  const _SlideGradient(this.percent);

  final double percent;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * (percent * 2.4 - 1.2), 0, 0);
}

abstract final class _Skeleton {
  static const base = Color(0xFFE6EAF2);
  static const highlight = Color(0xFFF7F9FC);
}

/// A placeholder block. Use inside a [Shimmer] (the page presets already are).
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = AppRadius.sm,
  });

  /// A line of text: short, rounded bar.
  const SkeletonBox.line({super.key, this.width, this.height = 12})
    : radius = AppRadius.pill;

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: _Skeleton.base,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

class SkeletonCircle extends StatelessWidget {
  const SkeletonCircle({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: const BoxDecoration(
      color: _Skeleton.base,
      shape: BoxShape.circle,
    ),
  );
}

/// Full-page loading placeholder shaped like [layout]. Never scrolls and never overflows: it is
/// clipped to whatever space it is given (a page, a sheet or a tab body).
class PageSkeleton extends StatelessWidget {
  const PageSkeleton({super.key, this.layout = SkeletonLayout.list});

  final SkeletonLayout layout;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).loading,
      liveRegion: true,
      child: ExcludeSemantics(
        // Keeps the placeholder below the status bar and above the gesture bar. Where a parent
        // (SafeArea, AppBar, bottom sheet) already consumed those insets this adds nothing.
        child: SafeArea(
          child: ClipRect(
            child: SingleChildScrollView(
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                AppSpacing.md,
                AppSpacing.page,
                AppSpacing.md,
              ),
              child: Shimmer(child: _body()),
            ),
          ),
        ),
      ),
    );
  }

  Widget _body() => switch (layout) {
    SkeletonLayout.dashboard => const _Dashboard(),
    SkeletonLayout.list => const _ListLayout(),
    SkeletonLayout.grid => const _GridLayout(),
    SkeletonLayout.detail => const _Detail(),
    SkeletonLayout.profile => const _Profile(),
    SkeletonLayout.form => const _Form(),
    SkeletonLayout.quiz => const _Quiz(),
    SkeletonLayout.chat => const _Chat(),
    SkeletonLayout.video => const _Video(),
  };
}

// ── building blocks ──

const _gapXs = SizedBox(height: AppSpacing.xs);
const _gapSm = SizedBox(height: AppSpacing.sm);
const _gapMd = SizedBox(height: AppSpacing.md);
const _gapLg = SizedBox(height: AppSpacing.lg);

/// Title + subtitle lines at the top of a page.
class _Header extends StatelessWidget {
  const _Header({this.avatar = false});

  final bool avatar;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (avatar) ...[
        const SkeletonCircle(size: 48),
        const SizedBox(width: AppSpacing.sm),
      ],
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SkeletonBox.line(width: 180, height: 18),
            _gapXs,
            SkeletonBox.line(width: 120),
          ],
        ),
      ),
      const SkeletonCircle(size: 40),
    ],
  );
}

/// A row: leading square, two lines, trailing chip.
class _Row extends StatelessWidget {
  const _Row({this.titleWidth = 160});

  final double titleWidth;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
    child: Row(
      children: [
        const SkeletonBox(width: 48, height: 48, radius: AppRadius.md),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SkeletonBox.line(width: titleWidth, height: 14),
              _gapXs,
              const SkeletonBox.line(width: 100, height: 10),
            ],
          ),
        ),
        const SkeletonBox(width: 44, height: 24, radius: AppRadius.pill),
      ],
    ),
  );
}

class _Tiles extends StatelessWidget {
  const _Tiles({this.rows = 2, this.height = 120});

  final int rows;
  final double height;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (var i = 0; i < rows; i++) ...[
        Row(
          children: [
            Expanded(
              child: SkeletonBox(height: height, radius: AppRadius.lg),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: SkeletonBox(height: height, radius: AppRadius.lg),
            ),
          ],
        ),
        _gapSm,
      ],
    ],
  );
}

class _Chips extends StatelessWidget {
  const _Chips();

  static const count = 3;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < count; i++) ...[
        const Expanded(child: SkeletonBox(height: 64, radius: AppRadius.md)),
        if (i < count - 1) const SizedBox(width: AppSpacing.xs),
      ],
    ],
  );
}

// ── presets ──

class _Dashboard extends StatelessWidget {
  const _Dashboard();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Header(avatar: true),
      _gapLg,
      _Chips(),
      _gapLg,
      SkeletonBox(height: 150, radius: AppRadius.xl),
      _gapLg,
      SkeletonBox.line(width: 140, height: 16),
      _gapSm,
      _Tiles(),
      _gapMd,
      SkeletonBox.line(width: 120, height: 16),
      _gapSm,
      _Row(),
      _Row(titleWidth: 120),
    ],
  );
}

class _ListLayout extends StatelessWidget {
  const _ListLayout();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const _Header(),
      _gapLg,
      const Row(
        children: [
          SkeletonBox(width: 72, height: 32, radius: AppRadius.pill),
          SizedBox(width: AppSpacing.xs),
          SkeletonBox(width: 88, height: 32, radius: AppRadius.pill),
          SizedBox(width: AppSpacing.xs),
          SkeletonBox(width: 64, height: 32, radius: AppRadius.pill),
        ],
      ),
      _gapLg,
      for (var i = 0; i < 8; i++) _Row(titleWidth: i.isEven ? 170 : 130),
    ],
  );
}

class _GridLayout extends StatelessWidget {
  const _GridLayout();

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _Header(),
      _gapLg,
      SkeletonBox(height: 48, radius: AppRadius.md), // search / summary bar
      _gapLg,
      SkeletonBox.line(width: 120, height: 16),
      _gapSm,
      _Tiles(rows: 3, height: 132),
    ],
  );
}

class _Detail extends StatelessWidget {
  const _Detail();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SkeletonBox.line(width: 90, height: 10),
      _gapXs,
      const SkeletonBox.line(width: 220, height: 22),
      _gapLg,
      const SkeletonBox(height: 170, radius: AppRadius.xl),
      _gapLg,
      const _Chips(),
      _gapLg,
      const SkeletonBox.line(width: 130, height: 16),
      _gapSm,
      for (var i = 0; i < 4; i++) _Row(titleWidth: i.isEven ? 180 : 140),
    ],
  );
}

class _Profile extends StatelessWidget {
  const _Profile();

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _gapMd,
      const SkeletonCircle(size: 88),
      _gapSm,
      const SkeletonBox.line(width: 160, height: 18),
      _gapXs,
      const SkeletonBox.line(width: 110),
      _gapLg,
      for (var group = 0; group < 2; group++) ...[
        const Align(
          alignment: Alignment.centerLeft,
          child: SkeletonBox.line(width: 110, height: 12),
        ),
        _gapSm,
        const SkeletonBox(height: 180, radius: AppRadius.lg),
        _gapLg,
      ],
    ],
  );
}

class _Form extends StatelessWidget {
  const _Form();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SkeletonBox.line(width: 200, height: 22),
      _gapXs,
      const SkeletonBox.line(width: 150),
      _gapLg,
      for (var i = 0; i < 4; i++) ...[
        const SkeletonBox.line(width: 90, height: 10),
        _gapXs,
        const SkeletonBox(height: 52, radius: AppRadius.md),
        _gapMd,
      ],
      _gapSm,
      const SkeletonBox(height: 52, radius: AppRadius.md),
    ],
  );
}

class _Quiz extends StatelessWidget {
  const _Quiz();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Row(
        children: [
          SkeletonBox.line(width: 90, height: 12),
          Spacer(),
          SkeletonBox(width: 64, height: 28, radius: AppRadius.pill),
        ],
      ),
      _gapSm,
      const SkeletonBox(height: 6, radius: AppRadius.pill), // progress bar
      _gapLg,
      const SkeletonBox(height: 120, radius: AppRadius.xl), // question
      _gapLg,
      for (var i = 0; i < 4; i++) ...[
        const SkeletonBox(height: 56, radius: AppRadius.md),
        _gapSm,
      ],
    ],
  );
}

class _Chat extends StatelessWidget {
  const _Chat();

  @override
  Widget build(BuildContext context) {
    Widget bubble({required bool mine, required double width, double h = 56}) =>
        Align(
          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: SkeletonBox(width: width, height: h, radius: AppRadius.lg),
          ),
        );
    return Column(
      children: [
        bubble(mine: false, width: 240, h: 72),
        bubble(mine: true, width: 170),
        bubble(mine: false, width: 260, h: 96),
        bubble(mine: true, width: 140, h: 44),
        bubble(mine: false, width: 220),
        _gapLg,
        const SkeletonBox(height: 52, radius: AppRadius.pill),
      ],
    );
  }
}

class _Video extends StatelessWidget {
  const _Video();

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const AspectRatio(
        aspectRatio: 16 / 9,
        child: SkeletonBox(height: double.infinity, radius: AppRadius.lg),
      ),
      _gapLg,
      const SkeletonBox.line(width: 220, height: 20),
      _gapXs,
      const SkeletonBox.line(width: 140),
      _gapLg,
      const _Chips(),
      _gapLg,
      for (var i = 0; i < 3; i++) const _Row(),
    ],
  );
}
