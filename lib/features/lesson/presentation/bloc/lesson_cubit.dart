import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/ai_tutor/domain/live_tutor.dart';
import 'package:sahajpath_app/features/lesson/data/repositories/lesson_resume_store.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/doubt.dart';
import 'package:sahajpath_app/features/lesson/domain/entities/lesson.dart';
import 'package:sahajpath_app/features/lesson/domain/repositories/lesson_repositories.dart';

/// What is shown over the lesson content.
/// `live`: the live voice tutor (OpenAI Realtime + Simli avatar) is open for a doubt.
enum LessonPanel { none, ask, answer, quickCheck, dailyLimit, live }

enum LessonTab { transcript, notes, upNext }

enum BreakStatus { none, prompt, onBreak }

class LessonState extends Equatable {
  const LessonState({
    this.status = LoadStatus.loading,
    this.lesson,
    this.limits,
    this.failure,
    this.position = Duration.zero,
    this.playing = false,
    this.fullscreen = false,
    this.tab = LessonTab.transcript,
    this.panel = LessonPanel.none,
    this.askMode = DoubtInputMode.voice,
    this.listening = false,
    this.draft = '',
    this.askedQuestion,
    this.answering = false,
    this.answer,
    this.checkIndex,
    this.selectedOption,
    this.checkSubmitted = false,
    this.completedChecks = const {},
    this.checksRight = 0,
    this.doubtsAsked = 0,
    this.studied = Duration.zero,
    this.nextBreakAt = Duration.zero,
    this.breakStatus = BreakStatus.none,
    this.breakLeft = Duration.zero,
    this.voiceLeft = Duration.zero,
    this.completed = false,
    this.actionFailure,
  });

  final LoadStatus status;
  final Lesson? lesson;
  final StudyLimits? limits;
  final Failure? failure;

  // Player.
  final Duration position;
  final bool playing;
  final bool fullscreen;
  final LessonTab tab;
  final LessonPanel panel;

  // Doubts.
  final DoubtInputMode askMode;
  final bool listening;
  final String draft;
  final String? askedQuestion;
  final bool answering;
  final TutorExplanation? answer;

  // Quick checks.
  final int? checkIndex;
  final int? selectedOption;
  final bool checkSubmitted;
  final Set<String> completedChecks;
  final int checksRight;

  // Session stats and healthy-use limits.
  final int doubtsAsked;
  final Duration studied;
  final Duration nextBreakAt;
  final BreakStatus breakStatus;
  final Duration breakLeft;
  final Duration voiceLeft;
  final bool completed;

  /// A failed action (e.g. a doubt that could not be answered); shown as a snackbar.
  final Failure? actionFailure;

  QuickCheck? get currentCheck =>
      checkIndex == null ? null : lesson?.quickChecks[checkIndex!];

  bool get checkCorrect =>
      checkSubmitted && selectedOption == currentCheck?.correctIndex;

  /// Index of the transcript line being spoken at [position].
  int get activeLine {
    final lines = lesson?.transcript ?? const [];
    var active = -1;
    for (var i = 0; i < lines.length; i++) {
      if (lines[i].at <= position) active = i;
    }
    return active;
  }

