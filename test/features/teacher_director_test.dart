import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/features/ai_tutor/presentation/live_tutor_cubit.dart';
import 'package:sahajpath_app/features/ai_tutor/presentation/sahaj_character.dart';
import 'package:sahajpath_app/features/ai_tutor/presentation/teacher_director.dart';

void main() {
  late DateTime now;
  late TeacherDirector director;

  setUp(() {
    now = DateTime(2026, 11, 28, 10);
    director = TeacherDirector(clock: () => now);
  });

  void wait(Duration d) => now = now.add(d);

  const listening = LiveTutorState(phase: LivePhase.listening);

  test('greets once when the call connects, then listens', () {
    expect(
      director.stateFor(const LiveTutorState(phase: LivePhase.connecting)),
      TeacherState.idle,
    );
    expect(director.stateFor(listening), TeacherState.greeting);
    wait(const Duration(seconds: 3));
    expect(director.stateFor(listening), TeacherState.listening);
    wait(const Duration(seconds: 30));
    expect(director.stateFor(listening), TeacherState.listening);
  });

  test('thinking, and speaking alternating with explaining', () {
    director.stateFor(listening);
    wait(const Duration(seconds: 3));
    expect(
      director.stateFor(const LiveTutorState(phase: LivePhase.thinking)),
      TeacherState.thinking,
    );
    const speaking = LiveTutorState(phase: LivePhase.speaking);
    expect(director.stateFor(speaking), TeacherState.speaking);
    wait(const Duration(seconds: 6));
    expect(director.stateFor(speaking), TeacherState.explaining);
    wait(const Duration(seconds: 4));
    expect(director.stateFor(speaking), TeacherState.speaking);
  });

  test('encourages after a safety notice and cheers when thanked', () {
    director.stateFor(listening);
    wait(const Duration(seconds: 3));
    expect(
      director.stateFor(
        const LiveTutorState(phase: LivePhase.speaking, notice: 'Please…'),
      ),
      TeacherState.encouraging,
    );
    wait(const Duration(seconds: 5));
    final thanked = LiveTutorState(
      phase: LivePhase.listening,
      notice: 'Please…',
      lines: const [
        LiveLine(fromStudent: true, text: 'Got it, thank you sir!'),
      ],
    );
    expect(director.stateFor(thanked), TeacherState.happy);
    wait(const Duration(seconds: 4));
    expect(director.stateFor(thanked), TeacherState.listening);
  });

  test('waves goodbye while the session closes', () {
    director.stateFor(listening);
    expect(
      director.stateFor(const LiveTutorState(phase: LivePhase.ending)),
      TeacherState.goodbye,
    );
  });
}
