import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/ai_tutor/domain/live_tutor.dart';
import 'package:sahajpath_app/features/ai_tutor/presentation/live_tutor_cubit.dart';
import 'package:sahajpath_app/features/ai_tutor/presentation/sahaj_character.dart';
import 'package:sahajpath_app/features/ai_tutor/presentation/teacher_director.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

abstract final class LiveTutorStrings {
  static const tutorName = 'AI Tutor';
  static const yourTutor = 'Your AI tutor';
  static const connecting = 'Connecting';
  static const listening = 'Listening';
  static const thinking = 'Thinking';
  static const speaking = 'Explaining';
  static const muted = 'Mic off';
  static const ending = 'Saving';
  static const savingSession = 'Saving your session…';
  static const stepLesson = 'Preparing your lesson';
  static const stepFace = 'Waking up your tutor';
  static const stepVoice = 'Connecting the voice';
  static const youAsked = 'You asked:';
  static const askNow = 'Ask your doubt — I’m listening';
  static const live = 'LIVE';
  static const voiceOnly = 'Voice only';
  static const gotItResume = 'Got it! Resume';
  static const done = 'Done';
  static const chatEmpty = 'Ask your question out loud, or type it below.';
  static const typeQuestion = 'Type your question…';
  static const you = 'You';
  static const typeHint = 'Type your doubt…';
  static const send = 'Send';
  static const typeInstead = 'Type instead';
  static const muteMic = 'Turn mic off';
  static const unmuteMic = 'Turn mic on';
  static const close = 'Close';
  static const report = 'Report a reply';
  static const reportTitle = 'Something not right?';
  static const reportBody =
      'Tell us what was wrong with the tutor’s reply. A grown-up at SahajPath will check it.';
  static const reportWrong = 'It was wrong';
  static const reportUnsafe = 'It was not OK for kids';
  static const reportOffTopic = 'It was not about my lesson';
  static const reportOther = 'Something else';
  static const reportThanks = 'Thank you! We will check it.';
  static const reportFailed = 'Could not send. Please try again.';
  static const typeMyDoubt = 'Type my doubt';
  static const cantTalk = 'Your tutor can’t talk right now';
  static const micStepsTitle = 'Turn on the microphone';
  static const micSteps = [
    'Tap Open Settings below.',
    'Tap Permissions.',
    'Tap Microphone and choose Allow (or Allow only while using the app).',
    'Come back to SahajPath and tap Ask tutor again.',
  ];
  static const openSettings = 'Open Settings';
  static String usingPages(List<int> pages) =>
      'Using your textbook · page${pages.length == 1 ? '' : 's'} ${pages.join(', ')}';

  /// What the tutor is teaching from: the approved chapter notes (DEC-024), or textbook pages
  /// from an older server. Null when there is nothing to show.
  static String? source(LiveTutorSession? session) {
    if (session == null) return null;
    final topics = session.sourceTitles
        .map((t) => t.replaceFirst(RegExp(r'^(Chapter|Topic|Concept): '), ''))
        .take(2)
        .toList();
    if (topics.isNotEmpty) return 'From this chapter · ${topics.join(', ')}';
    final pages = session.sourcePages;
    return pages.isEmpty ? null : usingPages(pages.take(4).toList());
  }
}

const _stageColor = Color(0xFF10202B);

/// Live "Ask a doubt" sheet: header with status, a large tutor stage (Simli face, a shimmer while
/// it loads, or the voice-only circle if the avatar is unavailable) with live captions, and the
/// controls pinned at the bottom. Audio runs inside the tutor page (WebView); see
/// [LiveTutorCubit]. The parent decides the sheet's height (85% of the screen).
class LiveTutorSheet extends StatefulWidget {
  const LiveTutorSheet({
    super.key,
    required this.onFinished,
    required this.onTypeInstead,
  });

  /// The conversation is over (the lesson updates voice time and resumes if asked).
  final ValueChanged<LiveTutorOutcome> onFinished;

  /// Live voice failed: fall back to the typed doubt sheet.
  final ValueChanged<String?> onTypeInstead;

  @override
  State<LiveTutorSheet> createState() => _LiveTutorSheetState();
}

class _LiveTutorSheetState extends State<LiveTutorSheet> {
  WebViewController? _web;
  final _text = TextEditingController();
  bool _typing = false;
  bool _reported = false;

