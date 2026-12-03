import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/features/ai_tutor/domain/live_tutor.dart';

/// Live tutor over the backend API:
///   POST /students/{id}/tutor/live-sessions                  start (mints per-session tokens)
///   POST /students/{id}/tutor/live-sessions/{sid}/turns      child-safety check of a turn
///   POST /students/{id}/tutor/live-sessions/{sid}/lookup     approved textbook passages
///   POST /students/{id}/tutor/live-sessions/{sid}/end        voice time, tokens and cost
class LiveTutorRepositoryImpl implements LiveTutorRepository {
  LiveTutorRepositoryImpl(this._api, this._studentId);

  final ApiClient _api;
  final String? Function() _studentId;

  String _base() {
    final id = _studentId();
    if (id == null || id.isEmpty) {
      throw const Failure.unknown('No child profile is selected.');
    }
    return '/students/${Uri.encodeComponent(id)}/tutor/live-sessions';
  }

  @override
  Future<LiveTutorSession> start(LiveTutorTarget target) async {
    final data = await _api.post(_base(), body: target.toBody());
    return parseSession(data);
  }

  @override
  Future<TurnVerdict> checkTurn(
    String sessionId, {
    required bool fromStudent,
    required String text,
  }) async {
    final trimmed = text.length > 4000 ? text.substring(0, 4000) : text;
    final data = await _api.post(
      '${_base()}/${Uri.encodeComponent(sessionId)}/turns',
      body: {'role': fromStudent ? 'student' : 'tutor', 'text': trimmed},
    );
    return parseVerdict(data);
  }

  @override
  Future<Map<String, dynamic>> lookup(String sessionId, String query) async {
    final q = query.trim();
    final data = await _api.post(
      '${_base()}/${Uri.encodeComponent(sessionId)}/lookup',
      body: {
        'query': q.isEmpty ? '-' : (q.length > 200 ? q.substring(0, 200) : q),
      },
    );
    if (data is Map<String, dynamic>) return data;
    throw const Failure.unknown('Malformed lookup response.');
  }

  @override
  Future<void> report(String sessionId, TutorReportReason reason) async {
    await _api.post(
      '${_base()}/${Uri.encodeComponent(sessionId)}/reports',
      body: {'reason': reason.apiValue},
    );
  }

  @override
  Future<Duration> end(
    String sessionId, {
    required LiveUsage usage,
    required String reason,
    int? firstAudioLatencyMs,
  }) async {
    final data = await _api.post(
      '${_base()}/${Uri.encodeComponent(sessionId)}/end',
      body: {
        'usage': usage.toJson(),
        'reason': reason,
        if (firstAudioLatencyMs != null && firstAudioLatencyMs >= 0)
          'firstAudioLatencyMs': firstAudioLatencyMs.clamp(0, 120000),
      },
    );
    final left = data is Map<String, dynamic>
        ? data['voiceSecondsLeftToday']
        : null;
    return Duration(seconds: left is num ? left.toInt() : 0);
  }

  /// Public for unit tests.
  static LiveTutorSession parseSession(Object? data) {
    if (data is! Map<String, dynamic>) {
      throw const Failure.unknown('Malformed tutor session.');
    }
    final id = data['sessionId'];
    final url = data['clientUrl'];
    final maxSec = data['maxDurationSec'];
    final left = data['voiceSecondsLeftToday'];
    final realtime = data['realtime'];
    if (id is! String || url is! String || maxSec is! num || realtime is! Map) {
      throw const Failure.unknown('Malformed tutor session.');
    }
    final context = data['context'];
    final pages = context is Map && context['sourcePages'] is List
        ? (context['sourcePages'] as List)
              .whereType<num>()
              .map((p) => p.toInt())
              .toList()
        : const <int>[];
    final plan = data['plan'];
    // Older servers send no presentation: no avatar at all means the chat view.
    final presentation = switch (data['presentation']) {
      'CHAT' => TutorPresentation.chat,
      'AVATAR' => TutorPresentation.avatar,
      _ =>
        data['avatarMode'] == 'none'
            ? TutorPresentation.chat
            : TutorPresentation.avatar,
    };
    return LiveTutorSession(
      id: id,
      presentation: presentation,
      typedChat: plan is Map && plan['typedChat'] is bool
          ? plan['typedChat'] as bool
          : true,
      planName: plan is Map && plan['name'] is String
          ? plan['name'] as String
          : null,
      clientUrl: Uri.parse(url),
      maxDuration: Duration(seconds: maxSec.toInt()),
      voiceLeftToday: Duration(seconds: left is num ? left.toInt() : 0),
      hasAvatar: data['avatar'] is Map,
      sourcePages: pages,
      raw: data,
    );
  }

  static TurnVerdict parseVerdict(Object? data) {
    if (data is! Map<String, dynamic>) return TurnVerdict.ok;
    final action = switch (data['action']) {
      'REDIRECT' => SafetyAction.redirect,
      'END' => SafetyAction.end,
      _ => SafetyAction.continueTurn,
    };
    return TurnVerdict(
      action: action,
      category: data['category'] as String?,
      message: data['message'] as String?,
    );
  }
}

/// `GET /students/{id}/plan`, cached per child (plans change rarely and only by the admin).
class TutorPlanRepositoryImpl implements TutorPlanRepository {
  TutorPlanRepositoryImpl(this._api, this._studentId);

  final ApiClient _api;
  final String? Function() _studentId;
  final _cache = <String, TutorPlan>{};

  @override
  Future<TutorPlan> current({bool refresh = false}) async {
    final id = _studentId();
    if (id == null || id.isEmpty) {
      throw const Failure.unknown('No child profile is selected.');
    }
    final cached = _cache[id];
    if (cached != null && !refresh) return cached;
    final plan = parsePlan(
      await _api.get('/students/${Uri.encodeComponent(id)}/plan'),
    );
    _cache[id] = plan;
    return plan;
  }

  /// Public for unit tests. Missing flags count as "not included".
  static TutorPlan parsePlan(Object? data) {
    if (data is! Map<String, dynamic>) {
      throw const Failure.unknown('Malformed plan.');
    }
    final plan = data['plan'];
    final features = data['features'];
    bool flag(String key) =>
        features is Map && features[key] is bool && features[key] as bool;
    final minutes = data['dailyVoiceMinutes'];
    return TutorPlan(
      code: plan is Map && plan['code'] is String
          ? plan['code'] as String
          : 'BASIC',
      name: plan is Map && plan['name'] is String
          ? plan['name'] as String
          : 'Basic',
      liveVoiceTutor: flag('liveVoiceTutor'),
      typedChat: flag('typedChat'),
      avatarTutor: flag('avatarTutor'),
      practiceTutor: flag('practiceTutor'),
      testReviewTutor: flag('testReviewTutor'),
      dailyVoiceMinutes: minutes is num ? minutes.toInt() : 0,
    );
  }
}
