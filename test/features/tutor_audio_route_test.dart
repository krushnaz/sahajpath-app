import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/features/ai_tutor/data/tutor_audio_route.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('sahajpath/tutor_audio');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return call.method == 'startTutorAudio' ? 'speaker' : null;
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  Future<void> nativeSends(String method, Object? args) =>
      messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall(method, args)),
        (_) {},
      );

  test(
    'a late stop from the previous session keeps the new session working',
    () async {
      final first = PlatformTutorAudioRoute();
      await first.start();
      final volumes = <double>[];
      final second = PlatformTutorAudioRoute();
      await second.start(onVolume: volumes.add);

      // The first sheet closes after the second one opened.
      await first.stop();
      final starts = calls.where((c) => c.method == 'startTutorAudio').toList();
      final stop = calls.lastWhere((c) => c.method == 'stopTutorAudio');
      // The stop names the FIRST session (the native side ignores it).
      expect(
        (stop.arguments as Map)['session'],
        (starts.first.arguments as Map)['session'],
      );
      expect(
        (starts.last.arguments as Map)['session'],
        isNot((starts.first.arguments as Map)['session']),
      );

      // The second session still hears the volume keys.
      await nativeSends('volumeChanged', 0.25);
      expect(volumes, [0.25]);

      await second.stop();
      expect(
        (calls.last.arguments as Map)['session'],
        (starts.last.arguments as Map)['session'],
      );
    },
  );
}
