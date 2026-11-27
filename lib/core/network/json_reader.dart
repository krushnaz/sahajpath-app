import 'package:sahajpath_app/core/errors/failure.dart';

/// Strict readers for API JSON. A missing or mistyped required field throws
/// `Failure.unknown` (shown as a generic error) instead of crashing a screen.
abstract final class Json {
  static Never _bad(String what) =>
      throw Failure.unknown('Malformed response ($what).');

  static Map<String, dynamic> map(Object? value, [String what = 'object']) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return value.cast<String, dynamic>();
    _bad(what);
  }

  static Map<String, dynamic>? mapOrNull(Object? value) =>
      value == null ? null : map(value);

  /// A list of objects; null or missing is an empty list.
  static List<Map<String, dynamic>> list(
    Object? value, [
    String what = 'list',
  ]) {
    if (value == null) return const [];
    if (value is List) return value.map((e) => map(e, what)).toList();
    _bad(what);
  }

  static List<String> strings(Object? value) {
    if (value == null) return const [];
    if (value is List) return value.map((e) => '$e').toList();
    _bad('strings');
  }

  static String str(Map<String, dynamic> m, String key) {
    final value = m[key];
    if (value is String) return value;
    _bad(key);
  }

  static String? strOrNull(Map<String, dynamic> m, String key) {
    final value = m[key];
    return value is String ? value : null;
  }

  static int integer(Map<String, dynamic> m, String key, [int? fallback]) {
    final value = m[key];
    if (value is num) return value.toInt();
    if (value == null && fallback != null) return fallback;
    _bad(key);
  }

  static int? intOrNull(Map<String, dynamic> m, String key) {
    final value = m[key];
    return value is num ? value.toInt() : null;
  }

  static num number(Map<String, dynamic> m, String key, [num? fallback]) {
    final value = m[key];
    if (value is num) return value;
    if (value == null && fallback != null) return fallback;
    _bad(key);
  }

  static bool boolean(
    Map<String, dynamic> m,
    String key, [
    bool fallback = false,
  ]) {
    final value = m[key];
    return value is bool ? value : fallback;
  }

  static DateTime? date(Map<String, dynamic> m, String key) {
    final value = m[key];
    return value is String ? DateTime.tryParse(value) : null;
  }

  /// `{ id, name }` reference → name ('' when missing).
  static String refName(Object? value) {
    if (value is Map && value['name'] is String) return value['name'] as String;
    return '';
  }

  static String? refId(Object? value) {
    if (value is Map && value['id'] is String) return value['id'] as String;
    return null;
  }
}
