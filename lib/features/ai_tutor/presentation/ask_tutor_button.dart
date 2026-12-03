import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/core/di/injection.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/ai_tutor/domain/live_tutor.dart';
import 'package:sahajpath_app/features/ai_tutor/presentation/live_tutor_cubit.dart';
import 'package:sahajpath_app/features/ai_tutor/presentation/live_tutor_sheet.dart';

/// Opens the live tutor (practice hints or attempt review) in a bottom sheet, 85% of the screen.
Future<void> showLiveTutorSheet(BuildContext context, LiveTutorTarget target) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      final media = MediaQuery.of(sheetContext);
      final height = (media.size.height * 0.85).clamp(
        0.0,
        media.size.height - media.viewInsets.bottom - media.padding.top,
      );
      void close([Object? _]) => Navigator.of(sheetContext).pop();
      return Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: SizedBox(
          height: height,
          child: BlocProvider(
            create: (_) => sl<LiveTutorCubit>(param1: target),
            child: LiveTutorSheet(onFinished: close, onTypeInstead: close),
          ),
        ),
      );
    },
  );
}

/// "Ask AI tutor" entry point on practice/test screens. Hidden in demo (mock) mode or when the
/// plan cannot be loaded; shown locked when the child's plan does not include it. The server
/// still enforces the plan on every session.
class AskTutorButton extends StatelessWidget {
  const AskTutorButton({
    super.key,
    required this.target,
    required this.allowed,
    this.label = 'Ask AI tutor',
  });

  final LiveTutorTarget target;
  final bool Function(TutorPlan plan) allowed;
  final String label;

  static const lockedMessage =
      "Tutor help here isn't included in your plan. Please ask your parent.";

  @override
  Widget build(BuildContext context) {
    if (!sl.isRegistered<TutorPlanRepository>()) return const SizedBox.shrink();
    return FutureBuilder<TutorPlan>(
      future: sl<TutorPlanRepository>().current(),
      builder: (context, snap) {
        final plan = snap.data;
        if (plan == null) return const SizedBox.shrink();
        final ok = allowed(plan);
        return SecondaryButton(
          label: label,
          leading: Icon(
            ok ? Icons.record_voice_over_rounded : Icons.lock_outline_rounded,
            size: 18,
          ),
          onPressed: ok
              ? () => showLiveTutorSheet(context, target)
              : () => ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text(lockedMessage))),
        );
      },
    );
  }
}
