import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/network/json_reader.dart';
import 'package:sahajpath_app/features/tutor_chat/domain/entities/chat.dart';
import 'package:sahajpath_app/features/tutor_chat/domain/repositories/tutor_chat_repository.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/tutor_chat_strings.dart';

/// Typed tutor (TUT-01) against `/students/:id/tutor` (docs/API_DOCUMENTATION.md, "Full Step 1").
/// Mapping notes:
/// - a topic is one chapter (`id` = chapterId); only chapters with approved notes
///   (`tutorReady`) are offered, because the tutor answers only from those;
/// - `send` returns only the tutor's messages: the cubit already shows the child's message, and
///   the server's stored copy of it would appear twice;
/// - limits and grounding errors (`CHAT_LIMIT_REACHED`, `NO_APPROVED_SOURCE`,
///   `TUTOR_UNAVAILABLE`) arrive as [Failure]s carrying the server's message;
/// - the citation text comes from the server only (chapter/topic, never a page).
class TutorChatRepositoryImpl implements TutorChatRepository {
  TutorChatRepositoryImpl(this._api, this._studentId);

  final ApiClient _api;
  final String? Function() _studentId;

  static const noTopic = Failure(
    code: 'NO_TOPIC',
    message: TutorChatStrings.noChapters,
  );

  String get _base {
    final id = _studentId();
    if (id == null) {
      throw const Failure(code: 'NOT_FOUND', message: 'No child is selected.');
    }
    return '/students/${Uri.encodeComponent(id)}/tutor';
  }

  @override
  Future<ChatThread> loadThread({ChatTopic? topic}) async => parseThread(
    await _api.get(
      '$_base/chat',
      query: topic == null ? null : {'chapterId': topic.id},
    ),
  );

  @override
  Future<List<ChatTopic>> topics() async =>
      parseTopics(await _api.get('$_base/chat/topics'));

  @override
  Future<TutorReply> send({
    required ChatTopic topic,
    required String text,
  }) async => parseReply(
    await _api.post('$_base/chat', body: {'chapterId': topic.id, 'text': text}),
  );

  @override
  Future<DoubtHistory> doubtHistory() async =>
      parseDoubts(await _api.get('$_base/doubts'));

  /// Maps `GET /chat/topics` (public for unit tests).
  static List<ChatTopic> parseTopics(Object? body) => [
    for (final t in Json.list(Json.map(body)['items'], 'topics'))
      if (Json.boolean(t, 'tutorReady')) topic(t),
  ];

  static ChatTopic topic(Map<String, dynamic> t) => ChatTopic(
    id: Json.str(t, 'chapterId'),
    subject: Json.strOrNull(t, 'subjectName') ?? '',
    topic: Json.strOrNull(t, 'chapterName') ?? '',
  );

  /// Maps `GET /chat`. No topic means the child has no chapter to talk about yet.
  static ChatThread parseThread(Object? body) {
    final data = Json.map(body, 'chat');
    final t = Json.mapOrNull(data['topic']);
    if (t == null) throw noTopic;
    return ChatThread(
      topic: topic(t),
      messages: Json.list(data['messages'], 'messages').map(message).toList(),
      suggestions: Json.strings(data['suggestions']),
    );
  }

  /// Maps `POST /chat`, keeping only the tutor's messages.
  static TutorReply parseReply(Object? body) {
    final data = Json.map(body, 'reply');
    return TutorReply(
      messages: [
        for (final m in Json.list(data['messages'], 'messages'))
          if (Json.strOrNull(m, 'role') != 'student') message(m),
      ],
      suggestions: Json.strings(data['suggestions']),
    );
  }

  static ChatMessage message(Map<String, dynamic> m) {
    final citation = Json.strOrNull(m, 'citation');
    return ChatMessage(
      id: Json.str(m, 'id'),
      author: Json.strOrNull(m, 'role') == 'student'
          ? ChatAuthor.child
          : ChatAuthor.tutor,
      sentAt: (Json.date(m, 'createdAt') ?? DateTime.now()).toLocal(),
      text: Json.strOrNull(m, 'text'),
      board: [
        for (final line in Json.list(m['board'], 'board'))
          ChatBoardLine([
            for (final s in Json.list(line['spans'], 'spans'))
              ChatBoardSpan(
                Json.strOrNull(s, 'text') ?? '',
                highlight: Json.boolean(s, 'highlight'),
              ),
          ]),
      ],
      citation: citation == null || citation.isEmpty
          ? null
          : ChatCitation(citation),
    );
  }

  /// Maps `GET /doubts` (public for unit tests). "All answered" is claimed only when every
  /// doubt counted this month is in the list and answered.
  static DoubtHistory parseDoubts(Object? body) {
    final data = Json.map(body, 'doubts');
    final total = Json.integer(data, 'totalThisMonth', 0);
    final recent = Json.list(data['recent'], 'recent');
    final counts = <String, int>{};
    for (final c in Json.list(data['subjectCounts'], 'subjectCounts')) {
      final name = Json.strOrNull(c, 'subjectName') ?? '';
      counts[name] = (counts[name] ?? 0) + Json.integer(c, 'count', 0);
    }
    return DoubtHistory(
      totalThisMonth: total,
      allAnswered:
          total > 0 &&
          recent.length >= total &&
          recent.every((d) => Json.boolean(d, 'answered')),
      subjectCounts: counts,
      recent: [
        for (final d in recent)
          if (Json.date(d, 'askedAt') case final askedAt?)
            DoubtHistoryItem(
              id: Json.str(d, 'id'),
              question: Json.strOrNull(d, 'question') ?? '',
              subject: Json.strOrNull(d, 'subjectName') ?? '',
              source: switch (Json.strOrNull(d, 'source')) {
                'VIDEO' => DoubtSource.video,
                'PRACTICE' => DoubtSource.practice,
                _ => DoubtSource.tutor,
              },
              askedAt: askedAt.toLocal(),
            ),
      ],
    );
  }
}
