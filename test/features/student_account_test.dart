import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/student_account/data/repositories/mock_student_account_repository.dart';
import 'package:sahajpath_app/features/student_account/domain/entities/account_entities.dart';
import 'package:sahajpath_app/features/student_account/domain/repositories/student_account_repository.dart';
import 'package:sahajpath_app/features/student_account/presentation/bloc/account_cubits.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';

class _Repo extends Mock implements StudentAccountRepository {}

void main() {
  final aarav = DemoStudents.aarav.id;

  group('MockStudentAccountRepository', () {
    late MockStudentAccountRepository repo;
    setUp(() => repo = MockStudentAccountRepository(MockStudentRepository()));

    test('profile shows the design values for Aarav', () async {
      final p = await repo.profile(aarav);
      expect(p.fullName, 'Aarav Sharma');
      expect(p.classLine, 'Class 6 · CBSE · English medium');
      expect(p.streakDays, 7);
      expect(p.otherChildren, ['Anya']);
    });

    test('a child outside the family is rejected', () {
      expect(
        repo.profile('someone-else'),
        throwsA(isA<Failure>().having((f) => f.code, 'code', 'NOT_FOUND')),
      );
    });

    test('mark all read clears unread notifications', () async {
      expect(
        (await repo.notifications(aarav)).where((n) => !n.read),
        hasLength(4),
      );
      await repo.markAllNotificationsRead(aarav);
      expect((await repo.notifications(aarav)).every((n) => n.read), isTrue);
    });
  });

  group('InterestsCubit', () {
    late MockStudentAccountRepository repo;
    setUp(() => repo = MockStudentAccountRepository(MockStudentRepository()));

    blocTest<InterestsCubit, InterestsState>(
      'toggles an interest and a subject feeling, then saves',
      build: () => InterestsCubit(repo, aarav),
      act: (c) async {
        await c.load();
        c
          ..toggleInterest('music')
          ..setFeeling('English', SubjectFeeling.love)
          ..setFeeling('Maths', SubjectFeeling.love); // tapping again clears
        await c.save();
      },
      verify: (c) => expect(
        c.state,
        isA<InterestsState>()
            .having((s) => s.status, 'status', InterestsStatus.saved)
            .having(
              (s) => s.settings!.selected.contains('music'),
              'music',
              isTrue,
            )
            .having(
              (s) => {
                for (final p in s.settings!.subjects) p.subject: p.feeling,
              },
              'feelings',
              containsPair('Maths', SubjectFeeling.none),
            )
            .having(
              (s) => {
                for (final p in s.settings!.subjects) p.subject: p.feeling,
              },
              'feelings',
              containsPair('English', SubjectFeeling.love),
            ),
      ),
    );
  });

  group('AccountNotificationsCubit', () {
    late _Repo repo;
    const n = AccountNotification(
      id: 'n1',
      kind: NotificationKind.homework,
      title: 't',
      body: 'b',
      timeLabel: 'now',
      actionLabel: 'Start',
      action: NotificationAction.startTest,
    );
    setUp(() {
      repo = _Repo();
      when(() => repo.notifications(any())).thenAnswer((_) async => [n]);
    });

    blocTest<AccountNotificationsCubit, LoadState<List<AccountNotification>>>(
      'mark all read is optimistic and reverts on failure',
      build: () {
        when(() => repo.markAllNotificationsRead(any()))
            .thenThrow(const Failure.network());
        return AccountNotificationsCubit(repo, 's1');
      },
      act: (c) async {
        await c.load();
        await c.markAllRead();
      },
      expect: () => [
        const LoadState<List<AccountNotification>>.loading(),
        const LoadState<List<AccountNotification>>.success([n]),
        LoadState<List<AccountNotification>>.success([n.markRead()]),
        const LoadState<List<AccountNotification>>.success([n]),
      ],
    );
  });

  group('AccountProfileCubit', () {
    blocTest<AccountProfileCubit, LoadState<AccountProfile>>(
      'surfaces repository failures',
      build: () {
        final repo = _Repo();
        when(() => repo.profile(any())).thenThrow(const Failure.network());
        return AccountProfileCubit(repo, 's1');
      },
      act: (c) => c.load(),
      expect: () => [
        const LoadState<AccountProfile>.loading(),
        const LoadState<AccountProfile>.failure(Failure.network()),
      ],
    );
  });
}
