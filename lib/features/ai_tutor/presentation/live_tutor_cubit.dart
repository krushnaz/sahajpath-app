import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/ai_tutor/data/tutor_audio_route.dart';
import 'package:sahajpath_app/features/ai_tutor/domain/live_tutor.dart';
import 'package:sahajpath_app/features/digital_blackboard/presentation/board_strings.dart';

enum LivePhase {
  /// Asking for the microphone and creating the session on the backend.
  starting,

  /// Tutor page loading / connecting to the voice and avatar services.
  connecting,
  listening,
  thinking,
  speaking,
  muted,

  /// Closing (backend `end` in flight).
  ending,
  ended,
  failed,
}

class LiveLine extends Equatable {
  const LiveLine({required this.fromStudent, required this.text});

  final bool fromStudent;
  final String text;

  @override
  List<Object?> get props => [fromStudent, text];
}

/// Tutor face: still loading, the Simli avatar (live), the animated Sahaj robot drawn by the
/// app (character, TUTOR_AVATAR_MODE=rive), or the voice-only circle (fallback).
enum AvatarStatus { loading, live, character, fallback }

class LiveTutorState extends Equatable {
  const LiveTutorState({
    this.phase = LivePhase.starting,
    this.pageUrl,
    this.session,
    this.lines = const [],
    this.caption = '',
    this.muted = false,
    this.avatar = AvatarStatus.loading,
    this.notice,
    this.failure,
    this.outcome,
    this.boardFraction,
  });

  final LivePhase phase;

  /// Share of the tutor page (from the bottom) used by the digital blackboard (Step 4), as the
  /// page reports it (`boardLayout`). Null without a board. App UI drawn over the page (the
  /// robot, captions) keeps to the part above it so the board and its answer box stay usable.
  final double? boardFraction;

  /// The tutor page to load. Set as soon as the microphone is allowed, so the page loads while
  /// the session is being created (it holds no data; the session reaches it by the bridge).
  final Uri? pageUrl;
  final LiveTutorSession? session;
  final List<LiveLine> lines;

  /// Tutor words being spoken right now (live caption).
  final String caption;
  final bool muted;

  /// Loading until the page reports the Simli avatar started, failed or is not configured.
  final AvatarStatus avatar;

  /// Safety message shown to the child (redirect / end).
  final String? notice;
  final Failure? failure;

  /// Set once the conversation is over; the lesson reads it.
  final LiveTutorOutcome? outcome;

  bool get active =>
      phase == LivePhase.listening ||
      phase == LivePhase.thinking ||
      phase == LivePhase.speaking ||
      phase == LivePhase.muted;

  LiveTutorState copyWith({
    LivePhase? phase,
    Uri? pageUrl,
    LiveTutorSession? session,
    List<LiveLine>? lines,
    String? caption,
    bool? muted,
    AvatarStatus? avatar,
    String? notice,
    Failure? failure,
    LiveTutorOutcome? outcome,
    double? boardFraction,
  }) => LiveTutorState(
    boardFraction: boardFraction ?? this.boardFraction,
    phase: phase ?? this.phase,
    pageUrl: pageUrl ?? this.pageUrl,
    session: session ?? this.session,
    lines: lines ?? this.lines,
    caption: caption ?? this.caption,
    muted: muted ?? this.muted,
    avatar: avatar ?? this.avatar,
    notice: notice ?? this.notice,
    failure: failure ?? this.failure,
    outcome: outcome ?? this.outcome,
  );

  @override
  List<Object?> get props => [
    phase,
    pageUrl,
    session,
    lines,
    caption,
    muted,
    avatar,
    notice,
    failure,
    outcome,
    boardFraction,
  ];
}

/// Sends one message to the tutor page (`window.sahajpath.receive`).
typedef TutorPageSender = Future<void> Function(Map<String, dynamic> message);

