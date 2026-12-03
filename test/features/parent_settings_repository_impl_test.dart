import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/features/parent_settings/data/repositories/parent_settings_repository_impl.dart';

void main() {
  group('ParentSettingsRepositoryImpl.parseProfile', () {
    test(
      'a parent who signed up with OTP has no name yet: empty name, no error',
      () {
        final profile = ParentSettingsRepositoryImpl.parseProfile({
          'id': 'p1',
          'name': null,
          'phone': '+919876543210',
          'email': null,
          'language': null,
          'childrenCount': 1,
          'createdAt': '2026-11-26T10:00:00.000Z',
        });
        expect(profile.name, '');
        expect(profile.phone, '+919876543210');
        expect(profile.email, isNull);
        expect(profile.childrenCount, 1);
      },
    );

    test('maps a full profile', () {
      final profile = ParentSettingsRepositoryImpl.parseProfile({
        'id': 'p1',
        'name': 'Priya',
        'phone': '+919876543210',
        'email': 'priya@example.com',
        'language': 'hi',
        'childrenCount': 2,
        'createdAt': '2026-11-26T10:00:00.000Z',
      });
      expect(profile.name, 'Priya');
      expect(profile.email, 'priya@example.com');
      expect(profile.language, 'hi');
    });

    test('a name of the wrong type is still rejected', () {
      expect(
        () => ParentSettingsRepositoryImpl.parseProfile({'name': 42}),
        throwsA(isA<Failure>()),
      );
    });
  });

  group('ParentSettingsRepositoryImpl.deleteAccount', () {
    test('sends POST /parents/me/deletion-request', () async {
      final api = _MockApiClient();
      when(() => api.post(any()))
          .thenAnswer((_) async => {'deletionRequestedAt': 'x'});
      await ParentSettingsRepositoryImpl(api).deleteAccount();
      verify(() => api.post('/parents/me/deletion-request')).called(1);
    });

    test('a backend failure reaches the page (no silent success)', () async {
      final api = _MockApiClient();
      when(() => api.post(any())).thenThrow(const Failure.unknown('down'));
      expect(
        ParentSettingsRepositoryImpl(api).deleteAccount(),
        throwsA(isA<Failure>()),
      );
    });
  });
}

class _MockApiClient extends Mock implements ApiClient {}