  @override
  void initState() {
    super.initState();
    context.read<LiveTutorCubit>().start();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  WebViewController _createWebView(LiveTutorCubit cubit, Uri url) {
    final controller = WebViewController(
      // Only the microphone is ever granted, and only to our own tutor page.
      onPermissionRequest: (request) {
        final micOnly = request.types.every(
          (t) => t == WebViewPermissionResourceType.microphone,
        );
        micOnly ? request.grant() : request.deny();
      },
    );
    controller
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(_stageColor)
      ..addJavaScriptChannel(
        'SahajpathBridge',
        onMessageReceived: (message) => cubit.onPageMessage(message.message),
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          // The tutor page never navigates; block anything that tries to leave it.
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
        ),
      );
    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      // The tutor speaks without a tap on the page itself.
      platform.setMediaPlaybackRequiresUserGesture(false);
    }
    cubit.attachPage(
      (message) => controller.runJavaScript(
        'window.sahajpath && window.sahajpath.receive(${jsonEncode(message)});',
      ),
    );
    controller.loadRequest(url);
    return controller;
  }

  void _onState(BuildContext context, LiveTutorState state) {
    // The page loads as soon as its address is known (before the session exists), so it is
    // ready by the time the session is.
    final pageUrl = state.pageUrl;
    if (pageUrl != null && _web == null && state.phase != LivePhase.failed) {
      setState(
        () => _web = _createWebView(context.read<LiveTutorCubit>(), pageUrl),
      );
    }
    final outcome = state.outcome;
    if (outcome != null && !_reported && state.phase == LivePhase.ended) {
      _reported = true;
      widget.onFinished(outcome);
    }
  }

  void _close(LiveTutorCubit cubit, LiveTutorState state) {
    if (state.phase == LivePhase.failed) {
      widget.onFinished(
        state.outcome ??
            const LiveTutorOutcome(
              voiceUsed: Duration.zero,
              voiceLeftToday: null,
              doubtsAsked: 0,
              resume: false,
            ),
      );
    } else {
      cubit.end(resume: false);
    }
  }

  void _sendTyped(LiveTutorCubit cubit) {
    final text = _text.text;
    if (text.trim().isEmpty) return;
    _text.clear();
    cubit.sendText(text);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LiveTutorCubit, LiveTutorState>(
      listener: _onState,
      builder: (context, state) {
        final cubit = context.read<LiveTutorCubit>();
        final session = state.session;
        final chat = session?.presentation == TutorPresentation.chat;
        final typedChat = session?.typedChat ?? true;
        final doneLabel = cubit.target.isLesson
            ? LiveTutorStrings.gotItResume
            : LiveTutorStrings.done;
        return _SheetChrome(
          header: _Header(
            state: state,
            onClose: state.phase == LivePhase.ending
                ? null
                : () => _close(cubit, state),
          ),
          body: state.phase == LivePhase.failed
              ? _FailedView(
                  message: state.failure?.message ?? '',
                  micDenied:
                      state.failure?.code == LiveTutorCubit.micDeniedCode,
                  onType: () => widget.onTypeInstead(null),
                )
              : chat
              ? _ChatBody(
                  state: state,
                  web: _web,
                  typedChat: typedChat,
                  text: _text,
                  doneLabel: doneLabel,
                  onSend: () => _sendTyped(cubit),
                  onMute: cubit.toggleMute,
                  onDone: () => cubit.end(resume: true),
                )
              : _LiveBody(
                  state: state,
                  web: _web,
                  typedChat: typedChat,
                  doneLabel: doneLabel,
                  typing: _typing,
                  text: _text,
                  onSend: () => _sendTyped(cubit),
                  onToggleTyping: () => setState(() => _typing = !_typing),
                  onMute: cubit.toggleMute,
                  onResume: () => cubit.end(resume: true),
                ),
        );
      },
    );
  }
}

/// Lesson the doubt is about, from the session (shown under the tutor's name).
String? _lessonTitleOf(LiveTutorState state) {
  final context = state.session?.raw['context'];
  final title = context is Map ? context['lessonTitle'] : null;
  return title is String && title.isNotEmpty ? title : null;
}

/// Still getting ready (or closing): the stage shows the loader instead of the tutor.
bool _stageBusy(LiveTutorState state, bool hasWeb) =>
    !hasWeb ||
    state.avatar == AvatarStatus.loading ||
    state.phase == LivePhase.starting ||
    state.phase == LivePhase.connecting ||
    state.phase == LivePhase.ending ||
    state.phase == LivePhase.ended;

/// White sheet with rounded top corners, drag handle and a soft shadow.
class _SheetChrome extends StatelessWidget {
  const _SheetChrome({required this.header, required this.body});