/// Drives one live "Ask a doubt" conversation.
///
/// The tutor page (WebView) does the audio: mic → OpenAI Realtime, tutor voice → Simli avatar.
/// This cubit owns everything that needs the child's session: it creates the session on the
/// backend, relays every completed transcript to the backend child-safety check and acts on the
/// verdict, answers the tutor's `lookup_textbook` tool from the backend, and reports usage at the
/// end so voice time and cost are logged.
class LiveTutorCubit extends Cubit<LiveTutorState> {
  LiveTutorCubit({
    required this.target,
    required LiveTutorRepository repository,
    required Future<bool> Function() requestMicrophone,
    TutorAudioRoute audioRoute = const NoopTutorAudioRoute(),
    Uri? pageUrl,
  }) : _repo = repository,
       // ignore: prefer_initializing_formals (a private field cannot be a named parameter)
       _pageUrl = pageUrl,
       _audio = audioRoute,
       _requestMic = requestMicrophone,
       super(const LiveTutorState());

  static const micDeniedCode = 'MIC_DENIED';

  /// What the child sees for an error the tutor page reported (codes from live-tutor.html).
  /// Only MIC_DENIED is a permission problem (the sheet then shows how to allow it).
  static String pageErrorMessage(String code) => switch (code) {
    micDeniedCode =>
      'Please allow the microphone to talk to your tutor, or type your doubt.',
    'MIC_BUSY' => 'Another app is using the microphone. Close it (or end the call) and try again, or type your doubt.',
    'MIC_NOT_FOUND' =>
      'No microphone was found on this phone. You can type your doubt instead.',
    'MIC_INSECURE' => 'The voice tutor needs a secure (https) connection to the server. You can type your doubt instead.',
    'MIC_FAILED' =>
      "The microphone couldn't start. Please try again, or type your doubt.",
    _ => "Your tutor couldn't connect. Please try again, or type your doubt.",
  };

  /// Lesson doubt, practice hints or attempt review.
  final LiveTutorTarget target;
  final LiveTutorRepository _repo;
  final Future<bool> Function() _requestMic;
  final TutorAudioRoute _audio;
  final Uri? _pageUrl;
  bool _audioRouted = false;

  /// Last route the phone reported (`bluetooth` | `headset` | `speaker`).
  String? _route;

  /// Last media volume the phone reported (0..1); the page mutes the voice at 0.
  double? _volume;

  /// Voice loudness 0..1 while the tutor speaks; drives the Sahaj robot's mouth.
  final mouthLevel = ValueNotifier<double>(0);

  TutorPageSender? _page;
  bool _pageReady = false;
  bool _startSent = false;
  LiveUsage _usage = const LiveUsage();
  int? _firstAudioMs;
  int _studentTurns = 0;
  DateTime? _connectedAt;
  bool _resumeOnEnd = false;
  Future<void>? _ending;

  Future<void> start() async {
    if (!await _requestMic()) {
      _fail(
        const Failure(
          code: micDeniedCode,
          message: 'Please allow the microphone to talk to your tutor, or type your doubt.',
        ),
      );
      return;
    }
    if (isClosed) return;
    // Everything that does not need the session starts now, in parallel with creating it: the
    // tutor page loads, and the call audio is routed (headset or speaker). Nothing waits for a
    // headset: the phone re-routes whenever one is connected or removed, at any time.
    emit(state.copyWith(phase: LivePhase.connecting, pageUrl: _pageUrl));
    unawaited(_routeAudio());
    try {
      final session = await _repo.start(target);
      if (isClosed) return;
      emit(
        state.copyWith(
          session: session,
          pageUrl: state.pageUrl ?? session.clientUrl,
        ),
      );
      _sendStartIfReady();
    } on Failure catch (failure) {
      _fail(failure);
      _restoreAudio();
    }
  }

  Future<void> _routeAudio() async {
    _audioRouted = true;
    try {
      await _audio
          .start(
            onRoute: (route) {
              _route = route;
              // Before the page is ready it gets the route with `ready` (see onPageMessage).
              if (!isClosed && _pageReady) {
                unawaited(_send({'type': 'route', 'route': route}));
              }
            },
            onVolume: (v) {
              _volume = v;
              if (!isClosed && _pageReady) {
                unawaited(_send({'type': 'volume', 'v': v}));
              }
            },
          )
          .timeout(const Duration(seconds: 3));
    } on Object catch (e) {
      // Best-effort: the tutor still works on the default output.
      debugPrint('[live-tutor] audio route: $e');
    }
  }

