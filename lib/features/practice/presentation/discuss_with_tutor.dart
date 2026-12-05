import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/ai_tutor/domain/live_tutor.dart';
import 'package:sahajpath_app/features/ai_tutor/presentation/ask_tutor_button.dart';

/// "Discuss mistakes with tutor" / "Ask tutor why" after a test.
///
/// With a submitted attempt from the server and a plan that includes tutor review, opens the
/// live tutor on that attempt (`LiveTutorTarget.review`, optionally one question): the backend
/// grounds the conversation in the set, the child's answers and the marks. Otherwise (demo
/// data, no attempt id, plan without review, plan not loadable) it opens the typed tutor chat,
/// as before. The server enforces the plan on every session either way.
Future<void> discussWithTutor(
  BuildContext context, {
  required String setId,
  required String? attemptId,
  required bool isPractice,
  String? questionId,
}) async {
  if (attemptId == null || !sl.isRegistered<TutorPlanRepository>()) {
    await context.push(Routes.tutorChat);
    return;
  }
  TutorPlan? plan;
  try {
    plan = await sl<TutorPlanRepository>().current();
  } on Object {
    // Any failure (network, unexpected data): the typed tutor chat still opens.
    plan = null;
  }
  if (!context.mounted) return;
  if (plan != null && plan.canReview(practice: isPractice)) {
    await showLiveTutorSheet(
      context,
      LiveTutorTarget.review(setId, attemptId, questionId: questionId),
    );
  } else {
    await context.push(Routes.tutorChat);
  }
}
