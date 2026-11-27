import 'package:equatable/equatable.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';

enum UserRole { parent, student }

class AuthSession extends Equatable {
  const AuthSession({
    required this.accessToken,
    required this.role,
    required this.userId,
    this.displayName,
    this.student,
    this.refreshToken,
  });

  /// Short-lived (15 min by default); renewed with [refreshToken].
  final String accessToken;
  final UserRole role;
  final String userId;
  final String? displayName;

  /// Present for student sessions: the logged-in child's own profile.
  final Student? student;

  /// Rotating refresh token (`POST /auth/refresh`). Null for sessions stored before refresh
  /// existed and in demo mode; such sessions end when the access token expires.
  final String? refreshToken;

  bool get isParent => role == UserRole.parent;

  AuthSession withTokens({
    required String accessToken,
    required String refreshToken,
  }) => AuthSession(
    accessToken: accessToken,
    role: role,
    userId: userId,
    displayName: displayName,
    student: student,
    refreshToken: refreshToken,
  );

  @override
  List<Object?> get props => [
    accessToken,
    role,
    userId,
    displayName,
    student,
    refreshToken,
  ];
}