  LessonState copyWith({
    LoadStatus? status,
    Lesson? lesson,
    StudyLimits? limits,
    Failure? failure,
    Duration? position,
    bool? playing,
    bool? fullscreen,
    LessonTab? tab,
    LessonPanel? panel,
    DoubtInputMode? askMode,
    bool? listening,
    String? draft,
    String? askedQuestion,
    bool? answering,
    TutorExplanation? answer,
    bool clearAnswer = false,
    int? checkIndex,
    bool clearCheck = false,
    int? selectedOption,
    bool? checkSubmitted,
    Set<String>? completedChecks,
    int? checksRight,
    int? doubtsAsked,
    Duration? studied,
    Duration? nextBreakAt,
    BreakStatus? breakStatus,
    Duration? breakLeft,
    Duration? voiceLeft,
    bool? completed,
    Failure? actionFailure,
  }) => LessonState(
    status: status ?? this.status,
    lesson: lesson ?? this.lesson,
    limits: limits ?? this.limits,
    failure: failure ?? this.failure,
    position: position ?? this.position,
    playing: playing ?? this.playing,
    fullscreen: fullscreen ?? this.fullscreen,
    tab: tab ?? this.tab,
    panel: panel ?? this.panel,
    askMode: askMode ?? this.askMode,
    listening: listening ?? this.listening,
    draft: draft ?? this.draft,
    askedQuestion: askedQuestion ?? this.askedQuestion,
    answering: answering ?? this.answering,
    answer: clearAnswer ? null : answer ?? this.answer,
    checkIndex: clearCheck ? null : checkIndex ?? this.checkIndex,
    selectedOption: clearCheck ? null : selectedOption ?? this.selectedOption,
    checkSubmitted: clearCheck ? false : checkSubmitted ?? this.checkSubmitted,
    completedChecks: completedChecks ?? this.completedChecks,
    checksRight: checksRight ?? this.checksRight,
    doubtsAsked: doubtsAsked ?? this.doubtsAsked,
    studied: studied ?? this.studied,
    nextBreakAt: nextBreakAt ?? this.nextBreakAt,
    breakStatus: breakStatus ?? this.breakStatus,
    breakLeft: breakLeft ?? this.breakLeft,
    voiceLeft: voiceLeft ?? this.voiceLeft,
    completed: completed ?? this.completed,
    actionFailure: actionFailure,
  );

  @override
  List<Object?> get props => [
    status,
    lesson,
    limits,
    failure,
    position,
    playing,
    fullscreen,
    tab,
    panel,
    askMode,
    listening,
    draft,
    askedQuestion,
    answering,
    answer,
    checkIndex,
    selectedOption,
    checkSubmitted,
    completedChecks,
    checksRight,
    doubtsAsked,
    studied,
    nextBreakAt,
    breakStatus,
    breakLeft,
    voiceLeft,
    completed,
    actionFailure,
  ];
}

/// Drives the lesson player: playback clock, doubts (pause → ask → answer → resume), quick
/// checks, break reminders and the daily live-voice limit.
///
/// Playback: lessons with a real [Lesson.video] are driven by the video player, which reports
/// its position through [onVideoPosition] and the end through [onVideoEnded]; the cubit stays
/// the source of truth for play/pause/seek and the widget follows it. Demo lessons without a
/// video use a SIMULATED clock (periodic tick).
class LessonCubit extends Cubit<LessonState> {
  LessonCubit({
    required this.lessonId,
    required this._lessons,
    required this._doubts,
    this.tick = const Duration(seconds: 1),
    this._activity,
    this.liveTutor = false,
    this._resume,
  }) : super(const LessonState());

  /// Where the child stopped last time (null: not remembered, e.g. demo/tests).
  final LessonResumeStore? _resume;

  /// Last position written to [_resume], to save at most every few seconds while playing.
  Duration _savedAt = Duration.zero;

  /// Positions this close to the start or the end are not worth resuming.
  static const _resumeMargin = Duration(seconds: 5);

  /// Voice doubts open the live tutor (real backend) instead of the scripted ask sheet.
  final bool liveTutor;

  /// Records watch time when the player completes or closes (null: not recorded).
  final ActivityRepository? _activity;

  /// Shorter sessions are not recorded (accidental opens).
  static const minRecorded = Duration(seconds: 15);

  /// Studied time already sent, and the studied time when the lesson loaded.
  Duration _reported = Duration.zero;
  Duration _studiedAtLoad = Duration.zero;
  var _segment = 0;
  final _session = DateTime.now().microsecondsSinceEpoch.toRadixString(36);

  final String lessonId;
  final LessonRepository _lessons;
  final DoubtRepository _doubts;

  /// Real time between clock ticks; each tick advances the video by one second.
  final Duration tick;
  static const _step = Duration(seconds: 1);

  Timer? _clock;
  Timer? _breakClock;

  /// Demo starting point: lessons resume where the design shows them (04:12).
  static const resumeAt = Duration(minutes: 4, seconds: 12);

