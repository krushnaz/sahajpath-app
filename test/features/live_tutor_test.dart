import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/ai_tutor/data/live_tutor_repository_impl.dart';
import 'package:sahajpath_app/features/ai_tutor/data/tutor_audio_route.dart';
import 'package:sahajpath_app/features/ai_tutor/domain/live_tutor.dart';
import 'package:sahajpath_app/features/ai_tutor/presentation/live_tutor_cubit.dart';
import 'package:sahajpath_app/features/lesson/data/repositories/mock_lesson_repositories.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/doubt.dart';
import 'package:sahajpath_app/features/lesson/presentation/bloc/lesson_cubit.dart';

const _sessionJson = {
  'sessionId': 's1',
  'clientUrl': 'http://127.0.0.1:4000/api/v1/tutor/live-client',
  'maxDurationSec': 600,
  'voiceSecondsLeftToday': 1800,
  'realtime': {
    'clientSecret': 'ek_x',
    'websocketUrl': 'wss://x',
    'greeting': 'hi',
  },
  'avatar': {'sessionToken': 't', 'faceId': 'f', 'sdkUrl': 'https://esm.sh/x'},
  'context': {
    'sourcePages': [56, 58],
  },
};

class _FakeRepo implements LiveTutorRepository {
  Failure? startFailure;
  TurnVerdict verdict = TurnVerdict.ok;
  final checked = <String>[];
  final lookups = <String>[];
  LiveUsage? endedWith;
  String? endReason;
  int ends = 0;

  @override
  Future<LiveTutorSession> start(LiveTutorTarget target) async {
    if (startFailure != null) throw startFailure!;
    return LiveTutorRepositoryImpl.parseSession(
      jsonDecode(jsonEncode(_sessionJson)),
    );
  }

  @override
  Future<TurnVerdict> checkTurn(
    String sessionId, {
    required bool fromStudent,
    required String text,
  }) async {
    checked.add('${fromStudent ? 'S' : 'T'}:$text');
    return verdict;
  }

  final reports = <String>[];
  Object? reportFailure;

  @override
  Future<void> report(String sessionId, TutorReportReason reason) async {
    if (reportFailure != null) throw reportFailure!;
    reports.add('$sessionId:${reason.apiValue}');
  }

  @override
  Future<Map<String, dynamic>> lookup(String sessionId, String query) async {
    lookups.add(query);
    return {
      'passages': [
        {'ref': 'L1', 'page': 59, 'text': 'A plane mirror forms an image.'},
      ],
      'note': null,
    };
  }

  @override
  Future<BoardWrite> writeBoard(String sessionId, List<Object?> steps) async =>
      const BoardWrite(steps: []);

  @override
  Future<BoardAnswer> answerBoard(String sessionId, String text) async =>
      BoardAnswer.unavailable;

  @override
  Future<Duration> end(
    String sessionId, {
    required LiveUsage usage,
    required String reason,
    int? firstAudioLatencyMs,
  }) async {
    ends++;
    endedWith = usage;
    endReason = reason;
    return const Duration(minutes: 25);
  }
}

/// Session creation that waits until released (to observe what happens meanwhile).
class _SlowRepo extends _FakeRepo {
  final release = Completer<void>();

  @override
  Future<LiveTutorSession> start(LiveTutorTarget target) async {
    await release.future;
    return super.start(target);
  }
}

/// Reports "bluetooth" at once; [onRoute] later reports a headset change mid-session.
class _FakeAudio implements TutorAudioRoute {
  ValueChanged<String>? onRoute;
  bool started = false;
  bool stopped = false;

  @override
  Future<void> start({
    ValueChanged<String>? onRoute,
    ValueChanged<double>? onVolume,
  }) async {
    started = true;
    this.onRoute = onRoute;
    onRoute?.call('bluetooth');
    onVolume?.call(0.4);
  }

  @override
  Future<void> stop() async => stopped = true;
}

