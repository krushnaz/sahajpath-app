import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sahajpath_app/core/theme/app_theme.dart';

/// Row of PIN dots: filled blue for entered digits, outlined grey for the rest.
class PinDots extends StatelessWidget {
  const PinDots({
    super.key,
    required this.length,
    required this.filled,
    this.color = AppColors.primary,
  });

  final int length;
  final int filled;

  /// Turns green when both PINs match, red on error.
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$filled of $length digits entered',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              margin: const EdgeInsets.symmetric(horizontal: 7),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < filled ? color : Colors.transparent,
                border: Border.all(
                  color: i < filled ? color : AppColors.borderStrong,
                  width: 2,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 3×4 number pad (1-9, blank, 0, backspace) with soft grey keys.
class NumberPad extends StatelessWidget {
  const NumberPad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.enabled = true,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    Widget key(String digit) => _PadKey(
      onTap: enabled
          ? () {
              HapticFeedback.selectionClick();
              onDigit(digit);
            }
          : null,
      semanticLabel: digit,
      child: Text(digit, style: AppText.headline.copyWith(fontSize: 22)),
    );

    Widget row(List<Widget> keys) => Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Row(
        children: [
          for (var i = 0; i < keys.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.xs),
            Expanded(child: keys[i]),
          ],
        ],
      ),
    );

    // Own layer: a key press repaints the pad only, not the illustrated page behind it.
    return RepaintBoundary(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          row([key('1'), key('2'), key('3')]),
          row([key('4'), key('5'), key('6')]),
          row([key('7'), key('8'), key('9')]),
          row([
            const SizedBox(),
            key('0'),
            _PadKey(
              onTap: enabled ? onBackspace : null,
              semanticLabel: 'Delete',
              background: Colors.transparent,
              child: const Icon(
                Icons.backspace_outlined,
                color: AppColors.inkSoft,
                size: 22,
              ),
            ),
          ]),
        ],
      ),
    );
  }
}

/// A key fires on touch-down (not on lift) and each finger is handled on its own, so fast
/// typing with overlapping touches never drops or delays a digit. No ink splash: a plain
/// pressed colour is cheaper on low-end phones.
class _PadKey extends StatefulWidget {
  const _PadKey({
    required this.onTap,
    required this.child,
    required this.semanticLabel,
    this.background = AppColors.surfaceMuted,
  });

  final VoidCallback? onTap;
  final Widget child;
  final String semanticLabel;
  final Color background;

  @override
  State<_PadKey> createState() => _PadKeyState();
}

class _PadKeyState extends State<_PadKey> {
  var _pressed = false;

  void _down(PointerDownEvent _) {
    final onTap = widget.onTap;
    if (onTap == null) return;
    setState(() => _pressed = true);
    onTap();
  }

  void _up(PointerEvent _) {
    if (_pressed) setState(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final pressedColor = Color.alphaBlend(
      AppColors.primary.withValues(alpha: 0.14),
      widget.background == Colors.transparent
          ? AppColors.surfaceMuted
          : widget.background,
    );
    return Semantics(
      button: true,
      enabled: widget.onTap != null,
      label: widget.semanticLabel,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerUp: _up,
        onPointerCancel: _up,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: _pressed ? pressedColor : widget.background,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: SizedBox(height: 54, child: Center(child: widget.child)),
        ),
      ),
    );
  }
}

/// Six separate code boxes for SMS verification, backed by one hidden text field so paste and
/// Android SMS autofill work.
class OtpBoxes extends StatefulWidget {
  const OtpBoxes({
    super.key,
    required this.onChanged,
    this.length = 6,
    this.error = false,
    this.autofocus = true,
    this.controller,
  });

  final ValueChanged<String> onChanged;
  final int length;
  final bool error;
  final bool autofocus;
  final TextEditingController? controller;

  @override
  State<OtpBoxes> createState() => _OtpBoxesState();
}

class _OtpBoxesState extends State<OtpBoxes> {
  late final TextEditingController _controller =
      widget.controller ?? TextEditingController();
  final _focus = FocusNode();

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _focus.requestFocus,
      child: Stack(
        children: [
          // The real input: invisible but focusable, so the keyboard and autofill work.
          Opacity(
            opacity: 0,
            child: SizedBox(
              height: 56,
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                autofocus: widget.autofocus,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                maxLength: widget.length,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                showCursor: false,
                decoration: const InputDecoration(counterText: ''),
                onChanged: (value) {
                  setState(() {});
                  widget.onChanged(value);
                },
              ),
            ),
          ),
          ListenableBuilder(
            listenable: Listenable.merge([_controller, _focus]),
            builder: (context, _) {
              final text = _controller.text;
              return IgnorePointer(
                child: Row(
                  children: [
                    for (var i = 0; i < widget.length; i++) ...[
                      if (i > 0) const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: _OtpBox(
                          digit: i < text.length ? text[i] : '',
                          active: _focus.hasFocus && i == text.length,
                          error: widget.error,
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _OtpBox extends StatelessWidget {
  const _OtpBox({
    required this.digit,
    required this.active,
    required this.error,
  });

  final String digit;
  final bool active;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final borderColor = error
        ? AppColors.danger
        : active
        ? AppColors.primary
        : AppColors.border;
    return Container(
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: borderColor, width: active ? 1.5 : 1),
      ),
      child: active && digit.isEmpty
          ? Container(width: 2, height: 22, color: AppColors.primary)
          : Text(digit, style: AppText.headline.copyWith(fontSize: 22)),
    );
  }
}