  Future<void> load({bool autoplay = true}) async {
    emit(const LessonState());
    try {
      final results = await Future.wait([
        _lessons.getLesson(lessonId),
        _lessons.getStudyLimits(),
      ]);
      final lesson = results[0] as Lesson;
      final limits = results[1] as StudyLimits;
      if (isClosed) return;
      emit(
        LessonState(
          status: LoadStatus.success,
          lesson: lesson,
          limits: limits,
          // Continue where this child stopped last time (FLW-05); demo lessons without a video
          // keep their designed starting point.
          position: _startPosition(lesson),
          studied: limits.studiedToday,
          nextBreakAt: limits.breakEvery,
          voiceLeft: limits.liveVoiceRemaining,
        ),
      );
      _studiedAtLoad = limits.studiedToday;
      _reported = Duration.zero;
      if (autoplay) play();
    } on Failure catch (failure) {
      if (!isClosed) {
        emit(LessonState(status: LoadStatus.failure, failure: failure));
      }
    }
  }

  Duration _startPosition(Lesson lesson) {
    final saved = _resume?.positionOf(lessonId);
    if (saved != null &&
        saved > _resumeMargin &&
        saved < lesson.duration - _resumeMargin) {
      _savedAt = saved;
      return saved;
    }
    return lesson.video == null && lesson.duration > resumeAt
        ? resumeAt
        : Duration.zero;
  }

  /// Remembers the current position (on pause, leaving, and every ~5 s of playback).
  void _saveResume({bool force = false}) {
    final resume = _resume;
    final lesson = state.lesson;
    if (resume == null || lesson == null || state.completed) return;
    final position = state.position;
    if (!force && (position - _savedAt).abs() < const Duration(seconds: 5)) {
      return;
    }
    _savedAt = position;
    unawaited(resume.save(lessonId, position).catchError((Object _) {}));
  }

  // ── Playback ──────────────────────────────────────────────────────────────

  void play() {
    if (state.lesson == null || state.completed) return;
    if (state.panel != LessonPanel.none ||
        state.breakStatus != BreakStatus.none) {
      return;
    }
    emit(state.copyWith(playing: true));
    _startClock();
  }

  void pause() {
    _clock?.cancel();
    if (state.playing) emit(state.copyWith(playing: false));
    _saveResume(force: true);
  }

  void togglePlay() => state.playing ? pause() : play();

  void seek(Duration to) {
    final lesson = state.lesson;
    if (lesson == null) return;
    final clamped = to < Duration.zero
        ? Duration.zero
        : (to > lesson.duration ? lesson.duration : to);
    emit(state.copyWith(position: clamped));
    if (clamped >= lesson.duration) _complete();
  }

  void setTab(LessonTab tab) => emit(state.copyWith(tab: tab));

  void setFullscreen(bool value) => emit(state.copyWith(fullscreen: value));

  void _startClock() {
    _clock?.cancel();
    // A real video drives the position itself (onVideoPosition).
    if (state.lesson?.video != null) return;
    _clock = Timer.periodic(tick, (_) => _onTick());
  }

  /// Position reported by the real video player while it plays.
  void onVideoPosition(Duration position) {
    final lesson = state.lesson;
    if (lesson == null || !state.playing || lesson.video == null) return;
    final delta = position - state.position;
    // Seeks are not study time; only count forward progress of normal playback.
    final studied = delta > Duration.zero && delta < const Duration(seconds: 3)
        ? state.studied + delta
        : state.studied;
    _advance(position, studied);
  }

  /// The real video reached its end.
  void onVideoEnded() {
    if (state.lesson?.video != null && !state.completed) _complete();
  }

  /// Advances the simulated clock by one step (tests drive time with this).
  @visibleForTesting
  void debugTick() => _onTick();

  void _onTick() {
    if (state.lesson == null || !state.playing) return;
    _advance(state.position + _step, state.studied + _step);
  }

  /// Moves playback to [position] and runs the end, quick-check and break rules.
  void _advance(Duration position, Duration studied) {
    final lesson = state.lesson!;
    emit(state.copyWith(position: position, studied: studied));
    _saveResume();

    if (position >= lesson.duration) {
      _complete();
      return;
    }
    for (var i = 0; i < lesson.quickChecks.length; i++) {
      final check = lesson.quickChecks[i];
      if (!state.completedChecks.contains(check.id) && position >= check.at) {
        pause();
        emit(state.copyWith(panel: LessonPanel.quickCheck, checkIndex: i));
        return;
      }
    }
    if (studied >= state.nextBreakAt) {
      pause();
      emit(
        state.copyWith(
          breakStatus: BreakStatus.prompt,
          breakLeft: state.limits!.breakLength,
        ),
      );
    }
  }

