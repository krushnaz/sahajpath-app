import 'package:intl/intl.dart';
import 'package:sahajpath_app/features/tutor_chat/domain/entities/chat.dart';

/// English copy for tutor chat and doubt history, verbatim from the approved design.
abstract final class TutorChatStrings {
  static const yourTutor = 'Your tutor';
  static const fromTextbooks = 'Answers from your textbooks';
  static const changeTopic = 'Change topic';
  static const chooseTopic = 'Choose a topic';
  static const askHint = 'Ask a doubt…';
  static const listeningHint = 'Listening…';
  static const send = 'Send';
  static const voice = 'Ask by voice';
  static const more = 'More';
  static const myDoubts = 'My doubts';
  static const typing = 'Your tutor is typing';
  static const noChapters = 'No chapters are ready for the tutor yet.';

  static String topicLabel(ChatTopic t) => '${t.subject} · ${t.topic}';

  // My doubts.
  static String monthSummary(int total, bool allAnswered) =>
      '$total asked this month${allAnswered ? ' · all answered' : ''}';
  static String all(int n) => 'All $n';
  static String subjectFilter(String subject, int n) => '$subject $n';
  static const today = 'Today';
  static const yesterday = 'Yesterday';
  static const noDoubts = 'No doubts here yet';
  static const noDoubtsBody =
      'Doubts you ask in videos, practice or chat show up here.';

  static String source(DoubtHistoryItem d) => switch (d.source) {
    DoubtSource.video =>
      '${d.subject} · in video at ${_clock(d.videoPosition ?? Duration.zero)}',
    DoubtSource.tutor => '${d.subject} · asked the tutor',
    DoubtSource.practice => '${d.subject} · during practice',
  };

  /// "Today, 6:10 PM" / "Yesterday, 6:10 PM" / "21 Nov, 6:10 PM".
  static String dayTime(DateTime at, DateTime now) =>
      '${dayLabel(at, now)}, ${DateFormat('h:mm a').format(at)}';

  static String dayLabel(DateTime at, DateTime now) {
    final day = DateTime(at.year, at.month, at.day);
    final today = DateTime(now.year, now.month, now.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return TutorChatStrings.today;
    if (diff == 1) return yesterday;
    return _date(at);
  }

  static String _date(DateTime d) => DateFormat('d MMM').format(d);

  static String _clock(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';
}