  final Widget header;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.sheet),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 10),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
              child: header,
            ),
            Gap.sm,
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                child: body,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.state, required this.onClose});

  final LiveTutorState state;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final online = state.active;
    final lesson = _lessonTitleOf(state);
    return Row(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 46,
              height: 46,
              padding: const EdgeInsets.all(8),
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primaryTint, AppColors.primarySoft],
                ),
              ),
              child: Image.asset(
                AppAssets.logoMark,
                excludeFromSemantics: true,
              ),
            ),
            Positioned(
              right: -1,
              bottom: -1,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: online ? AppColors.success : AppColors.textDisabled,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.surface, width: 2.5),
                ),
              ),
            ),
          ],
        ),
        Gap.sm,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(LiveTutorStrings.tutorName, style: AppText.title),
              Text(
                lesson ?? LiveTutorStrings.yourTutor,
                style: AppText.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (state.phase != LivePhase.failed) _StatusChip(phase: state.phase),
        if (state.session != null) ...[
          Gap.xs,
          CircleIconButton(
            key: const ValueKey('tutor-report'),
            icon: Icons.flag_outlined,
            tooltip: LiveTutorStrings.report,
            size: 40,
            onPressed: () => _reportReply(context),
          ),
        ],
        Gap.xs,
        CircleIconButton(
          icon: Icons.close_rounded,
          tooltip: LiveTutorStrings.close,
          size: 40,
          onPressed: onClose,
        ),
      ],
    );
  }
}

/// "Report a reply": pick a reason, send it, confirm with a snack bar. Google Play requires an
/// in-app way to flag AI-generated content; only the reason is sent (no conversation text).
Future<void> _reportReply(BuildContext context) async {
  final cubit = context.read<LiveTutorCubit>();
  final messenger = ScaffoldMessenger.maybeOf(context);
  final reason = await showModalBottomSheet<TutorReportReason>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(LiveTutorStrings.reportTitle, style: AppText.title),
            Gap.xs,
            Text(LiveTutorStrings.reportBody, style: AppText.caption),
            Gap.sm,
            for (final (reason, label) in const [
              (TutorReportReason.wrong, LiveTutorStrings.reportWrong),
              (TutorReportReason.unsafe, LiveTutorStrings.reportUnsafe),
              (TutorReportReason.offTopic, LiveTutorStrings.reportOffTopic),
              (TutorReportReason.other, LiveTutorStrings.reportOther),
            ])
              ListTile(
                key: ValueKey('tutor-report-${reason.apiValue}'),
                contentPadding: EdgeInsets.zero,
                title: Text(label),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.of(sheetContext).pop(reason),
              ),
          ],
        ),
      ),
    ),
  );
  if (reason == null) return;
  final ok = await cubit.reportReply(reason);
  messenger?.showSnackBar(
    SnackBar(
      content: Text(
        ok ? LiveTutorStrings.reportThanks : LiveTutorStrings.reportFailed,
      ),
    ),
  );
}