  void _complete() {
    pause();
    emit(state.copyWith(completed: true, playing: false));
    // Finished: the next time this lesson opens it starts from the beginning.
    unawaited(_resume?.clear(lessonId).catchError((Object _) {}));
    _recordWatchTime();
  }

  /// Sends the playback time not yet recorded (>= [minRecorded]). Failures are ignored: watch
  /// time is best-effort and must never interrupt the lesson.
  void _recordWatchTime() {
    final activity = _activity;
    if (activity == null || state.lesson == null) return;
    final watched = state.studied - _studiedAtLoad - _reported;
    if (watched < minRecorded) return;
    _reported += watched;
    final eventId = 'lv_${_session}_${_segment++}';
    activity
        .recordLessonTime(
          lessonId: lessonId,
          watched: watched,
          clientEventId: eventId,
        )
        .catchError((Object _) {});
  }

  // ── Doubts ────────────────────────────────────────────────────────────────

  /// "Ask a doubt": pauses and opens the ask sheet, or the daily-limit sheet when live voice
  /// is used up and the child did not choose typing.
  void openAsk({DoubtInputMode mode = DoubtInputMode.voice}) {
    if (state.lesson == null) return;
    pause();
    if (mode == DoubtInputMode.voice && state.voiceLeft <= Duration.zero) {
      emit(state.copyWith(panel: LessonPanel.dailyLimit, fullscreen: false));
      return;
    }
    if (liveTutor && mode == DoubtInputMode.voice) {
      emit(state.copyWith(panel: LessonPanel.live, fullscreen: false));
      return;
    }
    emit(
      state.copyWith(
        panel: LessonPanel.ask,
        askMode: mode,
        // Voice capture is UI-only for now (no recording package); see report/backlog.
        listening: mode == DoubtInputMode.voice,
        draft: '',
        fullscreen: false,
      ),
    );
  }

  void setDraft(String value) => emit(state.copyWith(draft: value));

  /// Mic tapped again on the ask sheet.
  void startListening() {
    if (state.voiceLeft <= Duration.zero) {
      emit(state.copyWith(panel: LessonPanel.dailyLimit, listening: false));
      return;
    }
    emit(state.copyWith(askMode: DoubtInputMode.voice, listening: true));
  }

  void useTyping() =>
      emit(state.copyWith(askMode: DoubtInputMode.typed, listening: false));

  /// Tapping "Listening…" stops listening and sends what was captured.
  Future<void> stopListening() async {
    emit(state.copyWith(listening: false));
    if (state.draft.trim().isNotEmpty) await submitDoubt();
  }

  void cancelAsk() => emit(
    state.copyWith(panel: LessonPanel.none, listening: false, draft: ''),
  );

  /// Sends [text] (a common-doubt chip) or the current draft.
  Future<void> submitDoubt([String? text]) async {
    final question = (text ?? state.draft).trim();
    if (question.isEmpty || state.answering) return;
    await _ask(question, rephrase: false, countAsNew: true);
  }

  /// "Explain it differently".
  Future<void> explainDifferently() async {
    final question = state.askedQuestion;
    if (question == null || state.answering) return;
    await _ask(question, rephrase: true, countAsNew: false);
  }

