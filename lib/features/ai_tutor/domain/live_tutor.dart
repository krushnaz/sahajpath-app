import 'package:equatable/equatable.dart';

/// What a live tutor conversation is about: a doubt on a paused lesson, hints while answering a
/// practice set, or a review of a submitted attempt (tests and quizzes only after submission).
class LiveTutorTarget extends Equatable {
  const LiveTutorTarget.lesson(String this.lessonId, this.position)
    : practiceSetId = null,
      questionId = null,
      attemptId = null;

  /// Hints while answering (PRACTICE sets only; the server refuses tests before submission).
  const LiveTutorTarget.practice(String this.practiceSetId, {this.questionId})
    : lessonId = null,
      position = Duration.zero,
      attemptId = null;

  /// Review of the child's submitted attempt (any set type), optionally one question.
  const LiveTutorTarget.review(
    String this.practiceSetId,
    String this.attemptId, {
    this.questionId,
  }) : lessonId = null,
       position = Duration.zero;

  final String? lessonId;
  final Duration position;
  final String? practiceSetId;
  final String? questionId;
  final String? attemptId;

  bool get isLesson => lessonId != null;

  /// Body of `POST /students/{id}/tutor/live-sessions`.
  Map<String, dynamic> toBody() => isLesson
      ? {'lessonId': lessonId, 'positionSec': position.inSeconds}
      : {
          'practiceSetId': practiceSetId,
          'questionId': ?questionId,
          'attemptId': ?attemptId,
        };

  @override
  List<Object?> get props => [
    lessonId,
    position,
    practiceSetId,
    questionId,
    attemptId,
  ];
}

/// AVATAR (Smart plan): the tutor's face on a stage. CHAT (Basic): a voice orb with the whole
/// question-and-answer transcript, one after another.
enum TutorPresentation { avatar, chat }

/// A live "Ask a doubt" conversation minted by the backend
/// (`POST /students/{id}/tutor/live-sessions`).
///
/// [raw] is the backend response, handed unchanged to the tutor page. It holds only
/// short-lived, single-session credentials (an OpenAI Realtime client secret and a Simli session
/// token); provider API keys never reach the app.
class LiveTutorSession extends Equatable {
  const LiveTutorSession({
    required this.id,
    required this.clientUrl,
    required this.maxDuration,
    required this.voiceLeftToday,
    required this.hasAvatar,
    required this.sourcePages,
    required this.raw,
    this.sourceTitles = const [],
    this.presentation = TutorPresentation.avatar,
    this.typedChat = true,
    this.planName,
    this.board = false,
  });

  /// The server enabled the digital blackboard (Step 4) for this session: the page shows the
  /// board in its bottom part and the tutor may call `write_on_board`.
  final bool board;

  final String id;

  /// Tutor page served by the backend; opened in the WebView.
  final Uri clientUrl;
  final Duration maxDuration;
  final Duration voiceLeftToday;
  final bool hasAvatar;

  /// Textbook pages the tutor was grounded with (older servers; shown as context, never as a
  /// citation).
  final List<int> sourcePages;

  /// Approved curriculum notes the tutor was given, e.g. "Topic: Reflection" (DEC-024).
  final List<String> sourceTitles;
  final Map<String, dynamic> raw;

  /// Decided by the server from the child's plan.
  final TutorPresentation presentation;

  /// The plan allows typing questions.
  final bool typedChat;
  final String? planName;

  @override
  List<Object?> get props => [
    id,
    clientUrl,
    maxDuration,
    voiceLeftToday,
    hasAvatar,
    sourcePages,
    sourceTitles,
    presentation,
    typedChat,
    planName,
    board,
  ];
}

enum SafetyAction { continueTurn, redirect, end }

/// Backend child-safety verdict for one transcript turn.
class TurnVerdict extends Equatable {
  const TurnVerdict({required this.action, this.category, this.message});

  static const ok = TurnVerdict(action: SafetyAction.continueTurn);

  final SafetyAction action;
  final String? category;

  /// Child-friendly text to say / show. Null for CONTINUE.
  final String? message;

  @override
  List<Object?> get props => [action, category, message];
}

/// Token usage summed from Realtime `response.done` events (reported for cost logging).
class LiveUsage extends Equatable {
  const LiveUsage({
    this.textInputTokens = 0,
    this.audioInputTokens = 0,
    this.cachedInputTokens = 0,
    this.textOutputTokens = 0,
    this.audioOutputTokens = 0,
  });

  factory LiveUsage.fromJson(Map<String, dynamic> json) {
    int read(String key) {
      final value = json[key];
      return value is num && value >= 0 ? value.toInt() : 0;
    }

    return LiveUsage(
      textInputTokens: read('textInputTokens'),
      audioInputTokens: read('audioInputTokens'),
      cachedInputTokens: read('cachedInputTokens'),
      textOutputTokens: read('textOutputTokens'),
      audioOutputTokens: read('audioOutputTokens'),
    );
  }

  final int textInputTokens;
  final int audioInputTokens;
  final int cachedInputTokens;
  final int textOutputTokens;
  final int audioOutputTokens;

  Map<String, dynamic> toJson() => {
    'textInputTokens': textInputTokens,
    'audioInputTokens': audioInputTokens,
    'cachedInputTokens': cachedInputTokens,
    'textOutputTokens': textOutputTokens,
    'audioOutputTokens': audioOutputTokens,
  };

