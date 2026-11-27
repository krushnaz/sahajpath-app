import 'package:sahajpath_app/features/tutor_chat/domain/entities/chat.dart';

/// Text chat with the tutor and the child's doubt history.
///
/// Contract for the real implementation: the backend applies child-safety filtering to the
/// child's message and the model output, answers only from the active child's approved
/// textbook for the chosen subject/topic, and returns the citation it actually used (or asks
/// for clarification when retrieval is insufficient). The client never builds citations.
abstract interface class TutorChatRepository {
  Future<ChatThread> loadThread({ChatTopic? topic});
  Future<List<ChatTopic>> topics();
  Future<TutorReply> send({required ChatTopic topic, required String text});
  Future<DoubtHistory> doubtHistory();
}
