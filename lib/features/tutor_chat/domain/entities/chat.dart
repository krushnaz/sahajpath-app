import 'package:equatable/equatable.dart';

/// Subject + topic the chat is scoped to ("Maths · Fractions"). The tutor answers only from
/// the active child's textbook for this subject.
class ChatTopic extends Equatable {
  const ChatTopic({
    required this.id,
    required this.subject,
    required this.topic,
  });

  final String id;
  final String subject;
  final String topic;

  @override
  List<Object?> get props => [id, subject, topic];
}

enum ChatAuthor { child, tutor }

class ChatMessage extends Equatable {
  const ChatMessage({
    required this.id,
    required this.author,
    required this.sentAt,
    this.text,
    this.board = const [],
    this.citation,
  });

  final String id;
  final ChatAuthor author;
  final DateTime sentAt;
  final String? text;

  /// Blackboard working shown under the tutor's text (may be empty).
  final List<ChatBoardLine> board;

  /// Server-verified textbook source; never built on the client.
  final ChatCitation? citation;

  bool get fromChild => author == ChatAuthor.child;

  @override
  List<Object?> get props => [id, author, sentAt, text, board, citation];
}

/// One chalk line: plain spans and highlighted (yellow) spans.
class ChatBoardLine extends Equatable {
  const ChatBoardLine(this.spans, {this.large = false});

  final List<ChatBoardSpan> spans;
  final bool large;

  @override
  List<Object?> get props => [spans, large];
}

class ChatBoardSpan extends Equatable {
  const ChatBoardSpan(this.text, {this.highlight = false});

  final String text;
  final bool highlight;

  @override
  List<Object?> get props => [text, highlight];
}

class ChatCitation extends Equatable {
  const ChatCitation(this.label);

  final String label;

  @override
  List<Object?> get props => [label];
}

/// A conversation with its follow-up suggestions.
class ChatThread extends Equatable {
  const ChatThread({
    required this.topic,
    required this.messages,
    required this.suggestions,
  });

  final ChatTopic topic;
  final List<ChatMessage> messages;
  final List<String> suggestions;

  @override
  List<Object?> get props => [topic, messages, suggestions];
}

/// The tutor's reply to one message.
class TutorReply extends Equatable {
  const TutorReply({required this.messages, required this.suggestions});

  final List<ChatMessage> messages;
  final List<String> suggestions;

  @override
  List<Object?> get props => [messages, suggestions];
}

/// Where a past doubt was asked.
enum DoubtSource { video, tutor, practice }

class DoubtHistoryItem extends Equatable {
  const DoubtHistoryItem({
    required this.id,
    required this.question,
    required this.subject,
    required this.source,
    required this.askedAt,
    this.videoPosition,
  });

  final String id;
  final String question;
  final String subject;
  final DoubtSource source;
  final DateTime askedAt;

  /// For doubts asked in a video.
  final Duration? videoPosition;

  @override
  List<Object?> get props => [
    id,
    question,
    subject,
    source,
    askedAt,
    videoPosition,
  ];
}

/// "My doubts": this month's totals (from the server) and the recent doubts.
class DoubtHistory extends Equatable {
  const DoubtHistory({
    required this.totalThisMonth,
    required this.allAnswered,
    required this.subjectCounts,
    required this.recent,
  });

  final int totalThisMonth;
  final bool allAnswered;

  /// Ordered subject → count for the filter chips.
  final Map<String, int> subjectCounts;
  final List<DoubtHistoryItem> recent;

  @override
  List<Object?> get props => [
    totalThisMonth,
    allAnswered,
    subjectCounts,
    recent,
  ];
}
