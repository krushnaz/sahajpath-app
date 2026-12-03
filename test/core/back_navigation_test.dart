import 'package:flutter_test/flutter_test.dart';
import 'package:sahajpath_app/core/routing/back_navigation.dart';
import 'package:sahajpath_app/core/routing/routes.dart';

void main() {
  String? back(String location, {bool parent = false}) =>
      backFallback(location, isParent: parent);

  test('home screens are the last stop: Back exits the app', () {
    expect(back(Routes.home), isNull);
    expect(back(Routes.profiles, parent: true), isNull);
    expect(back(Routes.login), isNull);
    expect(back(Routes.welcome), isNull);
  });

  test('child app tabs and screens go back to Home', () {
    for (final location in [
      Routes.learn,
      Routes.practice,
      Routes.progress,
      Routes.todayPlan,
      Routes.tutorHello,
      Routes.warmupIntro,
      Routes.startingPoint,
      Routes.lesson('l1'),
      Routes.testResult('t1'),
      Routes.concepts('science'),
      Routes.myProfile,
    ]) {
      expect(back(location), Routes.home, reason: location);
    }
  });

  test('parent app goes back to parent home, then to the profile chooser', () {
    expect(back(Routes.parentReports, parent: true), Routes.parentHome);
    expect(back(Routes.parentSettings, parent: true), Routes.parentHome);
    expect(back(Routes.weeklyReport('w47'), parent: true), Routes.parentHome);
    expect(back(Routes.parentHome, parent: true), Routes.profiles);
  });

  test('setup and PIN screens go back to the profile chooser', () {
    expect(back(Routes.consent, parent: true), Routes.profiles);
    expect(back(Routes.setupDone, parent: true), Routes.profiles);
    expect(back(Routes.enterPin('s1'), parent: true), Routes.profiles);
  });

  test('code screen goes back to the phone number screen', () {
    expect(back(Routes.verifyOtp), Routes.login);
  });
}