/// Label and colours of each phase (status chip, stage glow).
(String, Color, Color) _phaseStyle(LivePhase phase) => switch (phase) {
  LivePhase.listening => (
    LiveTutorStrings.listening,
    AppColors.success,
    AppColors.successTint,
  ),
  LivePhase.thinking => (
    LiveTutorStrings.thinking,
    AppColors.warningText,
    AppColors.warningTint,
  ),
  LivePhase.speaking => (
    LiveTutorStrings.speaking,
    AppColors.primary,
    AppColors.primaryTint,
  ),
  LivePhase.muted => (
    LiveTutorStrings.muted,
    AppColors.danger,
    AppColors.dangerTint,
  ),
  LivePhase.ending || LivePhase.ended => (
    LiveTutorStrings.ending,
    AppColors.textMuted,
    AppColors.surfaceMuted,
  ),
  _ => (
    LiveTutorStrings.connecting,
    AppColors.textMuted,
    AppColors.surfaceMuted,
  ),
};

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.phase});

  final LivePhase phase;

  @override
  Widget build(BuildContext context) {
    final (label, color, tint) = _phaseStyle(phase);
    final animate = phase == LivePhase.listening || phase == LivePhase.speaking;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (animate)
            VoiceWave(color: color, bars: 4, height: 12)
          else
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppText.labelSmall.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveBody extends StatelessWidget {
  const _LiveBody({
    required this.state,
    required this.web,
    required this.typedChat,
    required this.doneLabel,
    required this.typing,
    required this.text,
    required this.onSend,
    required this.onToggleTyping,
    required this.onMute,
    required this.onResume,
  });

  final LiveTutorState state;
  final WebViewController? web;

  /// The plan allows typing (keyboard button shown).
  final bool typedChat;
  final String doneLabel;
  final bool typing;
  final TextEditingController text;
  final VoidCallback onSend;
  final VoidCallback onToggleTyping;
  final VoidCallback onMute;
  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final source = LiveTutorStrings.source(state.session);
    final lastChild = state.lines
        .where((l) => l.fromStudent)
        .map((l) => l.text)
        .lastOrNull;
    final ending = state.phase == LivePhase.ending;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: _AvatarStage(state: state, web: web),
        ),
        if (source != null) ...[
          Gap.xs,
          Align(
            alignment: Alignment.centerLeft,
            child: InfoPill(
              label: source,
              icon: Icons.menu_book_rounded,
              background: AppColors.successTint,
              foreground: AppColors.successDark,
            ),
          ),
        ],
        if (state.notice != null) ...[
          Gap.sm,
          Callout(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.warningText,
                  size: 20,
                ),
                Gap.xs,
                Expanded(child: Text(state.notice!, style: AppText.bodySmall)),
              ],
            ),
          ),
        ],
        if (lastChild != null) ...[
          Gap.sm,
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(LiveTutorStrings.youAsked, style: AppText.caption),
              ),
              Gap.xs,
              Expanded(
                child: Text(
                  lastChild,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.bodySmall.copyWith(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
        if (typing && typedChat) ...[
          Gap.sm,
          TextField(
            controller: text,
            autofocus: true,
            maxLength: 300,
            textInputAction: TextInputAction.send,
            enabled: state.active,
            onSubmitted: (_) => onSend(),
            decoration: InputDecoration(
              hintText: LiveTutorStrings.typeHint,
              counterText: '',
              isDense: true,
              suffixIcon: IconButton(
                tooltip: LiveTutorStrings.send,
                onPressed: state.active ? onSend : null,
                icon: const Icon(
                  Icons.arrow_upward_rounded,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
        Gap.sm,
        // Control dock: keyboard · big mic · resume.
        Container(
          padding: const EdgeInsets.all(AppSpacing.xs),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(AppRadius.xl + 8),
          ),
          child: Row(
            children: [
              if (typedChat) ...[
                _RoundControl(
                  icon: typing
                      ? Icons.keyboard_hide_rounded
                      : Icons.keyboard_alt_outlined,
                  tooltip: LiveTutorStrings.typeInstead,
                  onPressed: state.active ? onToggleTyping : null,
                ),
                Gap.xs,
              ],
              _MicButton(state: state, onPressed: state.active ? onMute : null),
              Gap.sm,
              Expanded(
                child: PrimaryButton(
                  label: doneLabel,
                  trailingArrow: false,
                  loading: ending,
                  leading: const Icon(Icons.play_arrow_rounded, size: 20),
                  onPressed: ending ? null : onResume,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _RoundControl extends StatelessWidget {
  const _RoundControl({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 52,
            height: 52,
            child: Icon(
              icon,
              color: enabled ? AppColors.ink : AppColors.textDisabled,
            ),
          ),
        ),
      ),
    );
  }
}

/// The mic toggle: blue when on (with a breathing ring while the tutor listens), red when off.
class _MicButton extends StatefulWidget {
  const _MicButton({required this.state, required this.onPressed});

  final LiveTutorState state;
  final VoidCallback? onPressed;

  @override
  State<_MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<_MicButton>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat();

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final muted = widget.state.muted;
    final listening = widget.state.phase == LivePhase.listening && !muted;
    final enabled = widget.onPressed != null;
    final fill = !enabled
        ? AppColors.textDisabled
        : (muted ? AppColors.dangerTint : AppColors.primary);
    return Tooltip(
      message: muted ? LiveTutorStrings.unmuteMic : LiveTutorStrings.muteMic,
      child: SizedBox(
        width: 62,
        height: 62,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (listening)
              AnimatedBuilder(
                animation: _pulse,
                builder: (context, _) => Container(
                  width: 52 + 10 * _pulse.value,
                  height: 52 + 10 * _pulse.value,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.success.withValues(
                      alpha: 0.3 * (1 - _pulse.value),
                    ),
                  ),
                ),
              ),
            Material(
              color: fill,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: widget.onPressed,
                child: SizedBox(
                  width: 52,
                  height: 52,
                  child: Icon(
                    muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                    color: muted ? AppColors.danger : Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The tutor's face. The WebView is always mounted (it has to load and talk), but it is covered
/// by the loader until the face has started and the voice is connected, and again while
/// closing. If Simli is unavailable the page itself shows the voice-only circle.
class _AvatarStage extends StatelessWidget {
  const _AvatarStage({required this.state, required this.web});

  final LiveTutorState state;
  final WebViewController? web;

  @override
  Widget build(BuildContext context) {
    final busy = _stageBusy(state, web != null);
    final (_, glow, _) = _phaseStyle(state.phase);
    final caption = state.caption.isNotEmpty
        ? state.caption
        : state.lines
                  .where((l) => !l.fromStudent)
                  .map((l) => l.text)
                  .lastOrNull ??
              '';
    final hint = state.phase == LivePhase.listening && caption.isEmpty;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppRadius.xl + 10),
        // Glows in the phase colour (green listening, blue explaining, amber thinking).
        color: busy ? AppColors.primarySoft : glow.withValues(alpha: 0.55),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppRadius.xl + 7),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const ColoredBox(color: _stageColor),
            if (web != null) WebViewWidget(controller: web!),
            // Everything the app draws over the page keeps to the part above the blackboard
            // (Step 4), so the board stays visible and its answer box can be tapped.
            _AbovePageBoard(
              fraction: state.boardFraction,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Rive mode: the animated Sahaj robot drawn over the (audio-only) tutor page.
                  if (state.avatar == AvatarStatus.character)
                    _CharacterStage(
                      state: state,
                      mouthLevel: context.read<LiveTutorCubit>().mouthLevel,
                    ),
                  if (!busy && state.active)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: _StagePill(
                        label: state.avatar == AvatarStatus.fallback
                            ? LiveTutorStrings.voiceOnly
                            : LiveTutorStrings.live,
                        dot:
                            state.avatar == AvatarStatus.live ||
                                state.avatar == AvatarStatus.character
                            ? AppColors.danger
                            : null,
                      ),
                    ),
                  if (!busy && (caption.isNotEmpty || hint))
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: _Caption(
                        text: hint ? LiveTutorStrings.askNow : caption,
                      ),
                    ),
                ],
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: busy
                  ? _StageShimmer(key: const ValueKey('loader'), state: state)
                  : const SizedBox.shrink(key: ValueKey('ready')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Confines app UI drawn over the tutor page to the top `1 - fraction` of it when the page
/// shows the blackboard in its bottom [fraction]; the full area otherwise.
class _AbovePageBoard extends StatelessWidget {
  const _AbovePageBoard({required this.fraction, required this.child});

  final double? fraction;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Always the same widgets (only the factor changes), so the robot is not re-created when
    // the board appears.
    return Align(
      alignment: Alignment.topCenter,
      child: FractionallySizedBox(
        widthFactor: 1,
        heightFactor: 1 - (fraction ?? 0),
        child: child,
      ),
    );
  }
}

/// Sahaj Sir, the animated teacher, on a soft sky backdrop (Rive mode). [TeacherDirector] picks
/// his state from the conversation; his mouth follows the live voice.
class _CharacterStage extends StatefulWidget {
  const _CharacterStage({required this.state, required this.mouthLevel});

  final LiveTutorState state;
  final ValueListenable<double> mouthLevel;

  @override
  State<_CharacterStage> createState() => _CharacterStageState();
}

class _CharacterStageState extends State<_CharacterStage> {
  final _director = TeacherDirector();
  late TeacherState _teacher = _director.stateFor(widget.state);
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // Timed reactions (greeting, happy, …) end and speaking/explaining alternate on their own.
    _tick = Timer.periodic(const Duration(milliseconds: 500), (_) => _update());
  }

  @override
  void didUpdateWidget(_CharacterStage old) {
    super.didUpdateWidget(old);
    _update();
  }

  void _update() {
    final next = _director.stateFor(widget.state);
    if (next != _teacher && mounted) setState(() => _teacher = next);
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -0.3),
          radius: 0.95,
          colors: [Color(0xFFFFFFFF), AppColors.primaryTint, Color(0xFFD9ECFD)],
          stops: [0, 0.55, 1],
        ),
      ),
      child: Padding(
        // Room at the top for the LIVE pill.
        padding: const EdgeInsets.fromLTRB(4, 22, 4, 0),
        child: TeacherCharacter(
          state: _teacher,
          mouthLevel: widget.mouthLevel,
          fallback: const Center(
            child: Icon(
              Icons.school_rounded,
              size: 96,
              color: AppColors.primary,
            ),
          ),
        ),
      ),
    );
  }
}

class _StagePill extends StatelessWidget {
  const _StagePill({required this.label, this.dot});

  final String label;
  final Color? dot;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (dot != null) ...[
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
            const SizedBox(width: 6),
          ],
          Text(
            label,
            style: AppText.labelSmall.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
            ),
          ),
        ],
      ),
    );
  }
}

/// Subtitle-style caption over the bottom of the stage; long answers show their newest words.
class _Caption extends StatelessWidget {
  const _Caption({required this.text});

  final String text;

  static const _maxChars = 170;

  @override
  Widget build(BuildContext context) {
    final shown = text.length > _maxChars
        ? '…${text.substring(text.length - _maxChars).trimLeft()}'
        : text;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Colors.black.withValues(alpha: 0.72)],
        ),
      ),
      child: Text(
        shown,
        textAlign: TextAlign.center,
        maxLines: 4,
        overflow: TextOverflow.fade,
        style: AppText.body.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          height: 1.35,
        ),
      ),
    );
  }
}

