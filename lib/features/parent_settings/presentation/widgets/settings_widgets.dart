import 'package:flutter/material.dart';
import 'package:sahajpath_app/features/student_profile/presentation/student_avatar.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/parent_settings_strings.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';

/// Grey caps section label above a settings group ("REPORTS", "CHILDREN").
class SettingsSectionLabel extends StatelessWidget {
  const SettingsSectionLabel(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.xs),
      child: Overline(text, color: color ?? AppColors.textSubtle),
    );
  }
}

/// Child avatar: gender-based artwork ([defaultAvatarAsset]), initials otherwise.
class ChildAvatar extends StatelessWidget {
  const ChildAvatar({super.key, required this.student, this.size = 80});

  final Student student;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = defaultAvatarAsset(
      studentId: student.id,
      gender: student.gender,
    );
    if (asset != null) return AvatarImage(image: asset, size: size);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: AppColors.primarySoft,
        shape: BoxShape.circle,
      ),
      child: Text(
        student.name.isEmpty ? '?' : student.name[0].toUpperCase(),
        style: AppText.headline.copyWith(color: AppColors.primary),
      ),
    );
  }
}

/// Snackbar helpers.
void showSettingsMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

void showComingNext(BuildContext context) =>
    showSettingsMessage(context, ParentSettingsStrings.comingNext);

void showSaveFailure(BuildContext context, Failure? failure) {
  if (failure != null) {
    showSettingsMessage(context, ParentSettingsStrings.saveFailed);
  }
}

/// Awaits a save and shows a message if it failed (and the screen is still open).
Future<void> saveAndReport(BuildContext context, Future<Failure?> save) async {
  final failure = await save;
  if (context.mounted) showSaveFailure(context, failure);
}

/// Text for a failed preferences save: the server's validation message for 400/404/422 (an
/// invalid value or a child that is not the parent's), else the generic message.
String preferencesFailureMessage(Failure failure) =>
    const {400, 404, 422}.contains(failure.statusCode) &&
        failure.message.isNotEmpty
    ? failure.message
    : ParentSettingsStrings.saveFailed;

/// Awaits a preferences save and shows the failure (validation message when there is one).
Future<void> savePreferencesAndReport(
  BuildContext context,
  Future<Failure?> save,
) async {
  final failure = await save;
  if (failure != null && context.mounted) {
    showSettingsMessage(context, preferencesFailureMessage(failure));
  }
}

/// Asks before cancelling a pending deletion; true when the parent confirms.
Future<bool> confirmCancelDeletion(BuildContext context, String body) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text(ParentSettingsStrings.cancelDeletionTitle),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text(ParentSettingsStrings.notNow),
        ),
        TextButton(
          key: const ValueKey('confirm-cancel-deletion'),
          onPressed: () => Navigator.pop(context, true),
          child: const Text(ParentSettingsStrings.cancelDeletion),
        ),
      ],
    ),
  );
  return ok ?? false;
}

/// Red notice for a pending deletion, with a "Cancel deletion" action.
class DeletionNotice extends StatelessWidget {
  const DeletionNotice({
    super.key,
    required this.title,
    required this.body,
    required this.onCancel,
  });

  final String title;
  final String body;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Callout(
        color: AppColors.dangerTint,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(
              Icons.delete_forever_rounded,
              color: AppColors.danger,
              size: 22,
            ),
            Gap.sm,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppText.labelSmall.copyWith(color: AppColors.danger),
                  ),
                  const SizedBox(height: 2),
                  Text(body, style: AppText.caption),
                  Gap.xxs,
                  LinkButton(
                    key: const ValueKey('cancel-deletion'),
                    label: ParentSettingsStrings.cancelDeletion,
                    onPressed: onCancel,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
