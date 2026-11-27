import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';
import 'package:sahajpath_app/features/tutor_intro/presentation/tutor_intro_strings.dart';

/// First hello from the tutor, personalised with the child's name and interests.
///
/// Voice is UI-only in this build: the mic shows a "Listening…" state but records nothing.
/// Live voice arrives with the voice_interaction module (backend WebSocket).
class TutorHelloPage extends StatefulWidget {
  const TutorHelloPage({super.key});

  @override
  State<TutorHelloPage> createState() => _TutorHelloPageState();
}

class _TutorHelloPageState extends State<TutorHelloPage> {
  var _listening = false;
  var _typing = false;
  final _text = TextEditingController();

  var _precached = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Decode the warm-up artwork now so the next screen opens with its header drawn.
    if (!_precached) {
      _precached = true;
      precacheImage(const AssetImage(AppAssets.warmupRocket), context);
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  /// Ignores repeat taps while the warm-up route is already opening.
  void _continue() {
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    context.push(Routes.warmupIntro);
  }

  @override
  Widget build(BuildContext context) {
    final child = context.select<ActiveStudentCubit, Student?>((c) => c.state);
    final name = child?.name ?? '';
    final interests = (child?.interests ?? const <String>[]).take(2).toList();
    String withEmoji(String i) =>
        '${i.toLowerCase()} ${TutorIntroStrings.emojiFor(i)}';
    final question = switch (interests.length) {
      0 => TutorIntroStrings.pickTopic,
      1 => TutorIntroStrings.loveOne(withEmoji(interests[0])),
      _ => TutorIntroStrings.loveTwo(
        withEmoji(interests[0]),
        withEmoji(interests[1]),
      ),
    };
    final height = MediaQuery.sizeOf(context).height;

    return IllustratedScaffold(
      illustration: AppAssets.tutorHello,
      headerColor: AppColors.headerSky,
      headerHeight: height * 0.36,
      illustrationAlignment: const Alignment(0.3, 0.6),
      tags: [
        PositionedTag(
          left: AppSpacing.page,
          top: 40,
          child: _VoiceTag(listening: _listening),
        ),
      ],
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  border: Border.all(color: AppColors.border),
                ),
                child: const BrandLogo(markOnly: true),
              ),
              Gap.sm,
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(TutorIntroStrings.tutorName, style: AppText.label),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                      Gap.xs,
                      Text(
                        _listening
                            ? TutorIntroStrings.listening
                            : TutorIntroStrings.speakingTo(name),
                        style: AppText.caption.copyWith(
                          color: AppColors.success,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          Gap.sm,
          ChatBubble(
            fromChild: false,
            child: Text(TutorIntroStrings.namaste(name)),
          ),
          Gap.xs,
          ChatBubble(fromChild: false, child: Text(question)),
          Gap.sm,
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: [
              for (final interest in interests)
                SelectChip(
                  label: interest,
                  emoji: TutorIntroStrings.emojiFor(interest),
                  selected: false,
                  onTap: _continue,
                ),
              SelectChip(
                label: TutorIntroStrings.surpriseMe,
                emoji: '✨',
                selected: false,
                onTap: _continue,
              ),
            ],
          ),
          if (_typing) ...[
            Gap.sm,
            TextField(
              controller: _text,
              autofocus: true,
              maxLength: 200,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _continue(),
              decoration: InputDecoration(
                hintText: TutorIntroStrings.typeHint,
                counterText: '',
                suffixIcon: IconButton(
                  tooltip: TutorIntroStrings.send,
                  icon: const Icon(
                    Icons.send_rounded,
                    color: AppColors.primary,
                  ),
                  onPressed: _continue,
                ),
              ),
            ),
          ],
        ],
      ),
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: LinkButton(
                    label: TutorIntroStrings.type,
                    icon: Icons.notes_rounded,
                    style: AppText.label,
                    onPressed: () => setState(() => _typing = !_typing),
                  ),
                ),
              ),
              _MicButton(
                listening: _listening,
                onTap: () => setState(() => _listening = !_listening),
              ),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: LinkButton(
                    label: TutorIntroStrings.skip,
                    style: AppText.label,
                    onPressed: _continue,
                  ),
                ),
              ),
            ],
          ),
          Gap.xs,
          Text(TutorIntroStrings.micHint, style: AppText.caption),
        ],
      ),
    );
  }
}

class _VoiceTag extends StatelessWidget {
  const _VoiceTag({required this.listening});

  final bool listening;

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: 3 * math.pi / 180,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          boxShadow: AppShadows.card,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.volume_up_outlined,
              size: 16,
              color: AppColors.primary,
            ),
            Gap.xs,
            const VoiceWave(bars: 16, height: 18),
            Gap.xs,
            Text(
              listening
                  ? TutorIntroStrings.listening
                  : TutorIntroStrings.speaking,
              style: AppText.caption.copyWith(
                color: AppColors.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MicButton extends StatelessWidget {
  const _MicButton({required this.listening, required this.onTap});

  final bool listening;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      toggled: listening,
      child: Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: AppShadows.glow(AppColors.primary),
        ),
        child: CircleIconButton(
          icon: listening ? Icons.graphic_eq_rounded : Icons.mic_none_rounded,
          tooltip: TutorIntroStrings.micTooltip,
          size: 50,
          bordered: false,
          background: AppColors.primary,
          foreground: Colors.white,
          onPressed: onTap,
        ),
      ),
    );
  }
}