/// What the tutor is doing while it gets ready (or closes), for the loading placeholders.
String _readyStatus(LiveTutorState state) {
  if (state.phase == LivePhase.ending || state.phase == LivePhase.ended) {
    return LiveTutorStrings.savingSession;
  }
  if (state.session == null) return LiveTutorStrings.stepLesson;
  if (state.avatar == AvatarStatus.loading) return LiveTutorStrings.stepFace;
  return LiveTutorStrings.stepVoice;
}

/// Avatar mode, getting ready or closing: a shimmering silhouette of the tutor (head and
/// shoulders, like a video call about to start) with the current step in a pill.
class _StageShimmer extends StatelessWidget {
  const _StageShimmer({super.key, required this.state});

  final LiveTutorState state;

  @override
  Widget build(BuildContext context) {
    final status = _readyStatus(state);
    return Semantics(
      label: status,
      liveRegion: true,
      child: ColoredBox(
        color: AppColors.primaryTint,
        child: LayoutBuilder(
          builder: (context, box) {
            final head = (box.maxHeight * 0.32).clamp(64.0, 150.0);
            final shoulders = head * 1.25;
            return Stack(
              fit: StackFit.expand,
              children: [
                ExcludeSemantics(
                  child: Shimmer(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Align(
                          alignment: const Alignment(0, -0.3),
                          child: SkeletonCircle(size: head),
                        ),
                        // Rounded top, bottom cut off by the stage edge.
                        Positioned(
                          left: box.maxWidth * 0.14,
                          right: box.maxWidth * 0.14,
                          bottom: -shoulders * 0.35,
                          height: shoulders,
                          child: SkeletonBox(
                            height: shoulders,
                            radius: shoulders * 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: ExcludeSemantics(child: _StagePill(label: status)),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Chat (voice-only) mode, getting ready or closing: the voice orb idling while it connects.
class _ChatConnecting extends StatelessWidget {
  const _ChatConnecting({super.key, required this.state, required this.level});

  final LiveTutorState state;
  final ValueListenable<double> level;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.surfaceMuted,
      child: Center(
        child: _VoiceOrb(
          state: state,
          level: level,
          size: 180,
          label: _readyStatus(state),
        ),
      ),
    );
  }
}

class _FailedView extends StatelessWidget {
  const _FailedView({
    required this.message,
    required this.onType,
    this.micDenied = false,
  });

  final String message;
  final VoidCallback onType;

  /// The microphone permission is off: show how to turn it on, with a button to Settings.
  final bool micDenied;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Spacer(),
        Center(
          child: Container(
            width: 84,
            height: 84,
            decoration: const BoxDecoration(
              color: AppColors.warningTint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.wifi_tethering_error_rounded,
              color: AppColors.warningText,
              size: 40,
            ),
          ),
        ),
        Gap.lg,
        Text(
          LiveTutorStrings.cantTalk,
          textAlign: TextAlign.center,
          style: AppText.titleLarge,
        ),
        Gap.xs,
        Text(
          message,
          textAlign: TextAlign.center,
          style: AppText.body.copyWith(color: AppColors.textMuted),
        ),
        if (micDenied) ...[
          Gap.md,
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(LiveTutorStrings.micStepsTitle, style: AppText.label),
                Gap.xs,
                for (final (i, step) in LiveTutorStrings.micSteps.indexed)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('${i + 1}. $step', style: AppText.bodySmall),
                  ),
              ],
            ),
          ),
        ],
        const Spacer(),
        if (micDenied) ...[
          PrimaryButton(
            label: LiveTutorStrings.openSettings,
            trailingArrow: false,
            leading: const Icon(Icons.settings_outlined, size: 20),
            onPressed: openAppSettings,
          ),
          Gap.xs,
        ],
        PrimaryButton(
          color: micDenied ? AppColors.inkSoft : AppColors.primary,
          label: LiveTutorStrings.typeMyDoubt,
          trailingArrow: false,
          leading: const Icon(Icons.keyboard_alt_outlined, size: 20),
          onPressed: onType,
        ),
      ],
    );
  }
}

/// Basic plan: no avatar. A voice orb that reacts to the conversation, and every question and
/// answer listed one after another like a chat. The tutor page (WebView) still runs the voice;
/// it is kept mounted but out of sight.
class _ChatBody extends StatelessWidget {
  const _ChatBody({
    required this.state,
    required this.web,
    required this.typedChat,
    required this.text,
    required this.doneLabel,
    required this.onSend,
    required this.onMute,
    required this.onDone,
  });

  final LiveTutorState state;
  final WebViewController? web;
  final bool typedChat;
  final TextEditingController text;
  final String doneLabel;
  final VoidCallback onSend;
  final VoidCallback onMute;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final busy = _stageBusy(state, web != null);
    final ending = state.phase == LivePhase.ending;
    final source = LiveTutorStrings.source(state.session);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xl + 7),
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Audio only: the page must stay attached to keep the voice running. With the
                // blackboard (Step 4) it fills the area and its board shows below the chat.
                // Same widget path either way, so the page is never re-created.
                if (web != null)
                  Positioned(
                    left: 0,
                    top: 0,
                    right: state.boardFraction == null ? null : 0,
                    bottom: state.boardFraction == null ? null : 0,
                    width: state.boardFraction == null ? 1 : null,
                    height: state.boardFraction == null ? 1 : null,
                    child: ExcludeSemantics(
                      excluding: state.boardFraction == null,
                      child: WebViewWidget(controller: web!),
                    ),
                  ),
                _AbovePageBoard(
                  fraction: state.boardFraction,
                  child: ColoredBox(
                    color: AppColors.surfaceMuted,
                    child: Column(
                      children: [
                        Gap.sm,
                        _VoiceOrb(
                          state: state,
                          level: context.read<LiveTutorCubit>().mouthLevel,
                        ),
                        Gap.xs,
                        Expanded(child: _Transcript(state: state)),
                      ],
                    ),
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  child: busy
                      ? _ChatConnecting(
                          key: const ValueKey('loader'),
                          state: state,
                          level: context.read<LiveTutorCubit>().mouthLevel,
                        )
                      : const SizedBox.shrink(key: ValueKey('ready')),
                ),
              ],
            ),
          ),
        ),
        if (source != null) ...[
          Gap.xs,
          Align(
            alignment: Alignment.centerLeft,
            child: InfoPill(
              label: source,
              icon: Icons.menu_book_rounded,
              background: AppColors.successTint,
              foreground: AppColors.successDark,
            ),
          ),
        ],
        if (state.notice != null) ...[
          Gap.sm,
          Callout(
            padding: const EdgeInsets.all(AppSpacing.sm),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: AppColors.warningText,
                  size: 20,
                ),
                Gap.xs,
                Expanded(child: Text(state.notice!, style: AppText.bodySmall)),
              ],
            ),
          ),
        ],
        if (typedChat) ...[
          Gap.sm,
          TextField(
            controller: text,
            maxLength: 300,
            textInputAction: TextInputAction.send,
            enabled: state.active,
            onSubmitted: (_) => onSend(),
            decoration: InputDecoration(
              hintText: LiveTutorStrings.typeQuestion,
              counterText: '',
              isDense: true,
              suffixIcon: IconButton(
                tooltip: LiveTutorStrings.send,
                onPressed: state.active ? onSend : null,
                icon: const Icon(
                  Icons.arrow_upward_rounded,
                  color: AppColors.primary,
                ),
              ),
            ),
          ),
        ],
        Gap.sm,
        Container(
          padding: const EdgeInsets.all(AppSpacing.xs),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(AppRadius.xl + 8),
          ),
          child: Row(
            children: [
              _MicButton(state: state, onPressed: state.active ? onMute : null),
              Gap.sm,
              Expanded(
                child: PrimaryButton(
                  label: doneLabel,
                  trailingArrow: false,
                  loading: ending,
                  leading: const Icon(Icons.check_rounded, size: 20),
                  onPressed: ending ? null : onDone,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Voice-assistant style orb: a glossy sphere of soft blue clouds that keep swirling. It swells
/// and churns with the tutor's voice while it speaks, breathes gently while listening, pulses
/// while thinking, and turns grey and slow when the mic is off.
class _VoiceOrb extends StatefulWidget {
  const _VoiceOrb({
    required this.state,
    required this.level,
    this.size = 140,
    this.label,
  });

  final LiveTutorState state;

  /// The tutor's voice level (0..1) while it speaks.
  final ValueListenable<double> level;
  final double size;

  /// Text under the orb; defaults to the phase name.
  final String? label;

  @override
  State<_VoiceOrb> createState() => _VoiceOrbState();
}

class _VoiceOrbState extends State<_VoiceOrb>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final _frame = ValueNotifier<int>(0);
  Duration _last = Duration.zero;

  /// Animation clock; runs faster when the tutor is busy.
  double time = 0;

  /// Smoothed voice energy (fast attack, slow release, like a level meter).
  double energy = 0;

  LivePhase get phase => widget.state.phase;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _last).inMicroseconds / 1e6;
    _last = elapsed;
    final target = phase == LivePhase.speaking
        ? widget.level.value.clamp(0.0, 1.0)
        : 0.0;
    energy += (target - energy) * (target > energy ? 0.35 : 0.08);
    final speed = switch (phase) {
      LivePhase.speaking => 1.0 + 1.6 * energy,
      LivePhase.thinking => 2.2,
      LivePhase.listening => 0.8,
      LivePhase.muted => 0.15,
      _ => 0.45,
    };
    time += dt * speed;
    _frame.value++;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (phaseLabel, _, _) = _phaseStyle(phase);
    final label = widget.label ?? phaseLabel;
    return Semantics(
      label: label,
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox.square(
            dimension: widget.size,
            child: CustomPaint(painter: _OrbPainter(this)),
          ),
          const SizedBox(height: 6),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Text(
              label,
              key: ValueKey(label),
              style: AppText.labelSmall.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Colours of the orb: a vertical base gradient plus three drifting cloud blobs.
class _OrbPalette {
  const _OrbPalette(this.top, this.bottom, this.blobs, this.glow);

  final Color top;
  final Color bottom;
  final List<Color> blobs;
  final Color glow;

  static const live = _OrbPalette(Color(0xFFE8F5FF), Color(0xFF1C8BFF), [
    Color(0xE6FFFFFF),
    Color(0xE67CC8FF),
    Color(0xB3025BC3),
  ], AppColors.sky);

  static const off = _OrbPalette(Color(0xFFF5F6F9), Color(0xFFB4BCCB), [
    Color(0xE6FFFFFF),
    Color(0xCCDDE2EA),
    Color(0x998E98AA),
  ], Color(0xFF9AA3B2));
}

class _OrbPainter extends CustomPainter {
  _OrbPainter(this.orb) : super(repaint: orb._frame);

  final _VoiceOrbState orb;

  @override
  void paint(Canvas canvas, Size size) {
    final t = orb.time;
    final e = orb.energy;
    final phase = orb.phase;
    final palette = phase == LivePhase.muted
        ? _OrbPalette.off
        : _OrbPalette.live;
    final center = size.center(Offset.zero);
    final maxR = size.shortestSide / 2;

    final breathe = math.sin(t * 1.6) * 0.025;
    final pulse = phase == LivePhase.thinking ? math.sin(t * 2.6) * 0.04 : 0.0;
    final r = maxR * (0.74 + 0.16 * e + breathe + pulse);

    // Soft halo that brightens with the voice.
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..color = palette.glow.withValues(alpha: 0.28 + 0.35 * e)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.22),
    );

    final bounds = Rect.fromCircle(center: center, radius: r);
    canvas.save();
    canvas.clipPath(Path()..addOval(bounds));
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.top, palette.bottom],
        ).createShader(bounds),
    );

    // Swirling clouds: each blob drifts on its own looping path inside the sphere.
    for (var i = 0; i < palette.blobs.length; i++) {
      final a = t * (0.55 + i * 0.25) + i * 2.1;
      final reach = 0.34 + 0.12 * e;
      final offset = Offset(
        math.cos(a) * r * reach,
        math.sin(a * 1.3 + i) * r * (reach - 0.04),
      );
      final blobR = r * (0.55 + 0.1 * math.sin(t * 0.9 + i) + 0.12 * e);
      canvas.drawCircle(
        center + offset,
        blobR,
        Paint()
          ..color = palette.blobs[i]
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.3),
      );
    }

    // Glossy highlight, top left.
    canvas.drawCircle(
      center + Offset(-r * 0.32, -r * 0.38),
      r * 0.32,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.5)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.25),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OrbPainter old) => old.orb != orb;
}

