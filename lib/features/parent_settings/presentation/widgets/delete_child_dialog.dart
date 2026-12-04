import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/parent_settings_strings.dart';

/// Strong confirmation before deleting one child's data (ACC-07): lists what is removed and the
/// cancel window, and enables "Delete data" only once the parent types the child's name.
/// Resolves to true when confirmed.
Future<bool> confirmDeleteChild(BuildContext context, String childName) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => DeleteChildDialog(childName: childName),
  );
  return ok ?? false;
}

class DeleteChildDialog extends StatefulWidget {
  const DeleteChildDialog({super.key, required this.childName});

  final String childName;

  /// The typed text matches the name (case and outer spaces ignored).
  static bool matches(String typed, String name) =>
      name.trim().isNotEmpty &&
      typed.trim().toLowerCase() == name.trim().toLowerCase();

  @override
  State<DeleteChildDialog> createState() => _DeleteChildDialogState();
}

class _DeleteChildDialogState extends State<DeleteChildDialog> {
  var _typed = '';

  @override
  Widget build(BuildContext context) {
    final name = widget.childName;
    final canDelete = DeleteChildDialog.matches(_typed, name);
    return AlertDialog(
      title: Text(ParentSettingsStrings.deleteChildTitle(name)),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              ParentSettingsStrings.deleteChildIntro(name),
              style: AppText.bodySmall.copyWith(color: AppColors.ink),
            ),
            Gap.xs,
            for (final item in const [
              ParentSettingsStrings.deleteChildItem1,
              ParentSettingsStrings.deleteChildItem2,
              ParentSettingsStrings.deleteChildItem3,
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacing.xxs),
                child: Row(
                  children: [
                    const Icon(
                      Icons.cancel_rounded,
                      size: 16,
                      color: AppColors.danger,
                    ),
                    Gap.xs,
                    Expanded(child: Text(item, style: AppText.caption)),
                  ],
                ),
              ),
            Gap.xs,
            Text(
              ParentSettingsStrings.deleteChildWindow,
              style: AppText.caption,
            ),
            Gap.sm,
            Text(
              ParentSettingsStrings.typeChildName(name),
              style: AppText.labelSmall,
            ),
            Gap.xxs,
            TextField(
              key: const ValueKey('delete-child-name'),
              autocorrect: false,
              enableSuggestions: false,
              onChanged: (v) => setState(() => _typed = v),
              decoration: InputDecoration(hintText: name),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text(ParentSettingsStrings.cancel),
        ),
        TextButton(
          key: const ValueKey('confirm-delete-child'),
          onPressed: canDelete ? () => Navigator.pop(context, true) : null,
          style: TextButton.styleFrom(foregroundColor: AppColors.danger),
          child: const Text(ParentSettingsStrings.deleteData),
        ),
      ],
    );
  }
}