  Future<void> _ask(
    String question, {
    required bool rephrase,
    required bool countAsNew,
  }) async {
    emit(
      state.copyWith(
        panel: LessonPanel.answer,
        askedQuestion: question,
        answering: true,
        listening: false,
        clearAnswer: true,
      ),
    );
    try {
      final answer = await _doubts.ask(
        DoubtQuestion(
          lessonId: lessonId,
          at: state.position,
          text: question,
          mode: state.askMode,
          rephrase: rephrase,
        ),
      );
      if (isClosed) return;
      final left = state.voiceLeft - answer.voiceUsed;
      emit(
        state.copyWith(
          answering: false,
          answer: answer,
          draft: '',
          doubtsAsked: countAsNew ? state.doubtsAsked + 1 : state.doubtsAsked,
          voiceLeft: left < Duration.zero ? Duration.zero : left,
        ),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(
        state.copyWith(
          answering: false,
          panel: LessonPanel.ask,
          askMode: DoubtInputMode.typed,
          draft: question,
          actionFailure: failure,
        ),
      );
    }
  }

  // ── Live tutor ────────────────────────────────────────────────────────────

  /// The live conversation ended. The server's count of voice time left wins over ours.
  void finishLive(LiveTutorOutcome outcome) {
    if (state.panel != LessonPanel.live) return;
    final left = outcome.voiceLeftToday ?? state.voiceLeft - outcome.voiceUsed;
    emit(
      state.copyWith(
        panel: LessonPanel.none,
        voiceLeft: left < Duration.zero ? Duration.zero : left,
        doubtsAsked: state.doubtsAsked + outcome.doubtsAsked,
      ),
    );
    if (outcome.resume) play();
  }

  /// Back pressed during a live conversation. Closing the sheet ends it on the server.
  void closeLive() {
    if (state.panel == LessonPanel.live) {
      emit(state.copyWith(panel: LessonPanel.none));
    }
  }

  /// Live voice failed (no mic, no connection): offer the typed doubt sheet instead.
  void typeInsteadOfLive([String? draft]) => emit(
    state.copyWith(
      panel: LessonPanel.ask,
      askMode: DoubtInputMode.typed,
      listening: false,
      draft: draft ?? '',
    ),
  );

  /// "Got it! Resume video".
  void resumeAfterAnswer() {
    emit(state.copyWith(panel: LessonPanel.none, clearAnswer: true));
    play();
  }

  // ── Quick checks ──────────────────────────────────────────────────────────

  void selectOption(int index) {
    if (state.checkSubmitted) return;
    emit(state.copyWith(selectedOption: index));
  }

  void submitCheck() {
    final check = state.currentCheck;
    if (check == null || state.selectedOption == null || state.checkSubmitted) {
      return;
    }
    final right = state.selectedOption == check.correctIndex;
    emit(
      state.copyWith(
        checkSubmitted: true,
        checksRight: right ? state.checksRight + 1 : state.checksRight,
        completedChecks: {...state.completedChecks, check.id},
      ),
    );
  }

  /// After seeing the result of a check.
  void continueAfterCheck() {
    emit(state.copyWith(panel: LessonPanel.none, clearCheck: true));
    play();
  }

  /// "Rewatch": jump back to the part the check is about. The check is asked again when the
  /// video reaches it.
  void rewatch() {
    final check = state.currentCheck;
    if (check == null) return;
    emit(
      state.copyWith(
        panel: LessonPanel.none,
        clearCheck: true,
        position: check.rewatchFrom,
      ),
    );
    play();
  }

  // ── Breaks and limits ─────────────────────────────────────────────────────

  void startBreak() {
    final limits = state.limits;
    if (limits == null) return;
    emit(
      state.copyWith(
        breakStatus: BreakStatus.onBreak,
        breakLeft: limits.breakLength,
      ),
    );
    _breakClock?.cancel();
    _breakClock = Timer.periodic(tick, (timer) {
      final left = state.breakLeft - _step;
      if (left <= Duration.zero) {
        timer.cancel();
        emit(
          state.copyWith(
            breakStatus: BreakStatus.none,
            breakLeft: Duration.zero,
            nextBreakAt: state.studied + limits.breakEvery,
          ),
        );
      } else {
        emit(state.copyWith(breakLeft: left));
      }
    });
  }

  /// "Keep going for 5 more min".
  void snoozeBreak() {
    final limits = state.limits;
    if (limits == null) return;
    _breakClock?.cancel();
    emit(
      state.copyWith(
        breakStatus: BreakStatus.none,
        nextBreakAt: state.studied + limits.snooze,
      ),
    );
    play();
  }

  /// Ends a break early (after it started) and returns to the lesson.
  void endBreak() {
    final limits = state.limits;
    if (limits == null) return;
    _breakClock?.cancel();
    emit(
      state.copyWith(
        breakStatus: BreakStatus.none,
        nextBreakAt: state.studied + limits.breakEvery,
      ),
    );
  }

  void closeDailyLimit() => emit(state.copyWith(panel: LessonPanel.none));

  @override
  Future<void> close() {
    _saveResume(force: true);
    _clock?.cancel();
    _breakClock?.cancel();
    _recordWatchTime();
    return super.close();
  }
}
