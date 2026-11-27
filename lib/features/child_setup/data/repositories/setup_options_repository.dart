import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/features/child_setup/domain/entities/setup_options.dart';

/// Options for child setup.
abstract interface class SetupOptionsRepository {
  /// Throws a [Failure] when the options cannot be loaded.
  Future<SetupOptions> get();
}

/// Master Admin–managed options from `GET /setup-options` (parent or student token).
class SetupOptionsRepositoryImpl implements SetupOptionsRepository {
  SetupOptionsRepositoryImpl(this._api);

  final ApiClient _api;

  @override
  Future<SetupOptions> get() async => parse(await _api.get('/setup-options'));

  /// Maps the response (public for unit tests).
  static SetupOptions parse(Object? body) {
    final data = _map(body);
    return SetupOptions(
      boards: [
        for (final b in _list(data['boards']))
          SetupBoard(
            code: _str(b, 'code'),
            name: _str(b, 'name'),
            grades: [
              for (final g in _list(b['grades']))
                SetupGrade(
                  number: _int(g, 'number'),
                  name: _str(g, 'name'),
                  subjects: [
                    for (final s in _list(g['subjects']))
                      SetupSubject(
                        id: _str(s, 'id'),
                        name: _str(s, 'name'),
                        code: s['code'] as String?,
                      ),
                  ],
                ),
            ],
          ),
      ],
      languages: [
        for (final l in _list(data['languages']))
          SetupLanguage(
            code: _str(l, 'code'),
            name: _str(l, 'name'),
            nativeName: l['nativeName'] as String?,
          ),
      ],
      interests: [
        for (final i in _list(data['interests']))
          SetupInterest(label: _str(i, 'label'), emoji: i['emoji'] as String?),
      ],
    );
  }

  static Map<String, dynamic> _map(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw const Failure.unknown('Malformed setup options.');
  }

  static List<Map<String, dynamic>> _list(Object? value) {
    if (value is List) return value.map(_map).toList();
    throw const Failure.unknown('Malformed setup options.');
  }

  static String _str(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is String) return value;
    throw const Failure.unknown('Malformed setup options.');
  }

  static int _int(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is num) return value.toInt();
    throw const Failure.unknown('Malformed setup options.');
  }
}

/// Demo options for `USE_MOCK_DATA=true` (the demo family's CBSE profile). Not used in real
/// mode, where Master Admin manages every option.
class MockSetupOptionsRepository implements SetupOptionsRepository {
  static const subjects = [
    SetupSubject(id: 'maths', name: 'Maths'),
    SetupSubject(id: 'science', name: 'Science'),
    SetupSubject(id: 'english', name: 'English'),
    SetupSubject(id: 'hindi', name: 'Hindi'),
    SetupSubject(id: 'social_science', name: 'Social Science'),
    SetupSubject(id: 'computer', name: 'Computer'),
  ];

  static final options = SetupOptions(
    boards: [
      for (final (code, name) in const [
        ('CBSE', 'CBSE'),
        ('ICSE', 'ICSE'),
        ('MSBSHSE', 'Maharashtra Board'),
      ])
        SetupBoard(
          code: code,
          name: name,
          grades: [
            for (var n = 1; n <= 10; n++)
              SetupGrade(number: n, name: 'Class $n', subjects: subjects),
          ],
        ),
    ],
    languages: const [
      SetupLanguage(code: 'en', name: 'English'),
      SetupLanguage(code: 'hi', name: 'Hindi', nativeName: 'हिन्दी'),
      SetupLanguage(code: 'mr', name: 'Marathi', nativeName: 'मराठी'),
    ],
    interests: const [
      SetupInterest(label: 'Cricket', emoji: '🏏'),
      SetupInterest(label: 'Drawing', emoji: '🎨'),
      SetupInterest(label: 'Space', emoji: '🚀'),
      SetupInterest(label: 'Music', emoji: '🎵'),
      SetupInterest(label: 'Coding', emoji: '💻'),
      SetupInterest(label: 'Animals', emoji: '🐶'),
      SetupInterest(label: 'Stories', emoji: '📚'),
      SetupInterest(label: 'Football', emoji: '⚽'),
      SetupInterest(label: 'Dance', emoji: '💃'),
      SetupInterest(label: 'Experiments', emoji: '🧪'),
      SetupInterest(label: 'Games', emoji: '🎮'),
      SetupInterest(label: 'Cooking', emoji: '🍳'),
    ],
  );

  @override
  Future<SetupOptions> get() async => options;
}
