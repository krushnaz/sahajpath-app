import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/tutor_chat/data/repositories/mock_tutor_chat_repository.dart';
import 'package:sahajpath_app/features/tutor_chat/domain/entities/chat.dart';
import 'package:sahajpath_app/features/tutor_chat/domain/repositories/tutor_chat_repository.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/bloc/tutor_chat_cubit.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/tutor_chat_strings.dart';

class _Repo extends Mock implements TutorChatRepository {}

void main() {
  setUpAll(() => registerFallbackValue(MockTutorChatRepository.fractions));
  final now = DateTime(2026, 11, 23, 18, 30);
  MockTutorChatRepository repo() =>
      MockTutorChatRepository(latency: Duration.zero, now: () => now);

  test('loads the designed fractions conversation', () async {
    final c = TutorChatCubit(repo(), now: () => now);
    await c.load();
    expect(c.state.status, LoadStatus.success);
    expect(c.state.topic, MockTutorChatRepository.fractions);
    expect(c.state.messages, hasLength(2));
    expect(c.state.messages.last.citation, isNotNull);
    expect(c.state.suggestions, contains('Explain in Hindi'));
    await c.close();
  });

  test('send appends the child message, then the reply', () async {
    final c = TutorChatCubit(repo(), now: () => now);
    await c.load();
    final pending = c.send('Give me a similar one');
    expect(c.state.sending, isTrue);
    expect(c.state.messages.last.fromChild, isTrue);
    expect(c.state.suggestions, isEmpty);
    await pending;
    expect(c.state.sending, isFalse);
    expect(c.state.messages, hasLength(4));
    expect(c.state.messages.last.author, ChatAuthor.tutor);
    await c.close();
  });

  test('blank messages are ignored', () async {
    final c = TutorChatCubit(repo(), now: () => now);
    await c.load();
    await c.send('   ');
    expect(c.state.messages, hasLength(2));
    await c.close();
  });

  test('a failed send keeps the message and reports the failure', () async {
    final r = _Repo();
    when(() => r.loadThread(topic: any(named: 'topic'))).thenAnswer(
      (_) async => const ChatThread(
        topic: MockTutorChatRepository.fractions,
        messages: [],
        suggestions: [],
      ),
    );
    when(
      () => r.send(
        topic: any(named: 'topic'),
        text: any(named: 'text'),
      ),
    ).thenThrow(const Failure.network());
    final c = TutorChatCubit(r, now: () => now);
    await c.load();
    await c.send('Hi');
    expect(c.state.messages, hasLength(1));
    expect(c.state.sending, isFalse);
    expect(c.state.actionFailure, const Failure.network());
    await c.close();
  });

  test('changing topic loads that topic', () async {
    final c = TutorChatCubit(repo(), now: () => now);
    await c.load();
    await c.changeTopic(MockTutorChatRepository.reflection);
    expect(c.state.topic, MockTutorChatRepository.reflection);
    expect(c.state.messages, hasLength(1));
    await c.close();
  });

  test('doubt history and day labels', () async {
    final c = DoubtHistoryCubit(repo());
    await c.load();
    final h = c.state.data!;
    expect(h.totalThisMonth, 14);
    expect(h.recent, hasLength(5));
    expect(TutorChatStrings.dayLabel(h.recent.first.askedAt, now), 'Today');
    expect(TutorChatStrings.dayLabel(h.recent.last.askedAt, now), 'Yesterday');
    expect(
      TutorChatStrings.source(h.recent.first),
      'Science · in video at 04:12',
    );
    await c.close();
  });
}