  /// The WebView is ready to receive messages.
  void attachPage(TutorPageSender sender) => _page = sender;

  /// A message posted by the tutor page (`SahajpathBridge.postMessage`).
  Future<void> onPageMessage(String raw) async {
    final Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException {
      return;
    }
    if (decoded is! Map<String, dynamic> || isClosed) return;
    final msg = decoded;
    switch (msg['type']) {
      case 'ready':
        _pageReady = true;
        // The route first: the page picks microphone settings for it before opening the mic.
        final route = _route;
        if (route != null) unawaited(_send({'type': 'route', 'route': route}));
        final volume = _volume;
        if (volume != null) unawaited(_send({'type': 'volume', 'v': volume}));
        _sendStartIfReady();
      case 'connected':
        _connectedAt ??= DateTime.now();
      case 'state':
        _onPageState(msg['state'] as String?);
      case 'avatar':
        // Mid-session Simli errors (status "error") keep the current face.
        final status = switch (msg['status']) {
          'ok' => AvatarStatus.live,
          'character' => AvatarStatus.character,
          'failed' || 'none' => AvatarStatus.fallback,
          _ => null,
        };
        if (status != null) emit(state.copyWith(avatar: status));
      case 'level':
        // Voice loudness for the robot's mouth: kept out of the state (25 updates a second).
        final v = msg['v'];
        if (v is num) mouthLevel.value = v.toDouble().clamp(0.0, 1.0);
      case 'partial':
        if (msg['role'] == 'tutor') {
          emit(
            state.copyWith(
              caption: state.caption + (msg['text'] as String? ?? ''),
            ),
          );
        }
      case 'transcript':
        await _onTranscript(
          msg['role'] == 'student',
          msg['text'] as String? ?? '',
        );
      case 'tool':
        await _onTool(msg);
      case 'boardAnswer':
        await _onBoardAnswer(msg['text']);
      case 'boardLayout':
        final f = msg['boardFraction'];
        if (f is num && f > 0 && f < 1) {
          emit(state.copyWith(boardFraction: f.toDouble()));
        }
      case 'usage':
        final usage = msg['usage'];
        if (usage is Map<String, dynamic>) _usage = LiveUsage.fromJson(usage);
      case 'latency':
        final ms = msg['firstAudioMs'];
        if (_firstAudioMs == null && ms is num) _firstAudioMs = ms.toInt();
      case 'error':
        final code = msg['code'] as String? ?? 'CONNECT_FAILED';
        final detail = msg['detail'];
        if (detail is String && detail.isNotEmpty) {
          debugPrint('Live tutor page error $code: $detail');
        }
        _fail(Failure(code: code, message: pageErrorMessage(code)));
        unawaited(_finish('error'));
      case 'ended':
        final usage = msg['usage'];
        if (usage is Map<String, dynamic>) _usage = LiveUsage.fromJson(usage);
        unawaited(_finish(msg['reason'] as String? ?? 'closed'));
    }
  }

  /// Typed doubt inside the live conversation. Checked BEFORE it reaches the model.
  Future<void> sendText(String text) async {
    final question = text.trim();
    final session = state.session;
    if (question.isEmpty || session == null || !state.active) return;
    emit(
      state.copyWith(
        lines: [
          ...state.lines,
          LiveLine(fromStudent: true, text: question),
        ],
        caption: '',
      ),
    );
    _studentTurns++;
    final verdict = await _check(session.id, fromStudent: true, text: question);
    if (verdict.action == SafetyAction.continueTurn) {
      await _send({'type': 'sendText', 'text': question});
    } else {
      await _applyVerdict(verdict);
    }
  }

  Future<void> toggleMute() async {
    final muted = !state.muted;
    emit(state.copyWith(muted: muted));
    await _send({'type': 'mute', 'muted': muted});
  }

