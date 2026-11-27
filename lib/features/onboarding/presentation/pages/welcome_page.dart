import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/onboarding/presentation/bloc/intro_cubit.dart';
import 'package:sahajpath_app/features/onboarding/presentation/onboarding_strings.dart';

/// First-launch carousel: "Your AI tutor" → "Just ask" → "See them grow".
class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  final _controller = PageController();
  var _index = 0;

  static const _slides = [
    _Slide(
      illustration: AppAssets.onboardingTextbook,
      tint: AppColors.headerSky,
      titleA: OnboardingStrings.slide1TitleA,
      titleB: OnboardingStrings.slide1TitleB,
      body: OnboardingStrings.slide1Body,
      tags: _SlideTags.textbook,
    ),
    _Slide(
      illustration: AppAssets.onboardingAsk,
      tint: AppColors.headerMint,
      titleA: OnboardingStrings.slide2TitleA,
      titleB: OnboardingStrings.slide2TitleB,
      body: OnboardingStrings.slide2Body,
      tags: _SlideTags.ask,
    ),
    _Slide(
      illustration: AppAssets.onboardingGrow,
      tint: AppColors.headerCream,
      titleA: OnboardingStrings.slide3TitleA,
      titleB: OnboardingStrings.slide3TitleB,
      body: OnboardingStrings.slide3Body,
      tags: _SlideTags.grow,
    ),
  ];

  bool get _isLast => _index == _slides.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await context.read<IntroCubit>().markSeen();
    if (mounted) context.go(Routes.login);
  }

  void _next() => _controller.nextPage(
    duration: const Duration(milliseconds: 320),
    curve: Curves.easeOutCubic,
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _controller,
              itemCount: _slides.length,
              onPageChanged: (i) => setState(() => _index = i),
              itemBuilder: (context, i) => _SlideView(slide: _slides[i]),
            ),
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.page,
                0,
                AppSpacing.page,
                AppSpacing.xs,
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: _isLast
                    ? PrimaryButton(
                        key: const ValueKey('start'),
                        label: OnboardingStrings.getStarted,
                        onPressed: _finish,
                      )
                    : Row(
                        key: const ValueKey('nav'),
                        children: [
                          LinkButton(
                            label: OnboardingStrings.skip,
                            onPressed: _finish,
                          ),
                          const Spacer(),
                          ProgressNextButton(
                            progress: (_index + 1) / _slides.length,
                            tooltip: OnboardingStrings.next,
                            onPressed: _next,
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _SlideTags { textbook, ask, grow }

class _Slide {
  const _Slide({
    required this.illustration,
    required this.tint,
    required this.titleA,
    required this.titleB,
    required this.body,
    required this.tags,
  });

  final String illustration;
  final Color tint;
  final String titleA;
  final String titleB;
  final String body;
  final _SlideTags tags;
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});

  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    final index = _WelcomePageState._slides.indexOf(slide);
    return LayoutBuilder(
      builder: (context, constraints) {
        final headerHeight = constraints.maxHeight * 0.6;
        return Stack(
          children: [
            // Illustration fills the top; the white sheet overlaps it.
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: headerHeight + AppRadius.sheet,
              child: ColoredBox(
                color: slide.tint,
                child: SafeArea(
                  bottom: false,
                  child: Image.asset(
                    slide.illustration,
                    fit: BoxFit.cover,
                    alignment: Alignment.bottomCenter,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ),
            Positioned.fill(
              child: SafeArea(
                bottom: false,
                child: _tagsFor(slide.tags, constraints.maxWidth),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: headerHeight,
              bottom: 0,
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(AppRadius.sheet),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.lg,
                  AppSpacing.page,
                  0,
                ),
                child: SingleChildScrollView(
                  physics: const ClampingScrollPhysics(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      PageDots(count: 3, index: index),
                      Gap.md,
                      AccentHeadline([slide.titleA, slide.titleB]),
                      Gap.sm,
                      Text(slide.body, style: AppText.body),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _tagsFor(_SlideTags tags, double width) {
    const tilt = 3 * math.pi / 180;
    return switch (tags) {
      _SlideTags.textbook => const Stack(
        children: [
          Positioned(
            left: AppSpacing.page,
            top: 28,
            child: FloatingTag(
              label: OnboardingStrings.slide1TagA,
              angle: tilt,
              leading: Icon(
                Icons.description_rounded,
                size: 16,
                color: AppColors.primary,
              ),
            ),
          ),
          Positioned(
            right: AppSpacing.page,
            top: 48,
            child: FloatingTag(
              label: OnboardingStrings.slide1TagB,
              angle: -tilt,
              leading: Text('⭐', style: TextStyle(fontSize: 14)),
            ),
          ),
        ],
      ),
      _SlideTags.ask => Stack(
        children: [
          Positioned(
            left: AppSpacing.page,
            top: 24,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.blackboard,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(
                '∠i = ∠r',
                style: AppText.chalk.copyWith(
                  color: AppColors.chalkYellow,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          Positioned(
            right: AppSpacing.page,
            top: 20,
            child: Container(
              padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.pill),
                border: Border.all(color: AppColors.leafGreen, width: 2),
                boxShadow: AppShadows.card,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: const BoxDecoration(
                      color: AppColors.primarySoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.mic_rounded,
                      size: 16,
                      color: AppColors.primary,
                    ),
                  ),
                  Gap.xs,
                  Text(
                    OnboardingStrings.slide2Listening,
                    style: AppText.caption.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      _SlideTags.grow => Stack(
        children: [
          Positioned(
            left: AppSpacing.page,
            top: 24,
            child: Container(
              padding: const EdgeInsets.fromLTRB(8, 8, 14, 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                boxShadow: AppShadows.card,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const ProgressRing(
                    value: 0.9,
                    size: 32,
                    strokeWidth: 4,
                    color: AppColors.success,
                  ),
                  Gap.xs,
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        OnboardingStrings.slide3Mastered,
                        style: AppText.caption.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        OnboardingStrings.slide3Concepts,
                        style: AppText.caption.copyWith(fontSize: 10),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const Positioned(
            right: AppSpacing.page,
            top: 32,
            child: InfoPill(
              label: OnboardingStrings.slide3Streak,
              emoji: '🔥',
              background: AppColors.sun,
              foreground: AppColors.ink,
            ),
          ),
        ],
      ),
    };
  }
}
