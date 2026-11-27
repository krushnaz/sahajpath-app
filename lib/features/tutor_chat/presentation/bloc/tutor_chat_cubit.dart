import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/tutor_chat/domain/entities/chat.dart';
import 'package:sahajpath_app/features/tutor_chat/domain/repositories/tutor_chat_repository.dart';

class TutorChatState extends Equatable {
  const TutorChatState({
    this.status = LoadStatus.loading,
    this.topic,
    this.messages = const [],
    this.suggestions = const [],
    this.sending = false,
    this.failure,
    this.actionFailure,
  });

  final LoadStatus status;
  final ChatTopic? topic;
  final List<ChatMessage> messages;
  final List<String> suggestions;

  /// True while waiting for the tutor's reply (shows the typing indicator).
  final bool sending;
  final Failure? failure;

  /// A message that could not be sent; shown as a snackbar.
  final Failure? actionFailure;

  TutorChatState copyWith({
    LoadStatus? status,
    ChatTopic? topic,
    List<ChatMessage>? messages,
    List<String>? suggestions,
    bool? sending,
    Failure? failure,
    Failure? actionFailure,
  }) => TutorChatState(
    status: status ?? this.status,
    topic: topic ?? this.topic,
    messages: messages ?? this.messages,
    suggestions: suggestions ?? this.suggestions,
    sending: sending ?? this.sending,
    failure: failure ?? this.failure,
    actionFailure: actionFailure,
  );

  @override
  List<Object?> get props => [
    status,
    topic,
    messages,
    suggestions,
    sending,
    failure,
    actionFailure,
  ];
}

/// "Ask the tutor": a text conversation scoped to one subject topic.
class TutorChatCubit extends Cubit<TutorChatState> {
  TutorChatCubit(this._repository, {DateTime Function()? now})
    : _now = now ?? DateTime.now,
      super(const TutorChatState());

  final TutorChatRepository _repository;
  final DateTime Function() _now;
  var _localId = 0;

  static const maxLength = 500;

  Future<void> load({ChatTopic? topic}) async {
    emit(TutorChatState(topic: topic ?? state.topic));
    try {
      final thread = await _repository.loadThread(topic: topic ?? state.topic);
      if (isClosed) return;
      emit(
        TutorChatState(
          status: LoadStatus.success,
          topic: thread.topic,
          messages: thread.messages,
          suggestions: thread.suggestions,
        ),
      );
    } on Failure catch (failure) {
      if (!isClosed) {
        emit(TutorChatState(status: LoadStatus.failure, failure: failure));
      }
    }
  }

  Future<List<ChatTopic>> topics() => _repository.topics();

  Future<void> changeTopic(ChatTopic topic) async {
    if (topic == state.topic) return;
    await load(topic: topic);
  }

  /// Sends the child's message, then appends the tutor's reply.
  Future<void> send(String input) async {
    final text = input.trim();
    final topic = state.topic;
    if (text.isEmpty || state.sending || topic == null) return;
    final clipped = text.length > maxLength
        ? text.substring(0, maxLength)
        : text;
    final mine = ChatMessage(
      id: 'local-${_localId++}',
      author: ChatAuthor.child,
      sentAt: _now(),
      text: clipped,
    );
    emit(
      state.copyWith(
        messages: [...state.messages, mine],
        suggestions: const [],
        sending: true,
      ),
    );
    try {
      final reply = await _repository.send(topic: topic, text: clipped);
      if (isClosed) return;
      emit(
        state.copyWith(
          messages: [...state.messages, ...reply.messages],
          suggestions: reply.suggestions,
          sending: false,
        ),
      );
    } on Failure catch (failure) {
      if (!isClosed) {
        emit(state.copyWith(sending: false, actionFailure: failure));
      }
    }
  }
}

/// "My doubts".
class DoubtHistoryCubit extends LoadCubit<DoubtHistory> {
  DoubtHistoryCubit(this._repository);

  final TutorChatRepository _repository;

  @override
  Future<DoubtHistory> fetch() => _repository.doubtHistory();
}