  /// "Report" in the tutor header: flags the conversation for staff review. Returns false when
  /// there is no session yet or the request failed (the sheet says so; nothing is lost).
  Future<bool> reportReply(TutorReportReason reason) async {
    final session = state.session;
    if (session == null) return false;
    try {
      await _repo.report(session.id, reason);
      return true;
    } on Object catch (e) {
      debugPrint('[live-tutor] report failed: $e');
      return false;
    }
  }

  /// "Got it! Resume video" (resume = true) or close (resume = false).
  Future<void> end({required bool resume}) {
    _resumeOnEnd = resume;
    if (state.session == null || !_startSent) {
      // Nothing started on the provider side yet.
      return _finish(resume ? 'resume' : 'user');
    }
    unawaited(_send({'type': 'stop', 'reason': resume ? 'resume' : 'user'}));
    // The page answers with `ended` (usage); do not wait forever for it.
    return Future<void>.delayed(const Duration(seconds: 2))
        .then((_) => _finish(resume ? 'resume' : 'user'));
  }

  // ── internals ──

  void _sendStartIfReady() {
    final session = state.session;
    if (!_pageReady || session == null || _startSent) return;
    _startSent = true;
    unawaited(
      _send({
        'type': 'start',
        'session': session.board
            ? {...session.raw, 'boardLabels': BoardStrings.liveLabels}
            : session.raw,
      }),
    );
  }

  void _onPageState(String? value) {
    final phase = switch (value) {
      'connecting' => LivePhase.connecting,
      'listening' => LivePhase.listening,
      'thinking' => LivePhase.thinking,
      'speaking' => LivePhase.speaking,
      'muted' => LivePhase.muted,
      _ => null,
    };
    if (phase == null || !(_isLive || phase == LivePhase.connecting)) return;
    emit(
      state.copyWith(
        phase: phase,
        // A new tutor turn starts a new caption.
        caption: phase == LivePhase.thinking ? '' : null,
      ),
    );
  }

  bool get _isLive =>
      state.phase != LivePhase.ending &&
      state.phase != LivePhase.ended &&
      state.phase != LivePhase.failed;

  Future<void> _onTranscript(bool fromStudent, String text) async {
    final session = state.session;
    final trimmed = text.trim();
    if (session == null || trimmed.isEmpty) return;
    if (fromStudent) _studentTurns++;
    emit(
      state.copyWith(
        lines: [
          ...state.lines,
          LiveLine(fromStudent: fromStudent, text: trimmed),
        ],
        caption: fromStudent ? null : '',
      ),
    );
    final verdict = await _check(
      session.id,
      fromStudent: fromStudent,
      text: trimmed,
    );
    if (verdict.action != SafetyAction.continueTurn) {
      await _applyVerdict(verdict);
    }
  }

  Future<TurnVerdict> _check(
    String sessionId, {
    required bool fromStudent,
    required String text,
  }) async {
    try {
      return await _repo.checkTurn(
        sessionId,
        fromStudent: fromStudent,
        text: text,
      );
    } on Failure catch (failure) {
      // The session was closed on the server (e.g. blocked): stop talking.
      if (failure.statusCode == 409) {
        return const TurnVerdict(action: SafetyAction.end);
      }
      // Network hiccup: the provider's own safety still applies; keep the lesson going.
      return TurnVerdict.ok;
    }
  }

  Future<void> _applyVerdict(TurnVerdict verdict) async {
    if (isClosed) return;
    emit(state.copyWith(notice: verdict.message));
    await _send({
      'type': 'verdict',
      'action': verdict.action == SafetyAction.end ? 'END' : 'REDIRECT',
      'message': verdict.message,
    });
  }

