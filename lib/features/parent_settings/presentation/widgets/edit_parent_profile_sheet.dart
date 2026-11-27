import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/child_setup/domain/entities/setup_options.dart';
import 'package:sahajpath_app/features/child_setup/presentation/bloc/setup_options_cubit.dart';
import 'package:sahajpath_app/features/parent_settings/domain/entities/parent_settings_entities.dart';
import 'package:sahajpath_app/features/parent_settings/presentation/parent_settings_strings.dart';

/// Saves the edited profile; returns the failure to show, or null on success.
typedef SaveParentProfile = Future<Failure?> Function({
  String? name,
  String? email,
  String? language,
});

/// Bottom sheet to edit the parent's name, email and language. Language choices are the
/// Master Admin options (`GET /setup-options`), never a hard-coded list. Pops `true` once saved.
class EditParentProfileSheet extends StatefulWidget {
  const EditParentProfileSheet({
    super.key,
    required this.profile,
    required this.onSave,
  });

  final ParentProfile profile;
  final SaveParentProfile onSave;

  @override
  State<EditParentProfileSheet> createState() => _EditParentProfileSheetState();
}

class _EditParentProfileSheetState extends State<EditParentProfileSheet> {
  late final _name = TextEditingController(text: widget.profile.name);
  late final _email = TextEditingController(text: widget.profile.email ?? '');
  late String? _language = widget.profile.language;
  var _busy = false;
  String? _nameError;
  String? _emailError;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final email = _email.text.trim();
    setState(() {
      _nameError = name.isEmpty || name.length > 80
          ? ParentSettingsStrings.nameInvalid
          : null;
      _emailError = email.isNotEmpty && !_emailPattern.hasMatch(email)
          ? ParentSettingsStrings.emailInvalid
          : null;
    });
    if (_nameError != null || _emailError != null) return;
    final p = widget.profile;
    final nameChanged = name != p.name;
    final emailChanged = email != (p.email ?? '');
    final languageChanged = _language != null && _language != p.language;
    if (!nameChanged && !emailChanged && !languageChanged) {
      Navigator.of(context).pop(false);
      return;
    }
    setState(() => _busy = true);
    final failure = await widget.onSave(
      name: nameChanged ? name : null,
      email: emailChanged ? email : null,
      language: languageChanged ? _language : null,
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (failure == null) {
      Navigator.of(context).pop(true);
    } else {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              failureMessage(AppLocalizations.of(context), failure),
            ),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: media.size.height * 0.9),
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          AppSpacing.page,
          0,
          AppSpacing.page,
          AppSpacing.md + media.viewInsets.bottom + media.padding.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              ParentSettingsStrings.editYourProfile,
              style: AppText.titleLarge,
            ),
            Gap.md,
            Text(ParentSettingsStrings.name, style: AppText.labelSmall),
            Gap.xs,
            TextField(
              key: const ValueKey('parent-name'),
              controller: _name,
              enabled: !_busy,
              maxLength: 80,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                counterText: '',
                errorText: _nameError,
                prefixIcon: const Icon(Icons.person_outline_rounded),
              ),
            ),
            Gap.md,
            Text(ParentSettingsStrings.emailLabel, style: AppText.labelSmall),
            Gap.xs,
            TextField(
              key: const ValueKey('parent-email'),
              controller: _email,
              enabled: !_busy,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: ParentSettingsStrings.emailHint,
                errorText: _emailError,
                prefixIcon: const Icon(Icons.mail_outline_rounded),
              ),
            ),
            Gap.md,
            Text(
              ParentSettingsStrings.languageLabel,
              style: AppText.labelSmall,
            ),
            Gap.xs,
            BlocBuilder<SetupOptionsCubit, LoadState<SetupOptions>>(
              builder: (context, options) => switch (options.status) {
                LoadStatus.loading => const Padding(
                  padding: EdgeInsets.all(AppSpacing.sm),
                  child: LoadingView(layout: SkeletonLayout.form),
                ),
                LoadStatus.failure => Text(
                  failureMessage(
                    AppLocalizations.of(context),
                    options.failure!,
                  ),
                  style: AppText.caption,
                ),
                LoadStatus.success => Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: [
                    for (final l in options.data!.languages)
                      SelectChip(
                        key: ValueKey('parent-lang-${l.code}'),
                        label: l.label,
                        selected: _language == l.code,
                        onTap: () {
                          if (!_busy) setState(() => _language = l.code);
                        },
                      ),
                  ],
                ),
              },
            ),
            Gap.lg,
            PrimaryButton(
              key: const ValueKey('parent-save'),
              label: ParentSettingsStrings.saveProfile,
              trailingArrow: false,
              loading: _busy,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
