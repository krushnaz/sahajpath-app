import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:sahajpath_app/app/localization/app_localizations.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/tutor_chat/domain/entities/chat.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/bloc/tutor_chat_cubit.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/tutor_chat_strings.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/widgets/chat_widgets.dart';

/// "Ask the tutor": typed doubts answered from the child's textbooks.
class TutorChatPage extends StatefulWidget {
  const TutorChatPage({super.key, this.now});

  /// Clock for the day labels (tests pass a fixed time).
  final DateTime Function()? now;

  @override
  State<TutorChatPage> createState() => _TutorChatPageState();
}

class _TutorChatPageState extends State<TutorChatPage> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  /// Voice input is a UI state only until the recording layer exists.
  var _listening = false;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _send([String? text]) {
    final value = text ?? _input.text;
    if (value.trim().isEmpty) return;
    context.read<TutorChatCubit>().send(value);
    if (text == null) _input.clear();
    setState(() => _listening = false);
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _chooseTopic() async {
    final cubit = context.read<TutorChatCubit>();
    final List<ChatTopic> topics;
    try {
      topics = await cubit.topics();
    } on Failure catch (failure) {
      if (mounted) {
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
      return;
    }
    if (!mounted) return;
    final chosen = await showModalBottomSheet<ChatTopic>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: AppSpacing.pagePadding,
              child: Text(TutorChatStrings.chooseTopic, style: AppText.title),
            ),
            Gap.xs,
            for (final topic in topics)
              ListTile(
                contentPadding: AppSpacing.pagePadding,
                title: Text(
                  TutorChatStrings.topicLabel(topic),
                  style: AppText.labelSmall,
                ),
                trailing: topic == cubit.state.topic
                    ? const Icon(Icons.check_rounded, color: AppColors.primary)
                    : null,
                onTap: () => Navigator.of(context).pop(topic),
              ),
            Gap.md,
          ],
        ),
      ),
    );
    if (chosen != null) await cubit.changeTopic(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = widget.now ?? DateTime.now;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: BlocConsumer<TutorChatCubit, TutorChatState>(
          listenWhen: (a, b) =>
              a.messages.length != b.messages.length ||
              a.sending != b.sending ||
              (b.actionFailure != null && a.actionFailure != b.actionFailure),
          listener: (context, state) {
            if (state.actionFailure != null) {
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(
                  SnackBar(
                    content: Text(failureMessage(l10n, state.actionFailure!)),
                  ),
                );
            }
            _scrollToEnd();
          },
          builder: (context, state) {
            return Column(
              children: [
                _ChatHeader(onMyDoubts: () => context.push(Routes.myDoubts)),
                if (state.topic != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.page,
                      0,
                      AppSpacing.page,
                      AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        SelectChip(
                          label: TutorChatStrings.topicLabel(state.topic!),
                          selected: true,
                          dense: true,
                          onTap: _chooseTopic,
                        ),
                        LinkButton(
                          label: TutorChatStrings.changeTopic,
                          onPressed: _chooseTopic,
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: switch (state.status) {
                    LoadStatus.loading => const LoadingView(
                      layout: SkeletonLayout.chat,
                    ),
                    LoadStatus.failure => ErrorView(
                      message: failureMessage(l10n, state.failure!),
                      onRetry: () => context.read<TutorChatCubit>().load(),
                    ),
                    LoadStatus.success => _Messages(
                      state: state,
                      controller: _scroll,
                      now: now,
                      onSuggestion: _send,
                    ),
                  },
                ),
                _InputBar(
                  controller: _input,
                  listening: _listening,
                  enabled: state.status == LoadStatus.success,
                  onMic: () => setState(() => _listening = !_listening),
                  onSend: _send,
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ChatHeader extends StatelessWidget {
  const _ChatHeader({required this.onMyDoubts});

  final VoidCallback onMyDoubts;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xs,
        AppSpacing.xs,
        AppSpacing.sm,
      ),
      child: Row(
        children: [
          const AppBackButton(size: 40),
          Gap.sm,
          const TutorAvatar(size: 36),
          Gap.xs,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    TutorChatStrings.yourTutor,
                    style: AppText.label.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.success,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        TutorChatStrings.fromTextbooks,
                        style: AppText.caption.copyWith(
                          color: AppColors.success,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            tooltip: TutorChatStrings.more,
            icon: const Icon(
              Icons.more_horiz_rounded,
              color: AppColors.inkSoft,
            ),
            onSelected: (_) => onMyDoubts(),
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'doubts',
                child: Text(TutorChatStrings.myDoubts),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Messages extends StatelessWidget {
  const _Messages({
    required this.state,
    required this.controller,
    required this.now,
    required this.onSuggestion,
  });

  final TutorChatState state;
  final ScrollController controller;
  final DateTime Function() now;
  final ValueChanged<String> onSuggestion;

  @override
  Widget build(BuildContext context) {
    final items = <Widget>[];
    DateTime? lastDay;
    for (final message in state.messages) {
      final day = DateTime(
        message.sentAt.year,
        message.sentAt.month,
        message.sentAt.day,
      );
      if (lastDay != day) {
        lastDay = day;
        items.add(
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Center(
              child: Text(
                TutorChatStrings.dayTime(message.sentAt, now()),
                style: AppText.caption,
              ),
            ),
          ),
        );
      }
      items
        ..add(ChatMessageView(message: message))
        ..add(Gap.sm);
    }
    if (state.sending) items.add(const TypingBubble());
    if (!state.sending && state.suggestions.isNotEmpty) {
      items.add(
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in state.suggestions)
              SelectChip(
                label: s,
                selected: false,
                dense: true,
                onTap: () => onSuggestion(s),
              ),
          ],
        ),
      );
    }
    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.page,
        AppSpacing.xs,
        AppSpacing.page,
        AppSpacing.lg,
      ),
      children: items,
    );
  }
}

class _InputBar extends StatelessWidget {
  const _InputBar({
    required this.controller,
    required this.listening,
    required this.enabled,
    required this.onMic,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool listening;
  final bool enabled;
  final VoidCallback onMic;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              enabled: enabled,
              maxLength: TutorChatCubit.maxLength,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              style: AppText.label.copyWith(fontWeight: FontWeight.w500),
              decoration: InputDecoration(
                hintText: listening
                    ? TutorChatStrings.listeningHint
                    : TutorChatStrings.askHint,
                counterText: '',
                fillColor: AppColors.surfaceMuted,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 13,
                ),
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppRadius.pill),
                  ),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppRadius.pill),
                  ),
                  borderSide: BorderSide.none,
                ),
                disabledBorder: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppRadius.pill),
                  ),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(
                    Radius.circular(AppRadius.pill),
                  ),
                  borderSide: BorderSide(color: AppColors.primary),
                ),
              ),
            ),
          ),
          Gap.xs,
          CircleIconButton(
            icon: listening ? Icons.mic_rounded : Icons.mic_none_rounded,
            tooltip: TutorChatStrings.voice,
            bordered: false,
            background: listening ? AppColors.primary : AppColors.primarySoft,
            foreground: listening ? Colors.white : AppColors.primary,
            onPressed: enabled ? onMic : null,
          ),
          Gap.xs,
          CircleIconButton(
            icon: Icons.arrow_upward_rounded,
            tooltip: TutorChatStrings.send,
            bordered: false,
            background: AppColors.primary,
            foreground: Colors.white,
            onPressed: enabled ? onSend : null,
          ),
        ],
      ),
    );
  }
}