  @override
  List<Object?> get props => [
    textInputTokens,
    audioInputTokens,
    cachedInputTokens,
    textOutputTokens,
    audioOutputTokens,
  ];
}

/// What happened in a finished conversation, reported back to the lesson.
class LiveTutorOutcome extends Equatable {
  const LiveTutorOutcome({
    required this.voiceUsed,
    required this.voiceLeftToday,
    required this.doubtsAsked,
    required this.resume,
  });

  final Duration voiceUsed;

  /// Null when the backend could not be reached at the end (keep the lesson's own count).
  final Duration? voiceLeftToday;
  final int doubtsAsked;

  /// The child chose "Got it! Resume video".
  final bool resume;

  @override
  List<Object?> get props => [voiceUsed, voiceLeftToday, doubtsAsked, resume];
}

/// Backend result of one `write_on_board` call. [steps] are the validated steps exactly as the
/// server returned them (`{index, role, kind, text, diagram, at}`); the tutor page draws them.
class BoardWrite extends Equatable {
  const BoardWrite({
    required this.steps,
    this.rejected = const [],
    this.boardFull = false,
  });

  final List<Map<String, dynamic>> steps;

  /// Why steps were dropped (given to the model unchanged so it can rewrite them).
  final List<Object?> rejected;

  /// The session reached its step limit; the tutor should stop writing.
  final bool boardFull;

  /// The tool output the tutor model sees.
  Map<String, dynamic> toToolOutput() => {
    'written': steps.length,
    'rejected': rejected,
    'boardFull': boardFull,
  };

  @override
  List<Object?> get props => [steps, rejected, boardFull];
}

/// Backend result of the child's typed board answer. [verdict] is the safety verdict as the
/// server sent it (`{action: CONTINUE|REDIRECT|END, category?, message?}`), handed to the page
/// unchanged; [step] is the stored answer step (null when the text was flagged).
class BoardAnswer extends Equatable {
  const BoardAnswer({required this.verdict, this.step});

  /// Sent to the page when the answer could not be checked: it keeps the text for a retry.
  static const unavailable = BoardAnswer(verdict: {'action': 'CONTINUE'});

  final Map<String, dynamic> verdict;
  final Map<String, dynamic>? step;

  @override
  List<Object?> get props => [verdict, step];
}

/// Why a child or parent flagged a tutor reply (Play AI-generated content policy).
enum TutorReportReason {
  wrong('WRONG'),
  unsafe('UNSAFE'),
  offTopic('OFF_TOPIC'),
  other('OTHER');

  const TutorReportReason(this.apiValue);

  final String apiValue;
}

/// Live tutor backend (`/students/{id}/tutor/...`). The backend authorises the child, grounds the
/// tutor in the lesson chapter's approved textbook, enforces the daily voice limit and logs cost.
abstract interface class LiveTutorRepository {
  Future<LiveTutorSession> start(LiveTutorTarget target);

  Future<TurnVerdict> checkTurn(
    String sessionId, {
    required bool fromStudent,
    required String text,
  });

  /// `lookup_textbook` tool: passages from the session's chapter, returned as the tool output.
  Future<Map<String, dynamic>> lookup(String sessionId, String query);

  /// `write_on_board` tool (Step 4): the backend validates the tutor's steps against the fixed
  /// templates and child-safety rules and stores them (`POST .../live-sessions/{id}/board`).
  Future<BoardWrite> writeBoard(String sessionId, List<Object?> steps);

  /// The child's typed board answer (`POST .../live-sessions/{id}/board/answer`).
  Future<BoardAnswer> answerBoard(String sessionId, String text);

  /// Flags a tutor reply for review (`POST .../live-sessions/{id}/reports`). Only the reason is
  /// sent; conversation text never leaves the device for this. Works during or after a session.
  Future<void> report(String sessionId, TutorReportReason reason);

  /// Ends the session; returns the voice time left today.
  Future<Duration> end(
    String sessionId, {
    required LiveUsage usage,
    required String reason,
    int? firstAudioLatencyMs,
  });
}

/// The child's subscription plan (`GET /students/{id}/plan`), assigned by the Master Admin.
/// The app only shows or hides tutor entry points with it; the server enforces every flag.
class TutorPlan extends Equatable {
  const TutorPlan({
    required this.code,
    required this.name,
    required this.liveVoiceTutor,
    required this.typedChat,
    required this.avatarTutor,
    required this.practiceTutor,
    required this.testReviewTutor,
    required this.dailyVoiceMinutes,
  });

  final String code;
  final String name;
  final bool liveVoiceTutor;
  final bool typedChat;
  final bool avatarTutor;
  final bool practiceTutor;
  final bool testReviewTutor;
  final int dailyVoiceMinutes;

  bool get isSmart => code == 'SMART';

  /// Tutor help while answering a practice set.
  bool get canPracticeHints => liveVoiceTutor && practiceTutor;

  /// Tutor review of a submitted attempt ([practice] = a PRACTICE set, else a test or quiz).
  bool canReview({required bool practice}) =>
      liveVoiceTutor && (practice ? practiceTutor : testReviewTutor);

  @override
  List<Object?> get props => [
    code,
    name,
    liveVoiceTutor,
    typedChat,
    avatarTutor,
    practiceTutor,
    testReviewTutor,
    dailyVoiceMinutes,
  ];
}

abstract interface class TutorPlanRepository {
  /// The active child's plan; cached per child until [refresh].
  Future<TutorPlan> current({bool refresh = false});
}
