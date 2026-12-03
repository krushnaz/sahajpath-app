import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/routing/app_router.dart';
import 'package:sahajpath_app/core/routing/routes.dart';
import 'package:sahajpath_app/features/authentication/domain/entities/auth_session.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';

void main() {
  const parent = SessionState.authenticated(
    AuthSession(accessToken: 't', role: UserRole.parent, userId: 'p1'),
  );
  const student = SessionState.authenticated(
    AuthSession(accessToken: 't', role: UserRole.student, userId: 's1'),
  );

  String? redirect(
    String location,
    SessionState session, {
    bool active = false,
    bool seenIntro = true,
  }) => resolveRedirect(
    location: location,
    session: session,
    hasActiveStudent: active,
    hasSeenIntro: seenIntro,
  );

  test('unknown session shows splash', () {
    expect(redirect(Routes.home, const SessionState.unknown()), Routes.splash);
    expect(redirect(Routes.splash, const SessionState.unknown()), isNull);
  });

  test('first launch shows the welcome carousel before sign-in', () {
    const out = SessionState.unauthenticated();
    expect(redirect(Routes.splash, out, seenIntro: false), Routes.welcome);
    expect(redirect(Routes.login, out, seenIntro: false), Routes.welcome);
    expect(redirect(Routes.welcome, out, seenIntro: false), isNull);
  });

  test('signed-out users can only reach sign-in routes', () {
    const out = SessionState.unauthenticated();
    expect(redirect(Routes.home, out), Routes.login);
    expect(redirect(Routes.profiles, out), Routes.login);
    expect(redirect(Routes.parentHome, out), Routes.login);
    expect(redirect(Routes.login, out), isNull);
    expect(redirect(Routes.verifyOtp, out), isNull);
    expect(redirect(Routes.welcome, out), isNull);
  });

  test('parent lands on the profile chooser after sign-in', () {
    expect(redirect(Routes.verifyOtp, parent), Routes.profiles);
    expect(redirect(Routes.splash, parent), Routes.profiles);
  });

  test('parent can open parent app and setup routes', () {
    expect(redirect(Routes.parentHome, parent), isNull);
    expect(redirect(Routes.consent, parent), isNull);
    expect(redirect(Routes.weeklyReport('w47'), parent), isNull);
  });

  test('child app needs a chosen child', () {
    expect(redirect(Routes.home, parent), Routes.profiles);
    expect(redirect(Routes.lesson('l1'), parent), Routes.profiles);
    expect(redirect(Routes.home, parent, active: true), isNull);
    expect(redirect(Routes.tutorHello, parent, active: true), isNull);
  });

  test('child session cannot open parent-only screens', () {
    expect(redirect(Routes.verifyOtp, student, active: true), Routes.home);
    expect(redirect(Routes.profiles, student, active: true), Routes.home);
    expect(redirect(Routes.parentSettings, student, active: true), Routes.home);
    expect(redirect(Routes.privacy, student, active: true), Routes.home);
    expect(redirect(Routes.setPin, student, active: true), Routes.home);
    expect(redirect(Routes.practice, student, active: true), isNull);
  });

  test('prefix matching does not catch look-alike paths', () {
    expect(
      Routes.matchesPrefix('/parentx', Routes.parentOnlyPrefixes),
      isFalse,
    );
    expect(
      Routes.matchesPrefix('/parent/alerts', Routes.parentOnlyPrefixes),
      isTrue,
    );
  });
}
