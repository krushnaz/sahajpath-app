import 'package:sahajpath_app/features/tutor_chat/domain/entities/chat.dart';
import 'package:sahajpath_app/features/tutor_chat/domain/repositories/tutor_chat_repository.dart';

/// In-memory [TutorChatRepository] with the conversation from the approved design.
/// Replies are canned demo text standing in for the backend tutor.
class MockTutorChatRepository implements TutorChatRepository {
  MockTutorChatRepository({
    this.latency = const Duration(milliseconds: 500),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final Duration latency;
  final DateTime Function() _now;
  var _nextId = 100;

  static const fractions = ChatTopic(
    id: 'maths-fractions',
    subject: 'Maths',
    topic: 'Fractions',
  );
  static const reflection = ChatTopic(
    id: 'science-reflection',
    subject: 'Science',
    topic: 'Light & reflection',
  );
  static const hindiGrammar = ChatTopic(
    id: 'hindi-vyakaran',
    subject: 'Hindi',
    topic: 'Vyakaran',
  );

  DateTime _today(int hour, int minute) {
    final n = _now();
    return DateTime(n.year, n.month, n.day, hour, minute);
  }

  @override
  Future<ChatThread> loadThread({ChatTopic? topic}) async {
    await Future<void>.delayed(latency);
    final t = topic ?? fractions;
    if (t != fractions) {
      return ChatThread(
        topic: t,
        messages: [
          ChatMessage(
            id: 'greet-${t.id}',
            author: ChatAuthor.tutor,
            sentAt: _now(),
            text:
                'Ask me anything about ${t.topic} from your ${t.subject} book.',
          ),
        ],
        suggestions: const [],
      );
    }
    final at = _today(18, 10);
    return ChatThread(
      topic: fractions,
      messages: [
        ChatMessage(
          id: 'm1',
          author: ChatAuthor.child,
          sentAt: at,
          text: 'How do I write 3/12 in simplest form?',
        ),
        ChatMessage(
          id: 'm2',
          author: ChatAuthor.tutor,
          sentAt: at,
          text: 'Divide the top and bottom by the same number — the biggest one that fits both.',
          board: const [
            ChatBoardLine([ChatBoardSpan('3 ÷ 3 = 1,     12 ÷ 3 = 4')]),
            ChatBoardLine([
              ChatBoardSpan('so  3/12 = 1/'),
              ChatBoardSpan('4', highlight: true),
              ChatBoardSpan('  ✓'),
            ], large: true),
          ],
          citation: const ChatCitation('Maths textbook · Ch 7, page 112'),
        ),
      ],
      suggestions: const [
        'Give me a similar one',
        'Explain in Hindi',
        'Got it 👍',
      ],
    );
  }

  @override
  Future<List<ChatTopic>> topics() async {
    await Future<void>.delayed(latency);
    return const [fractions, reflection, hindiGrammar];
  }

  @override
  Future<TutorReply> send({
    required ChatTopic topic,
    required String text,
  }) async {
    await Future<void>.delayed(latency);
    ChatMessage tutor(String reply, {List<ChatBoardLine> board = const []}) =>
        ChatMessage(
          id: 'r${_nextId++}',
          author: ChatAuthor.tutor,
          sentAt: _now(),
          text: reply,
          board: board,
        );
    final normalised = text.toLowerCase();
    if (normalised.contains('similar')) {
      return TutorReply(
        messages: [
          tutor(
            'Your turn! Write 4/16 in simplest form. Which number fits both 4 and 16?',
          ),
        ],
        suggestions: const ['Give me a hint', 'Show the answer'],
      );
    }
    if (normalised.contains('hindi')) {
      return TutorReply(
        messages: [
          tutor(
            'ऊपर और नीचे की संख्या को एक ही सबसे बड़ी संख्या से भाग दो। 3/12 = 1/4',
          ),
        ],
        suggestions: const ['Give me a similar one', 'Got it 👍'],
      );
    }
    if (normalised.startsWith('got it')) {
      return TutorReply(
        messages: [tutor('Shabash! 🎉 Ask me again any time you are stuck.')],
        suggestions: const ['Give me a similar one'],
      );
    }
    return TutorReply(
      messages: [
        tutor(
          'Good question! Let’s work it out together, step by step. (Demo reply — the live tutor answers from your textbook once connected.)',
        ),
      ],
      suggestions: const ['Explain in Hindi', 'Got it 👍'],
    );
  }

  @override
  Future<DoubtHistory> doubtHistory() async {
    await Future<void>.delayed(latency);
    final today = _now();
    final yesterday = today.subtract(const Duration(days: 1));
    DateTime on(DateTime day, int h, int m) =>
        DateTime(day.year, day.month, day.day, h, m);
    return DoubtHistory(
      totalThisMonth: 14,
      allAnswered: true,
      subjectCounts: const {'Science': 8, 'Maths': 5, 'Hindi': 1},
      recent: [
        DoubtHistoryItem(
          id: 'd1',
          question: 'Why are both angles always equal?',
          subject: 'Science',
          source: DoubtSource.video,
          askedAt: on(today, 18, 40),
          videoPosition: const Duration(minutes: 4, seconds: 12),
        ),
        DoubtHistoryItem(
          id: 'd2',
          question: 'How do I write 3/12 in simplest form?',
          subject: 'Maths',
          source: DoubtSource.tutor,
          askedAt: on(today, 18, 10),
        ),
        DoubtHistoryItem(
          id: 'd3',
          question: 'What is a shadow made of?',
          subject: 'Science',
          source: DoubtSource.video,
          askedAt: on(yesterday, 19, 5),
          videoPosition: const Duration(minutes: 2, seconds: 30),
        ),
        DoubtHistoryItem(
          id: 'd4',
          question: 'When is ‘ki’ used instead of ‘kee’?',
          subject: 'Hindi',
          source: DoubtSource.tutor,
          askedAt: on(yesterday, 18, 20),
        ),
        DoubtHistoryItem(
          id: 'd5',
          question: 'Why do we need a decimal point?',
          subject: 'Maths',
          source: DoubtSource.practice,
          askedAt: on(yesterday, 17, 45),
        ),
      ],
    );
  }
}