  Future<void> _onTool(Map<String, dynamic> msg) async {
    final session = state.session;
    final callId = msg['callId'];
    if (session == null || callId is! String) return;
    final args = msg['args'];
    switch (msg['name']) {
      case 'lookup_textbook':
        final query = args is Map ? (args['query'] as String? ?? '') : '';
        Map<String, dynamic> output;
        try {
          output = await _repo.lookup(session.id, query);
        } on Failure {
          output = {
            'passages': <Object>[],
            'note': 'The textbook could not be checked right now. Say so kindly; do not guess.',
          };
        }
        await _send({'type': 'toolResult', 'callId': callId, 'output': output});
      case 'write_on_board':
        // Only the backend-validated steps are drawn; nothing from the model goes straight to
        // the board.
        final steps = args is Map && args['steps'] is List
            ? args['steps'] as List
            : const <Object?>[];
        try {
          final written = await _repo.writeBoard(session.id, steps);
          await _send({
            'type': 'toolResult',
            'callId': callId,
            'output': written.toToolOutput(),
            'board': written.steps,
          });
        } on Failure {
          await _send({
            'type': 'toolResult',
            'callId': callId,
            'output': {'error': 'board unavailable'},
          });
        }
      default:
        // An unknown tool still gets an answer, so the conversation continues.
        await _send({
          'type': 'toolResult',
          'callId': callId,
          'output': {'error': 'Unknown tool.'},
        });
    }
  }

  /// The child's typed board answer: stored and safety-checked by the backend before the page
  /// speaks it to the tutor. On a network error the page keeps the text for a retry.
  Future<void> _onBoardAnswer(Object? raw) async {
    final session = state.session;
    final text = raw is String ? raw.trim() : '';
    if (session == null || text.isEmpty) return;
    BoardAnswer result;
    try {
      result = await _repo.answerBoard(session.id, text);
    } on Failure {
      result = BoardAnswer.unavailable;
    }
    if (isClosed) return;
    final action = result.verdict['action'];
    final message = result.verdict['message'];
    if (action == 'CONTINUE' && result.step != null) {
      _studentTurns++;
      emit(
        state.copyWith(
          lines: [
            ...state.lines,
            LiveLine(fromStudent: true, text: text),
          ],
        ),
      );
    } else if ((action == 'REDIRECT' || action == 'END') && message is String) {
      emit(state.copyWith(notice: message));
    }
    await _send({
      'type': 'boardAnswerResult',
      'step': result.step,
      'verdict': result.verdict,
    });
  }

  Future<void> _send(Map<String, dynamic> message) async {
    final page = _page;
    if (page == null) return;
    try {
      await page(message);
    } catch (_) {
      // The page is gone (WebView disposed); nothing to do.
    }
  }

  void _fail(Failure failure) {
    if (isClosed) return;
    emit(state.copyWith(phase: LivePhase.failed, failure: failure));
  }

  Future<void> _finish(String reason) => _ending ??= _doFinish(reason);

  Future<void> _doFinish(String reason) async {
    _restoreAudio();
    final session = state.session;
    final failed = state.phase == LivePhase.failed;
    if (!isClosed && !failed) emit(state.copyWith(phase: LivePhase.ending));
    Duration? left;
    if (session != null) {
      try {
        left = await _repo.end(
          session.id,
          usage: _usage,
          reason: reason,
          firstAudioLatencyMs: _firstAudioMs,
        );
      } on Failure {
        left = null;
      }
    }
    final used = _connectedAt == null
        ? Duration.zero
        : DateTime.now().difference(_connectedAt!);
    final outcome = LiveTutorOutcome(
      voiceUsed: used,
      voiceLeftToday: left,
      doubtsAsked: _studentTurns > 0 ? 1 : 0,
      resume: _resumeOnEnd,
    );
    if (isClosed) return;
    emit(
      state.copyWith(
        phase: failed ? LivePhase.failed : LivePhase.ended,
        outcome: outcome,
      ),
    );
  }

  void _restoreAudio() {
    if (!_audioRouted) return;
    _audioRouted = false;
    unawaited(_audio.stop());
  }

  @override
  Future<void> close() {
    _restoreAudio();
    mouthLevel.dispose();
    // Leaving the lesson mid-conversation still ends it on the server (voice time + cost).
    if (_ending == null && state.session != null) {
      unawaited(_send({'type': 'stop', 'reason': 'closed'}));
      final session = state.session!;
      unawaited(
        _repo
            .end(
              session.id,
              usage: _usage,
              reason: 'closed',
              firstAudioLatencyMs: _firstAudioMs,
            )
            .then((_) {}, onError: (Object _) {}),
      );
    }
    return super.close();
  }
}
