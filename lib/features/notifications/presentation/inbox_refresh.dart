import 'package:flutter/widgets.dart';

/// Fired when the inbox may have changed outside the screen showing it: a push arrived in the
/// foreground, or a tapped push was marked read (Full Step 5).
class InboxRefreshSignal extends ChangeNotifier {
  void ping() => notifyListeners();
}

/// Calls [onRefresh] whenever [signal] fires while [child] is on screen. With a null [signal]
/// (mock mode, tests) it only shows [child].
class ReloadOnInboxChange extends StatefulWidget {
  const ReloadOnInboxChange({
    super.key,
    required this.signal,
    required this.onRefresh,
    required this.child,
  });

  final InboxRefreshSignal? signal;
  final void Function(BuildContext context) onRefresh;
  final Widget child;

  @override
  State<ReloadOnInboxChange> createState() => _ReloadOnInboxChangeState();
}

class _ReloadOnInboxChangeState extends State<ReloadOnInboxChange> {
  @override
  void initState() {
    super.initState();
    widget.signal?.addListener(_changed);
  }

  @override
  void didUpdateWidget(ReloadOnInboxChange oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.signal != widget.signal) {
      oldWidget.signal?.removeListener(_changed);
      widget.signal?.addListener(_changed);
    }
  }

  void _changed() {
    if (mounted) widget.onRefresh(context);
  }

  @override
  void dispose() {
    widget.signal?.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
