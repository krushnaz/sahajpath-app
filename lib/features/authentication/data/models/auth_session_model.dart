import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/authentication/domain/entities/auth_session.dart';
import 'package:sahajpath_app/features/student_profile/data/models/student_model.dart';

abstract final class AuthSessionModel {
  /// Parses `{ accessToken, refreshToken, parent: { id, name? } }`.
  static AuthSession parentFromJson(Object? data) {
    final map = _asMap(data);
    final parent = _asMap(map['parent']);
    return AuthSession(
      accessToken: _string(map, 'accessToken'),
      refreshToken: map['refreshToken'] as String?,
      role: UserRole.parent,
      userId: _string(parent, 'id'),
      displayName: parent['name'] as String?,
    );
  }

  /// Parses `{ accessToken, refreshToken, student: Student }`.
  static AuthSession studentFromJson(Object? data) {
    final map = _asMap(data);
    final student = StudentModel.fromJson(_asMap(map['student']));
    return AuthSession(
      accessToken: _string(map, 'accessToken'),
      refreshToken: map['refreshToken'] as String?,
      role: UserRole.student,
      userId: student.id,
      displayName: student.name,
      student: student,
    );
  }

  /// Parses `POST /auth/refresh` -> `{ accessToken, refreshToken, principal: { type, id } }`
  /// and applies the new tokens to [current]. Throws if the response is for someone else.
  static AuthSession applyRefresh(AuthSession current, Object? data) {
    final map = _asMap(data);
    final principal = _asMap(map['principal']);
    final expectedType = current.isParent ? 'PARENT' : 'STUDENT';
    if (principal['type'] != expectedType ||
        principal['id'] != current.userId) {
      throw const Failure.unknown('Malformed auth response.');
    }
    return current.withTokens(
      accessToken: _string(map, 'accessToken'),
      refreshToken: _string(map, 'refreshToken'),
    );
  }

  static Map<String, dynamic> toJson(AuthSession session) => {
    'accessToken': session.accessToken,
    if (session.refreshToken != null) 'refreshToken': session.refreshToken,
    'role': session.role.name,
    'userId': session.userId,
    'displayName': session.displayName,
    if (session.student != null)
      'student': StudentModel.toJson(session.student!),
  };

  static AuthSession fromStoredJson(Map<String, dynamic> json) {
    final student = json['student'];
    return AuthSession(
      accessToken: _string(json, 'accessToken'),
      refreshToken: json['refreshToken'] as String?,
      role: UserRole.values.byName(_string(json, 'role')),
      userId: _string(json, 'userId'),
      displayName: json['displayName'] as String?,
      student: student is Map<String, dynamic>
          ? StudentModel.fromJson(student)
          : null,
    );
  }

  static Map<String, dynamic> _asMap(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw const Failure.unknown('Malformed auth response.');
  }

  static String _string(Map<String, dynamic> map, String key) {
    final value = map[key];
    if (value is String && value.isNotEmpty) return value;
    throw const Failure.unknown('Malformed auth response.');
  }
}
