import 'package:flutter/material.dart';
import 'package:sahajpath_app/core/constants/app_assets.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';
import 'package:sahajpath_app/core/widgets/widgets.dart';
import 'package:sahajpath_app/features/tutor_chat/domain/entities/chat.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/tutor_chat_strings.dart';

/// Round SahajPath tutor avatar (logo mark on white).
class TutorAvatar extends StatelessWidget {
  const TutorAvatar({super.key, this.size = 40});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * 0.15),
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
      child: Image.asset(AppAssets.logoMark, excludeFromSemantics: true),
    );
  }
}

/// Indent of tutor messages so they line up after the avatar column.
const tutorIndent = 36.0;

/// One message: child bubble (right) or tutor text + blackboard + citation (left).
class ChatMessageView extends StatelessWidget {
  const ChatMessageView({super.key, required this.message});

  final ChatMessage message;

  @override
  Widget build(BuildContext context) {
    final bubbleText = AppText.label.copyWith(
      fontWeight: FontWeight.w500,
      height: 1.45,
      color: message.fromChild ? Colors.white : AppColors.ink,
    );
    if (message.fromChild) {
      return Padding(
        padding: const EdgeInsets.only(left: tutorIndent),
        child: ChatBubble(
          fromChild: true,
          child: Text(message.text ?? '', style: bubbleText),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (message.text != null)
          Padding(
            padding: const EdgeInsets.only(left: tutorIndent),
            child: ChatBubble(
              fromChild: false,
              child: Text(message.text!, style: bubbleText),
            ),
          ),
        if (message.board.isNotEmpty) ...[
          Gap.xs,
          Padding(
            padding: const EdgeInsets.only(left: tutorIndent),
            child: Blackboard(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final line in message.board) ChalkText(line: line),
                ],
              ),
            ),
          ),
        ],
        if (message.citation != null) ...[
          Gap.xs,
          Row(
            children: [
              const TutorAvatar(size: 28),
              Gap.xs,
              Flexible(child: CitationChip(label: message.citation!.label)),
            ],
          ),
        ],
      ],
    );
  }
}

class ChalkText extends StatelessWidget {
  const ChalkText({super.key, required this.line});

  final ChatBoardLine line;

  @override
  Widget build(BuildContext context) {
    final base = AppText.chalk.copyWith(fontSize: line.large ? 24 : 18);
    return Text.rich(
      TextSpan(
        children: [
          for (final span in line.spans)
            TextSpan(
              text: span.text,
              style: span.highlight
                  ? base.copyWith(color: AppColors.chalkYellow)
                  : base,
            ),
        ],
      ),
    );
  }
}

/// Three-dot "typing" bubble shown while the tutor replies.
class TypingBubble extends StatelessWidget {
  const TypingBubble({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: TutorChatStrings.typing,
      child: Padding(
        padding: const EdgeInsets.only(left: tutorIndent),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 3; i++)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: AppColors.textDisabled.withValues(
                        alpha: 0.5 + i * 0.25,
                      ),
                      shape: BoxShape.circle,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The design's "doubt" icon: a rounded square with two text lines.
class DoubtIcon extends StatelessWidget {
  const DoubtIcon({super.key, this.color = AppColors.inkSoft, this.size = 22});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(size: Size.square(size), painter: _DoubtPainter(color)),
  );
}

class _DoubtPainter extends CustomPainter {
  _DoubtPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.08
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(s * 0.1, s * 0.1, s * 0.8, s * 0.8),
          Radius.circular(s * 0.22),
        ),
        paint,
      )
      ..drawLine(Offset(s * 0.32, s * 0.4), Offset(s * 0.68, s * 0.4), paint)
      ..drawLine(Offset(s * 0.32, s * 0.6), Offset(s * 0.56, s * 0.6), paint);
  }

  @override
  bool shouldRepaint(_DoubtPainter old) => old.color != color;
}
