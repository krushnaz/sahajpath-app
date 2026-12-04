import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/ai_tutor/data/live_tutor_repository_impl.dart';
import 'package:sahajpath_app/features/ai_tutor/domain/live_tutor.dart';
import 'package:sahajpath_app/features/ai_tutor/presentation/live_tutor_cubit.dart';
import 'package:sahajpath_app/features/digital_blackboard/data/repositories/board_session_repository_impl.dart';
import 'package:sahajpath_app/features/digital_blackboard/data/repositories/mock_board_session_repository.dart';
import 'package:sahajpath_app/features/digital_blackboard/presentation/board_strings.dart';
import 'package:sahajpath_app/features/digital_blackboard/presentation/pages/board_replay_page.dart';

import '../support/fake_http.dart';

/// Full Step 4 digital blackboard in the app (docs/API_DOCUMENTATION.md, "Full Step 4").
void main() {
  ApiClient client(FakeHttpAdapter adapter) => ApiClient(
    baseUrl: 'http://test/api/v1',
    dio: Dio()..httpClientAdapter = adapter,
    readToken: () async => 't',
    onUnauthorized: () {},
  );

  const live = '/students/s1/tutor/live-sessions';

  Map<String, dynamic> session({bool board = true}) => {
    'sessionId': 'ls1',
    'clientUrl': 'http://test/api/v1/tutor/live-client',
    'maxDurationSec': 600,
    'voiceSecondsLeftToday': 1800,
    'realtime': {'clientSecret': 'ek_x'},
    'board': board,
  };

  final step = {
    'index': 0,
    'role': 'tutor',
    'kind': 'EQUATION',
    'text': '3/4 + 1/4 = 1',
    'diagram': null,
    'at': '2026-12-04T10:00:00.000Z',
  };

  Object? bodyOf(RequestOptions r) =>
      r.data is String ? jsonDecode(r.data as String) : r.data;

  group('live session start', () {
    test('asks for the board and reads the echo', () async {
      final adapter = FakeHttpAdapter({
        'POST $live': (_) => (status: 201, body: session()),
      });
      final repo = LiveTutorRepositoryImpl(client(adapter), () => 's1');
      final s = await repo.start(
        const LiveTutorTarget.lesson('l1', Duration(seconds: 30)),
      );
      expect(s.board, isTrue);
      expect(bodyOf(adapter.requests.single), {
        'lessonId': 'l1',
        'positionSec': 30,
        'board': true,
      });
      expect(
        LiveTutorRepositoryImpl.parseSession(session(board: false)).board,
        isFalse,
      );
      final older = session()..remove('board');
      expect(LiveTutorRepositoryImpl.parseSession(older).board, isFalse);
    });
  });

  group('board parsing', () {
    test('write result keeps steps as sent and reads rejected/full', () {
      final w = LiveTutorRepositoryImpl.parseBoardWrite({
        'steps': [step, 'junk'],
        'rejected': [
          {'index': 1, 'reason': 'TOO_LONG'},
        ],
        'boardFull': true,
      });
      expect(w.steps, [step]);
      expect(w.boardFull, isTrue);
      expect(w.toToolOutput(), {
        'written': 1,
        'rejected': [
          {'index': 1, 'reason': 'TOO_LONG'},
        ],
        'boardFull': true,
      });
      final empty = LiveTutorRepositoryImpl.parseBoardWrite({});
      expect(empty.steps, isEmpty);
      expect(empty.boardFull, isFalse);
      expect(
        () => LiveTutorRepositoryImpl.parseBoardWrite('x'),
        throwsA(isA<Failure>()),
      );
    });

    test('answer result passes the verdict through', () {
      final a = LiveTutorRepositoryImpl.parseBoardAnswer({
        'verdict': {'action': 'REDIRECT', 'message': 'Let us get back.'},
        'step': null,
      });
      expect(a.verdict['action'], 'REDIRECT');
      expect(a.step, isNull);
      expect(LiveTutorRepositoryImpl.parseBoardAnswer({'step': step}).verdict, {
        'action': 'CONTINUE',
      });
    });

    test('board sessions list and detail', () {
      final list = BoardSessionRepositoryImpl.parseList({
        'items': [
          {
            'sessionId': 'ls1',
            'chapterName': 'Fractions',
            'subjectName': 'Maths',
            'stepCount': 3,
            'preview': '3/4 + 1/4 = 1',
            'createdAt': '2026-12-04T10:00:00.000Z',
          },
          {'sessionId': 'ls2', 'chapterName': '  '},
        ],
      });
      expect(list, hasLength(2));
      expect(list.first.chapterName, 'Fractions');
      expect(list.first.stepCount, 3);
      expect(list.first.createdAt, DateTime.utc(2026, 12, 4, 10));
      expect(list.last.chapterName, isNull);
      expect(list.last.stepCount, 0);
      expect(BoardSessionRepositoryImpl.parseList({}), isEmpty);
      expect(
        () => BoardSessionRepositoryImpl.parseList({
          'items': [
            {'chapterName': 'x'},
          ],
        }),
        throwsA(isA<Failure>()),
      );

      final detail = BoardSessionRepositoryImpl.parseDetail({
        'sessionId': 'ls1',
        'stepCount': 1,
        'steps': [step, 4],
      });
      expect(detail.summary.sessionId, 'ls1');
      expect(detail.steps, [step]);
      expect(boardReplayMessage(detail), {
        'type': 'replay',
        'steps': [step],
        'animate': true,
      });
    });

    test('board sessions repository calls the student routes', () async {
      final adapter = FakeHttpAdapter({
        'GET /students/s1/tutor/board-sessions': (_) => (
          status: 200,
          body: {
            'items': [
              {'sessionId': 'ls1', 'stepCount': 2},
            ],
          },
        ),
        'GET /students/s1/tutor/board-sessions/ls1': (_) => (
          status: 200,
          body: {
            'sessionId': 'ls1',
            'stepCount': 1,
            'steps': [step],
          },
        ),
        'GET /students/s1/tutor/board-sessions/other': (_) =>
            (status: 404, body: {'message': 'Not found'}),
      });
      final repo = BoardSessionRepositoryImpl(client(adapter));
      expect((await repo.list('s1')).single.sessionId, 'ls1');
      expect((await repo.detail('s1', 'ls1')).steps, [step]);
      await expectLater(repo.detail('s1', 'other'), throwsA(isA<Failure>()));
    });

    test('mock mode has no boards', () async {
      expect(await MockBoardSessionRepository().list('s1'), isEmpty);
      expect(Routes.boardReplay('a b'), '/me/boards/a%20b');
      expect(
        Routes.matchesPrefix(Routes.myBoards, Routes.childAppPrefixes),
        isTrue,
      );
    });
  });

  group('bridge', () {
    late FakeHttpAdapter adapter;
    late List<Map<String, dynamic>> sent;
    late LiveTutorCubit cubit;
    var boardStatus = 200;
    var answerStatus = 200;
    Map<String, dynamic> answerBody = {};

    setUp(() async {
      sent = [];
      boardStatus = 200;
      answerStatus = 200;
      answerBody = {
        'verdict': {'action': 'CONTINUE'},
        'step': {...step, 'role': 'student', 'text': '1'},
      };
      adapter = FakeHttpAdapter({
        'POST $live': (_) => (status: 201, body: session()),
        'POST $live/ls1/board': (_) => (
          status: boardStatus,
          body: boardStatus == 200
              ? {
                  'steps': [step],
                  'rejected': <Object>[],
                  'boardFull': false,
                }
              : {'message': 'Session ended'},
        ),
        'POST $live/ls1/board/answer': (_) => (
          status: answerStatus,
          body: answerStatus == 200 ? answerBody : {'message': 'oops'},
        ),
        'POST $live/ls1/end': (_) =>
            (status: 200, body: {'voiceSecondsLeftToday': 100}),
      });
      cubit = LiveTutorCubit(
        target: const LiveTutorTarget.lesson('l1', Duration.zero),
        repository: LiveTutorRepositoryImpl(client(adapter), () => 's1'),
        requestMicrophone: () async => true,
      );
      cubit.attachPage((m) async => sent.add(m));
      await cubit.start();
      await cubit.onPageMessage(jsonEncode({'type': 'ready'}));
    });

    tearDown(() => cubit.close());

    Future<void> page(Map<String, dynamic> msg) =>
        cubit.onPageMessage(jsonEncode(msg));

    test('start hands the board labels to the page', () {
      final start = sent.singleWhere((m) => m['type'] == 'start');
      final s = start['session'] as Map;
      expect(s['board'], isTrue);
      expect(s['boardLabels'], BoardStrings.liveLabels);
    });

    test(
      'write_on_board → backend → toolResult with the validated board',
      () async {
        final steps = [
          {'kind': 'EQUATION', 'text': '3/4 + 1/4 = 1'},
        ];
        await page({
          'type': 'tool',
          'callId': 'c1',
          'name': 'write_on_board',
          'args': {'steps': steps},
        });
        final call = adapter.requests.last;
        expect(call.path, '$live/ls1/board');
        expect(bodyOf(call), {'steps': steps});
        expect(sent.last, {
          'type': 'toolResult',
          'callId': 'c1',
          'output': {'written': 1, 'rejected': <Object>[], 'boardFull': false},
          'board': [step],
        });
      },
    );

    test('write_on_board error → error output and no board', () async {
      boardStatus = 409;
      await page({
        'type': 'tool',
        'callId': 'c2',
        'name': 'write_on_board',
        'args': {'steps': <Object>[]},
      });
      expect(sent.last, {
        'type': 'toolResult',
        'callId': 'c2',
        'output': {'error': 'board unavailable'},
      });
    });

    test('unknown tools still get an answer', () async {
      await page({
        'type': 'tool',
        'callId': 'c3',
        'name': 'draw_cat',
        'args': {},
      });
      expect(sent.last['type'], 'toolResult');
      expect(sent.last['callId'], 'c3');
      expect((sent.last['output'] as Map)['error'], isNotNull);
      expect(sent.last.containsKey('board'), isFalse);
    });

    test('boardAnswer → backend → boardAnswerResult', () async {
      await page({'type': 'boardAnswer', 'text': '  1  '});
      final call = adapter.requests.last;
      expect(call.path, '$live/ls1/board/answer');
      expect(bodyOf(call), {'text': '1'});
      expect(sent.last['type'], 'boardAnswerResult');
      expect(sent.last['verdict'], {'action': 'CONTINUE'});
      expect((sent.last['step'] as Map)['text'], '1');
      expect(
        cubit.state.lines.last,
        const LiveLine(fromStudent: true, text: '1'),
      );
    });

    test(
      'flagged boardAnswer passes the verdict and shows the notice',
      () async {
        answerBody = {
          'verdict': {
            'action': 'REDIRECT',
            'category': 'OFF_TOPIC',
            'message': 'Let us get back to fractions.',
          },
          'step': null,
        };
        await page({'type': 'boardAnswer', 'text': 'something else'});
        expect(sent.last['step'], isNull);
        expect((sent.last['verdict'] as Map)['action'], 'REDIRECT');
        expect(cubit.state.notice, 'Let us get back to fractions.');
        expect(cubit.state.lines, isEmpty);
      },
    );

    test(
      'boardAnswer HTTP error → CONTINUE with no step (page keeps the text)',
      () async {
        answerStatus = 500;
        await page({'type': 'boardAnswer', 'text': '1'});
        expect(sent.last, {
          'type': 'boardAnswerResult',
          'step': null,
          'verdict': {'action': 'CONTINUE'},
        });
      },
    );

    test('boardLayout sets the board share of the page', () async {
      expect(cubit.state.boardFraction, isNull);
      await page({'type': 'boardLayout', 'boardFraction': 'x'});
      expect(cubit.state.boardFraction, isNull);
      await page({'type': 'boardLayout', 'boardFraction': 0.45});
      expect(cubit.state.boardFraction, 0.45);
    });
  });
}