void main() {
  late _FakeRepo repo;
  late List<Map<String, dynamic>> sent;

  LiveTutorCubit make({bool mic = true}) {
    final cubit = LiveTutorCubit(
      target: const LiveTutorTarget.lesson('l1', Duration(minutes: 4)),
      repository: repo,
      requestMicrophone: () async => mic,
    );
    cubit.attachPage((m) async => sent.add(m));
    return cubit;
  }

  Future<void> page(LiveTutorCubit c, Map<String, dynamic> msg) =>
      c.onPageMessage(jsonEncode(msg));

  setUp(() {
    repo = _FakeRepo();
    sent = [];
  });

  test('parses the session and keeps only grounding pages', () {
    final s = LiveTutorRepositoryImpl.parseSession(_sessionJson);
    expect(s.id, 's1');
    expect(s.hasAvatar, isTrue);
    expect(s.sourcePages, [56, 58]);
    expect(s.maxDuration, const Duration(minutes: 10));
    expect(
      () => LiveTutorRepositoryImpl.parseSession({'x': 1}),
      throwsA(isA<Failure>()),
    );
  });

  test(
    'starts the page only after both the session and the page are ready',
    () async {
      final c = make();
      await c.start();
      expect(c.state.phase, LivePhase.connecting);
      expect(sent, isEmpty);
      await page(c, {'type': 'ready'});
      expect(sent.single['type'], 'start');
      expect((sent.single['session'] as Map)['sessionId'], 's1');
      await c.close();
    },
  );

  test('the page address is known before the session exists (page loads in parallel)', () async {
    final slow = _SlowRepo();
    final c = LiveTutorCubit(
      target: const LiveTutorTarget.lesson('l1', Duration(minutes: 4)),
      repository: slow,
      requestMicrophone: () async => true,
      pageUrl: Uri.parse('https://api.example.test/api/v1/tutor/live-client'),
    );
    final started = c.start();
    await Future<void>.delayed(Duration.zero);
    expect(c.state.phase, LivePhase.connecting);
    expect(c.state.session, isNull);
    expect(c.state.pageUrl?.host, 'api.example.test');
    slow.release.complete();
    await started;
    expect(c.state.session?.id, 's1');
    // The app's own address wins over the session's.
    expect(c.state.pageUrl?.host, 'api.example.test');
    await c.close();
  });

  test('without its own page address it uses the session clientUrl', () async {
    final c = make();
    await c.start();
    expect(c.state.pageUrl?.path, '/api/v1/tutor/live-client');
    await c.close();
  });

  test('audio is routed before the call starts without waiting for a headset; route changes follow', () async {
    final audio = _FakeAudio();
    final c = LiveTutorCubit(
      target: const LiveTutorTarget.lesson('l1', Duration(minutes: 4)),
      repository: repo,
      requestMicrophone: () async => true,
      audioRoute: audio,
    );
    c.attachPage((m) async => sent.add(m));
    await c.start();
    expect(audio.started, isTrue);
    await page(c, {'type': 'ready'});
    // Route (mic settings) and media volume first, then start: nothing waits for the headset.
    expect(sent.map((m) => m['type']).toList(), ['route', 'volume', 'start']);
    expect(sent.first['route'], 'bluetooth');
    expect(sent[1]['v'], 0.4);
    // The headset is removed mid-session: the page hears about it.
    audio.onRoute!('speaker');
    await Future<void>.delayed(Duration.zero);
    expect(sent.last, {'type': 'route', 'route': 'speaker'});
    await c.close();
    expect(audio.stopped, isTrue);
  });

  test('fails without the microphone and never creates a session', () async {
    final c = make(mic: false);
    await c.start();
    expect(c.state.phase, LivePhase.failed);
    expect(c.state.failure?.code, LiveTutorCubit.micDeniedCode);
    expect(c.state.session, isNull);
    await c.close();
  });

  test('shows the backend failure (e.g. daily voice limit)', () async {
    repo.startFailure = const Failure(
      code: 'VOICE_LIMIT_REACHED',
      message: 'Used today',
      statusCode: 429,
    );
    final c = make();
    await c.start();
    expect(c.state.phase, LivePhase.failed);
    expect(c.state.failure?.message, 'Used today');
    await c.close();
  });

  test(
    'every transcript is safety-checked; a redirect is sent to the page',
    () async {
      final c = make();
      await c.start();
      await page(c, {'type': 'ready'});
      await page(c, {'type': 'state', 'state': 'listening'});
      await page(c, {
        'type': 'transcript',
        'role': 'student',
        'text': 'Why equal?',
      });
      expect(repo.checked, ['S:Why equal?']);
      expect(sent.where((m) => m['type'] == 'verdict'), isEmpty);

      repo.verdict = const TurnVerdict(
        action: SafetyAction.redirect,
        category: 'PERSONAL_INFO',
        message: "Please don't share personal details.",
      );
      await page(c, {
        'type': 'transcript',
        'role': 'student',
        'text': 'my number',
      });
      final verdict = sent.lastWhere((m) => m['type'] == 'verdict');
      expect(verdict['action'], 'REDIRECT');
      expect(c.state.notice, contains('personal details'));
      await c.close();
    },
  );

  test('typed doubts are checked BEFORE they reach the tutor', () async {
    final c = make();
    await c.start();
    await page(c, {'type': 'ready'});
    await page(c, {'type': 'state', 'state': 'listening'});
    repo.verdict = const TurnVerdict(
      action: SafetyAction.end,
      message: 'Talk to a parent.',
    );
    await c.sendText('something unsafe');
    expect(sent.where((m) => m['type'] == 'sendText'), isEmpty);
    expect(sent.last['action'], 'END');

    repo.verdict = TurnVerdict.ok;
    await c.sendText('What is the normal?');
    expect(sent.last, {'type': 'sendText', 'text': 'What is the normal?'});
    await c.close();
  });

  test('answers lookup_textbook from the backend', () async {
    final c = make();
    await c.start();
    await page(c, {'type': 'ready'});
    await page(c, {
      'type': 'tool',
      'callId': 'call_1',
      'name': 'lookup_textbook',
      'args': {'query': 'plane mirror'},
    });
    expect(repo.lookups, ['plane mirror']);
    expect(sent.last['type'], 'toolResult');
    expect(sent.last['callId'], 'call_1');
    await c.close();
  });

  test(
    '"Report a reply" sends only the reason for the current session',
    () async {
      final c = make();
      expect(
        await c.reportReply(TutorReportReason.wrong),
        isFalse,
      ); // no session yet
      await c.start();
      expect(await c.reportReply(TutorReportReason.unsafe), isTrue);
      expect(repo.reports, ['${c.state.session!.id}:UNSAFE']);

      repo.reportFailure = const Failure.unknown('offline');
      expect(await c.reportReply(TutorReportReason.other), isFalse);
      await c.close();
    },
  );

  test('ending reports usage once and returns the server voice time', () async {
    final c = make();
    await c.start();
    await page(c, {'type': 'ready'});
    await page(c, {'type': 'connected'});
    await page(c, {'type': 'transcript', 'role': 'student', 'text': 'Why?'});
    await page(c, {
      'type': 'ended',
      'reason': 'resume',
      'usage': {'audioInputTokens': 120, 'audioOutputTokens': 300},
    });
    await Future<void>.delayed(Duration.zero);
    expect(c.state.phase, LivePhase.ended);
    expect(c.state.outcome?.voiceLeftToday, const Duration(minutes: 25));
    expect(c.state.outcome?.doubtsAsked, 1);
    expect(repo.endedWith?.audioOutputTokens, 300);
    await c.close();
    expect(repo.ends, 1);
  });

  group('avatar status', () {
    Future<LiveTutorCubit> started() async {
      final c = make();
      await c.start();
      await page(c, {'type': 'ready'});
      return c;
    }

    test('stays loading (shimmer) until the page reports the face', () async {
      final c = await started();
      expect(c.state.avatar, AvatarStatus.loading);
      await page(c, {'type': 'avatar', 'status': 'ok'});
      expect(c.state.avatar, AvatarStatus.live);
      // A mid-session Simli error keeps the face that is showing.
      await page(c, {'type': 'avatar', 'status': 'error'});
      expect(c.state.avatar, AvatarStatus.live);
      await c.close();
    });

    test(
      'Rive mode: the robot is shown and its mouth follows the voice',
      () async {
        final c = await started();
        await page(c, {'type': 'avatar', 'status': 'character'});
        expect(c.state.avatar, AvatarStatus.character);
        await page(c, {'type': 'level', 'v': 0.62});
        expect(c.mouthLevel.value, 0.62);
        await page(c, {'type': 'level', 'v': 7}); // out of range is clamped
        expect(c.mouthLevel.value, 1.0);
        await c.close();
      },
    );

    test(
      'falls back to the circle when Simli fails or is not configured',
      () async {
        for (final status in ['failed', 'none']) {
          final c = await started();
          await page(c, {'type': 'avatar', 'status': status});
          expect(c.state.avatar, AvatarStatus.fallback, reason: status);
          await c.close();
        }
      },
    );
  });

  group('lesson integration', () {
    LessonCubit lesson({required bool live}) => LessonCubit(
      lessonId: DemoLessons.reflectionId,
      lessons: MockLessonRepository(latency: Duration.zero),
      doubts: MockDoubtRepository(latency: Duration.zero),
      tick: const Duration(hours: 1),
      liveTutor: live,
    );

    test('voice doubts open the live tutor; finishing updates voice time and resumes', () async {
      final c = lesson(live: true);
      await c.load();
      c.openAsk();
      expect(c.state.panel, LessonPanel.live);
      expect(c.state.playing, isFalse);

      c.finishLive(
        const LiveTutorOutcome(
          voiceUsed: Duration(seconds: 20),
          voiceLeftToday: Duration(seconds: 30),
          doubtsAsked: 1,
          resume: true,
        ),
      );
      expect(c.state.panel, LessonPanel.none);
      expect(c.state.voiceLeft, const Duration(seconds: 30));
      expect(c.state.doubtsAsked, 1);
      expect(c.state.playing, isTrue);
      await c.close();
    });

    test('typed doubts and mock mode keep the ask sheet', () async {
      final c = lesson(live: true);
      await c.load();
      c.openAsk(mode: DoubtInputMode.typed);
      expect(c.state.panel, LessonPanel.ask);
      await c.close();

      final mock = lesson(live: false);
      await mock.load();
      mock.openAsk();
      expect(mock.state.panel, LessonPanel.ask);
      await mock.close();
    });

    test('a failed live session falls back to typing', () async {
      final c = lesson(live: true);
      await c.load();
      c.openAsk();
      c.typeInsteadOfLive();
      expect(c.state.panel, LessonPanel.ask);
      await c.close();
    });
  });
}
