import 'package:flutter/services.dart';

/// Where the live tutor's voice plays. On Android a WebView microphone stream (WebRTC) puts
/// the phone in voice-call mode, which plays through the earpiece with call processing (quiet,
/// muffled). [start] moves that audio to a Bluetooth headset, a wired headset or the loudspeaker
/// (re-routing whenever a headset is connected or removed), makes the volume keys control the
/// MEDIA volume, and takes audio focus; [stop] restores normal audio. Implemented natively in
/// MainActivity (`sahajpath/tutor_audio`).
abstract interface class TutorAudioRoute {
  /// [onRoute] receives the output in use: `bluetooth`, `headset` or `speaker`, now and on
  /// every change during the session. [onVolume] receives the media volume (0..1) now and on
  /// every volume key press; at 0 the tutor's voice must be muted.
  Future<void> start({
    ValueChanged<String>? onRoute,
    ValueChanged<double>? onVolume,
  });
  Future<void> stop();
}

class PlatformTutorAudioRoute implements TutorAudioRoute {
  static const _channel = MethodChannel('sahajpath/tutor_audio');

  /// Numbers the tutor sessions, so a late [stop] from an earlier session is ignored (natively,
  /// and here: it does not remove the newer session's callbacks).
  static int _nextSession = 0;
  static PlatformTutorAudioRoute? _owner;
  int? _session;

  @override
  Future<void> start({
    ValueChanged<String>? onRoute,
    ValueChanged<double>? onVolume,
  }) async {
    final session = _session = ++_nextSession;
    _owner = this;
    // Listen first: the native side reports the route and volume while starting.
    _channel.setMethodCallHandler((call) async {
      final value = call.arguments;
      if (call.method == 'routeChanged' && value is String) {
        onRoute?.call(value);
      } else if (call.method == 'volumeChanged' && value is num) {
        onVolume?.call(value.toDouble().clamp(0.0, 1.0));
      }
    });
    final route = await _call<String>('startTutorAudio', {'session': session});
    if (route != null) onRoute?.call(route);
  }

  @override
  Future<void> stop() async {
    final session = _session;
    if (session == null) return;
    _session = null;
    if (identical(_owner, this)) {
      _owner = null;
      _channel.setMethodCallHandler(null);
    }
    await _call<void>('stopTutorAudio', {'session': session});
  }

  Future<T?> _call<T>(String method, Map<String, Object?> args) async {
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      // Not Android (or tests): nothing to route.
    } on PlatformException {
      // Routing is best-effort; the tutor still works with the default output.
    }
    return null;
  }
}

/// For tests and platforms without routing.
class NoopTutorAudioRoute implements TutorAudioRoute {
  const NoopTutorAudioRoute();

  @override
  Future<void> start({
    ValueChanged<String>? onRoute,
    ValueChanged<double>? onVolume,
  }) async {}

  @override
  Future<void> stop() async {}
}
