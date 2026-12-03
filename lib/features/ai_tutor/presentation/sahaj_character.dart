import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:rive/rive.dart' as rive;

/// The teacher's states, as declared in the Rive file's `TeacherState` enum (keys must match).
enum TeacherState {
  idle,
  greeting,
  speaking,
  listening,
  thinking,
  explaining,
  pointing,
  happy,
  encouraging,
  confused,
  goodbye,
}

/// Sahaj Sir, the animated AI teacher, from `assets/rive/sahaj_teacher.riv`.
///
/// Built from `rive/sahaj-teacher/scene.rml` with the Rive CLI. Its `Teacher` view model:
/// - `animationState` ([TeacherState]): pose, gestures and expression;
/// - `mouthOpen` (0..1): mouth opening, fed from the live voice loudness ([mouthLevel]);
/// - `blink` (trigger): blink once (he also blinks on his own), see [TeacherCharacterState.blink];
/// - `lookX` / `lookY` (-1..1): where the eyes look ([look]).
/// Breathing and blinking run on their own inside the file.
class TeacherCharacter extends StatefulWidget {
  const TeacherCharacter({
    super.key,
    required this.state,
    required this.mouthLevel,
    this.look = Offset.zero,
    this.fallback,
  });

  static const asset = 'assets/rive/sahaj_teacher.riv';

  final TeacherState state;

  /// Voice loudness 0..1 while the teacher speaks (0 shows the resting grin).
  final ValueListenable<double> mouthLevel;

  /// Eye direction, each axis -1..1 (0,0 = looking at the child).
  final Offset look;

  /// Shown if the Rive file cannot load (e.g. the native renderer is unavailable).
  final Widget? fallback;

  @override
  State<TeacherCharacter> createState() => TeacherCharacterState();
}

class TeacherCharacterState extends State<TeacherCharacter> {
  late final rive.FileLoader _loader = rive.FileLoader.fromAsset(
    TeacherCharacter.asset,
    riveFactory: rive.Factory.rive,
  );
  rive.ViewModelInstance? _vm;

  /// States in which the mouth follows the voice; in the others he keeps his grin or flat mouth.
  static const _talking = {TeacherState.speaking, TeacherState.explaining};

  @override
  void initState() {
    super.initState();
    widget.mouthLevel.addListener(_applyMouth);
  }

  @override
  void didUpdateWidget(TeacherCharacter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.mouthLevel != widget.mouthLevel) {
      oldWidget.mouthLevel.removeListener(_applyMouth);
      widget.mouthLevel.addListener(_applyMouth);
    }
    if (oldWidget.state != widget.state) {
      _applyState();
      _applyMouth(); // leaving a talking state closes the mouth into the grin
    }
    if (oldWidget.look != widget.look) _applyLook();
  }

  @override
  void dispose() {
    widget.mouthLevel.removeListener(_applyMouth);
    _loader.dispose();
    super.dispose();
  }

  /// Blinks once now (on top of the automatic blinking).
  void blink() => _vm?.trigger('blink')?.trigger();

  void _onLoaded(rive.RiveLoaded loaded) {
    _vm = loaded.viewModelInstance;
    _applyState();
    _applyMouth();
    _applyLook();
  }

  void _applyState() {
    _vm?.enumerator('animationState')?.value = widget.state.name;
  }

  void _applyMouth() {
    final level = _talking.contains(widget.state)
        ? widget.mouthLevel.value
        : 0.0;
    _vm?.number('mouthOpen')?.value = level.clamp(0.0, 1.0);
  }

  void _applyLook() {
    _vm?.number('lookX')?.value = widget.look.dx.clamp(-1.0, 1.0);
    _vm?.number('lookY')?.value = widget.look.dy.clamp(-1.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return rive.RiveWidgetBuilder(
      fileLoader: _loader,
      dataBind: rive.DataBind.auto(),
      onLoaded: _onLoaded,
      builder: (context, state) => switch (state) {
        rive.RiveLoaded() => rive.RiveWidget(
          controller: state.controller,
          fit: rive.Fit.contain,
        ),
        rive.RiveFailed() => widget.fallback ?? const SizedBox.shrink(),
        _ => const SizedBox.shrink(),
      },
    );
  }
}