/// Every question and answer of the conversation, newest at the bottom. The answer being
/// spoken right now shows as it streams in.
class _Transcript extends StatelessWidget {
  const _Transcript({required this.state});

  final LiveTutorState state;

  @override
  Widget build(BuildContext context) {
    final items = <LiveLine>[
      ...state.lines,
      if (state.caption.isNotEmpty)
        LiveLine(fromStudent: false, text: state.caption),
    ];
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Text(
            LiveTutorStrings.chatEmpty,
            textAlign: TextAlign.center,
            style: AppText.bodySmall,
          ),
        ),
      );
    }
    // Reversed so the newest message is always in view without manual scrolling.
    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.sm,
        AppSpacing.xs,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      itemCount: items.length,
      itemBuilder: (context, i) => _Bubble(line: items[items.length - 1 - i]),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.line});

  final LiveLine line;

  @override
  Widget build(BuildContext context) {
    final mine = line.fromStudent;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.72,
        ),
        decoration: BoxDecoration(
          color: mine ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(mine ? 16 : 4),
            bottomRight: Radius.circular(mine ? 4 : 16),
          ),
        ),
        child: Semantics(
          label: mine ? LiveTutorStrings.you : LiveTutorStrings.tutorName,
          child: Text(
            line.text,
            style: AppText.bodySmall.copyWith(
              color: mine ? Colors.white : AppColors.ink,
              height: 1.35,
            ),
          ),
        ),
      ),
    );
  }
}
