import 'package:flutter/material.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/widgets/skeleton.dart';

export 'package:sahajpath_app/core/widgets/skeleton.dart';

/// Localised user-facing text for a [Failure]. Server messages are shown only for domain
/// errors (e.g. wrong PIN); transport and unknown errors use translated copy.
String failureMessage(AppLocalizations l10n, Failure failure) {
  if (failure.isNetwork) return l10n.networkError;
  if (failure.code == Failure.unknownCode) return l10n.genericError;
  return failure.message;
}

/// Loading state of a page or panel: a shimmer skeleton shaped like the content that is coming
/// ([layout]), not a spinner. Small inline waits (inside buttons, video buffering) keep their
/// own progress indicators.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.layout = SkeletonLayout.list});

  final SkeletonLayout layout;

  @override
  Widget build(BuildContext context) => PageSkeleton(layout: layout);
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return _Centered(
      icon: Icons.cloud_off_rounded,
      title: message,
      action: FilledButton.tonal(
        style: FilledButton.styleFrom(minimumSize: const Size(160, 48)),
        onPressed: onRetry,
        child: Text(l10n.retry),
      ),
    );
  }
}

class EmptyView extends StatelessWidget {
  const EmptyView({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) =>
      _Centered(icon: icon, title: title, body: body, action: action);
}

class _Centered extends StatelessWidget {
  const _Centered({
    required this.icon,
    required this.title,
    this.body,
    this.action,
  });

  final IconData icon;
  final String title;
  final String? body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 40,
                color: theme.colorScheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            if (body != null) ...[
              const SizedBox(height: 8),
              Text(
                body!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (action != null) ...[const SizedBox(height: 24), action!],
          ],
        ),
      ),
    );
  }
}

/// Primary button that disables itself and shows a spinner while [loading].
class LoadingButton extends StatelessWidget {
  const LoadingButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: loading ? null : onPressed,
      child: loading
          ? const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : Text(label),
    );
  }
}
