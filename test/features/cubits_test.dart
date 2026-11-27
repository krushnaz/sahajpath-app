import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sahajpath_app/core/errors/failure.dart';
import 'package:sahajpath_app/features/authentication/domain/entities/auth_session.dart';
import 'package:sahajpath_app/features/authentication/domain/repositories/auth_repository.dart';
import 'package:sahajpath_app/features/authentication/domain/usecases/auth_usecases.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/otp_login_cubit.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/student_login_cubit.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

class MockAuthRepository extends Mock implements AuthRepository {}


const parentSession = AuthSession(
  accessToken: 't',
  role: UserRole.parent,
  userId: 'p1',
);
const child = Student(
  id: 's1',
  name: 'Riya',
  board: 'CBSE',
  grade: 5,
  language: 'en',
);
const studentSession = AuthSession(
  accessToken: 't',
  role: UserRole.student,
  userId: 's1',
  displayName: 'Riya',
  student: child,
);

void main() {
  late MockAuthRepository auth;

  setUpAll(() {
    registerFallbackValue(
      const NewStudent(
        name: 'x',
        board: 'CBSE',
        grade: 1,
        language: 'en',
        interests: [],
      ),
    );
  });

  setUp(() {
    auth = MockAuthRepository();
  });

  group('OtpLoginCubit', () {
    OtpLoginCubit build() =>
        OtpLoginCubit(requestOtp: RequestOtp(auth), verifyOtp: VerifyOtp(auth));

    blocTest<OtpLoginCubit, OtpLoginState>(
      'rejects an invalid mobile number without calling the API',
      build: build,
      act: (cubit) => cubit.submitPhone('12345'),
      expect: () => [
        const OtpLoginState(phone: '12345', inputError: LoginInputError.phone),
      ],
      verify: (_) => verifyNever(() => auth.requestOtp(any())),
    );

    blocTest<OtpLoginCubit, OtpLoginState>(
      'sends the code with +91 and moves to the code step',
      build: () {
        when(() => auth.requestOtp(any())).thenAnswer((_) async {});
        return build();
      },
      act: (cubit) => cubit.submitPhone('9876543210'),
      expect: () => [
        const OtpLoginState(phone: '9876543210', busy: true),
        const OtpLoginState(phone: '9876543210', step: OtpStep.code),
      ],
      verify: (_) => verify(() => auth.requestOtp('+919876543210')).called(1),
    );

    blocTest<OtpLoginCubit, OtpLoginState>(
      'surfaces a failure when sending the code fails',
      build: () {
        when(() => auth.requestOtp(any())).thenThrow(const Failure.network());
        return build();
      },
      act: (cubit) => cubit.submitPhone('9876543210'),
      expect: () => [
        const OtpLoginState(phone: '9876543210', busy: true),
        const OtpLoginState(phone: '9876543210', failure: Failure.network()),
      ],
    );

    blocTest<OtpLoginCubit, OtpLoginState>(
      'rejects a code that is not 6 digits',
      build: build,
      seed: () => const OtpLoginState(phone: '9876543210', step: OtpStep.code),
      act: (cubit) => cubit.submitOtp('123'),
      expect: () => [
        const OtpLoginState(
          phone: '9876543210',
          step: OtpStep.code,
          inputError: LoginInputError.otp,
        ),
      ],
    );

    blocTest<OtpLoginCubit, OtpLoginState>(
      'verifies the code and exposes the session',
      build: () {
        when(
          () => auth.verifyOtp(
            phone: any(named: 'phone'),
            otp: any(named: 'otp'),
          ),
        ).thenAnswer((_) async => parentSession);
        return build();
      },
      seed: () => const OtpLoginState(phone: '9876543210', step: OtpStep.code),
      act: (cubit) => cubit.submitOtp('123456'),
      expect: () => [
        const OtpLoginState(
          phone: '9876543210',
          step: OtpStep.code,
          busy: true,
        ),
        const OtpLoginState(
          phone: '9876543210',
          step: OtpStep.code,
          session: parentSession,
        ),
      ],
      verify: (_) =>
          verify(() => auth.verifyOtp(phone: '+919876543210', otp: '123456'))
              .called(1),
    );

    blocTest<OtpLoginCubit, OtpLoginState>(
      'changeNumber returns to the phone step keeping the number',
      build: build,
      seed: () => const OtpLoginState(phone: '9876543210', step: OtpStep.code),
      act: (cubit) => cubit.changeNumber(),
      expect: () => [const OtpLoginState(phone: '9876543210')],
    );
  });

  group('StudentLoginCubit', () {
    StudentLoginCubit build() => StudentLoginCubit(StudentPinLogin(auth));

    blocTest<StudentLoginCubit, StudentLoginState>(
      'validates ID and PIN before calling the API',
      build: build,
      act: (cubit) async {
        await cubit.submit(studentId: ' ', pin: '1234');
        await cubit.submit(studentId: 'RIYA01', pin: '12');
      },
      expect: () => [
        const StudentLoginState(inputError: StudentInputError.studentId),
        const StudentLoginState(inputError: StudentInputError.pin),
      ],
      verify: (_) => verifyNever(
        () => auth.studentPinLogin(
          studentId: any(named: 'studentId'),
          pin: any(named: 'pin'),
        ),
      ),
    );

    blocTest<StudentLoginCubit, StudentLoginState>(
      'returns the session on success',
      build: () {
        when(
          () => auth.studentPinLogin(
            studentId: any(named: 'studentId'),
            pin: any(named: 'pin'),
          ),
        ).thenAnswer((_) async => studentSession);
        return build();
      },
      act: (cubit) => cubit.submit(studentId: 'RIYA01', pin: '1234'),
      expect: () => [
        const StudentLoginState(busy: true),
        const StudentLoginState(session: studentSession),
      ],
    );

    blocTest<StudentLoginCubit, StudentLoginState>(
      'reports the API failure (wrong PIN)',
      build: () {
        when(
          () => auth.studentPinLogin(
            studentId: any(named: 'studentId'),
            pin: any(named: 'pin'),
          ),
        ).thenThrow(
          const Failure(
            code: 'INVALID_CREDENTIALS',
            message: 'Wrong PIN',
            statusCode: 401,
          ),
        );
        return build();
      },
      act: (cubit) => cubit.submit(studentId: 'RIYA01', pin: '9999'),
      expect: () => [
        const StudentLoginState(busy: true),
        const StudentLoginState(
          failure: Failure(
            code: 'INVALID_CREDENTIALS',
            message: 'Wrong PIN',
            statusCode: 401,
          ),
        ),
      ],
    );
  });

  group('SessionCubit', () {
    SessionCubit build() => SessionCubit(
      restoreSession: RestoreSession(auth),
      signOut: SignOut(auth),
    );

    blocTest<SessionCubit, SessionState>(
      'start restores a stored session',
      build: () {
        when(() => auth.restore()).thenAnswer((_) async => parentSession);
        return build();
      },
      act: (cubit) => cubit.start(),
      expect: () => [const SessionState.authenticated(parentSession)],
    );

    blocTest<SessionCubit, SessionState>(
      'start with nothing stored is unauthenticated',
      build: () {
        when(() => auth.restore()).thenAnswer((_) async => null);
        return build();
      },
      act: (cubit) => cubit.start(),
      expect: () => [const SessionState.unauthenticated()],
    );

    blocTest<SessionCubit, SessionState>(
      'signOut clears storage then emits unauthenticated',
      build: () {
        when(() => auth.signOut()).thenAnswer((_) async {});
        return build();
      },
      seed: () => const SessionState.authenticated(parentSession),
      act: (cubit) => cubit.signOut(),
      expect: () => [const SessionState.unauthenticated()],
      verify: (_) => verify(() => auth.signOut()).called(1),
    );
  });

  group('ActiveStudentCubit', () {
    test('follows the student session and clears on sign-out', () async {
      when(() => auth.signOut()).thenAnswer((_) async {});
      final session = SessionCubit(
        restoreSession: RestoreSession(auth),
        signOut: SignOut(auth),
      );
      final active = ActiveStudentCubit(session);
      expect(active.state, isNull);

      session.signedIn(studentSession);
      await Future<void>.delayed(Duration.zero);
      expect(active.state, child);

      await session.signOut();
      await Future<void>.delayed(Duration.zero);
      expect(active.state, isNull);
      await active.close();
      await session.close();
    });

    test('a parent can select a child', () async {
      final session = SessionCubit(
        restoreSession: RestoreSession(auth),
        signOut: SignOut(auth),
      );
      final active = ActiveStudentCubit(session)..select(child);
      expect(active.state, child);
      await active.close();
      await session.close();
    });
  });

}
