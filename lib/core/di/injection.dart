import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/core/network/api_client.dart';
import 'package:sahajpath_app/core/storage/secure_store.dart';
import 'package:sahajpath_app/features/ai_tutor/ai_tutor_injection.dart';
import 'package:sahajpath_app/features/assignments/assignments_injection.dart';
import 'package:sahajpath_app/features/digital_blackboard/digital_blackboard_injection.dart';
import 'package:sahajpath_app/features/authentication/authentication_injection.dart';
import 'package:sahajpath_app/features/authentication/data/repositories/auth_repository_impl.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';
import 'package:sahajpath_app/features/child_setup/child_setup_injection.dart';
import 'package:sahajpath_app/features/learn/learn_injection.dart';
import 'package:sahajpath_app/features/lesson/lesson_injection.dart';
import 'package:sahajpath_app/features/notifications/notifications_injection.dart';
import 'package:sahajpath_app/features/notifications/push/push_messaging.dart';
import 'package:sahajpath_app/features/onboarding/onboarding_injection.dart';
import 'package:sahajpath_app/features/parent_dashboard/parent_dashboard_injection.dart';
import 'package:sahajpath_app/features/parent_payments/parent_payments_injection.dart';
import 'package:sahajpath_app/features/parent_reports/parent_reports_injection.dart';
import 'package:sahajpath_app/features/parent_settings/parent_settings_injection.dart';
import 'package:sahajpath_app/features/practice/practice_injection.dart';
import 'package:sahajpath_app/features/profile_selection/profile_selection_injection.dart';
import 'package:sahajpath_app/features/progress/progress_injection.dart';
import 'package:sahajpath_app/features/settings/presentation/bloc/settings_cubit.dart';
import 'package:sahajpath_app/features/student_account/student_account_injection.dart';
import 'package:sahajpath_app/features/student_home/student_home_injection.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/mock_student_repository.dart';
import 'package:sahajpath_app/features/student_profile/data/repositories/student_repository_impl.dart';
import 'package:sahajpath_app/features/student_profile/domain/repositories/student_repository.dart';
import 'package:sahajpath_app/features/student_profile/domain/usecases/student_usecases.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/students_cubit.dart';
import 'package:sahajpath_app/features/tutor_chat/tutor_chat_injection.dart';
import 'package:sahajpath_app/features/tutor_intro/tutor_intro_injection.dart';

final GetIt sl = GetIt.instance;

/// Registers all dependencies. Each feature registers itself in `<feature>_injection.dart`.
///
/// [useMockData] swaps every repository for its in-memory demo version (default from
/// [AppConfig.useMockData]). Tests pass overrides for [secureStore] and [dio]. [pushMessaging]
/// is given by `main` when Firebase started (real mode); without it push is a no-op.
Future<void> configureDependencies({
  required SharedPreferences prefs,
  SecureStore? secureStore,
  String? baseUrl,
  Dio? dio,
  bool useMockData = AppConfig.useMockData,
  PushMessaging? pushMessaging,
}) async {
  await sl.reset();

  sl
    ..registerSingleton<SharedPreferences>(prefs)
    ..registerSingleton<SecureStore>(secureStore ?? FlutterSecureStore())
    // Closures resolve lazily to avoid a construction cycle (client -> session -> repo -> client).
    ..registerLazySingleton<ApiClient>(
      () => ApiClient(
        baseUrl: baseUrl ?? AppConfig.apiBaseUrl,
        dio: dio,
        readToken: () => useMockData
            ? Future<String?>.value()
            : sl<AuthRepositoryImpl>().readAccessToken(),
        onUnauthorized: () => sl<SessionCubit>().signOut(),
        refreshToken: useMockData
            ? null
            : () => sl<AuthRepositoryImpl>().refreshAccessToken(),
      ),
    );

  // Child profiles (shared by setup, profile chooser and the child app).
  if (useMockData) {
    sl
      ..registerLazySingleton(MockStudentRepository.new)
      ..registerLazySingleton<StudentRepository>(
        () => sl<MockStudentRepository>(),
      );
  } else {
    sl.registerLazySingleton<StudentRepository>(
      () => StudentRepositoryImpl(sl()),
    );
  }
  sl
    ..registerLazySingleton(() => ListStudents(sl()))
    ..registerLazySingleton(() => CreateStudent(sl()))
    ..registerLazySingleton(() => SetStudentPin(sl()))
    ..registerLazySingleton(() => UpdateStudent(sl()))
    ..registerFactory(() => StudentsCubit(sl()));

  registerNotificationsFeature(
    sl,
    useMock: useMockData,
    pushMessaging: pushMessaging,
  );
  registerAuthenticationFeature(sl, useMock: useMockData);
  registerOnboardingFeature(sl);

  // App-wide state.
  sl
    ..registerLazySingleton(() => ActiveStudentCubit(sl()))
    ..registerLazySingleton(() => SettingsCubit(sl()));

  // Screen features (API-backed, or demo data in mock mode).
  registerChildSetupFeature(sl, useMock: useMockData);
  registerProfileSelectionFeature(sl);
  registerTutorIntroFeature(sl, useMock: useMockData);
  registerStudentHomeFeature(sl, useMock: useMockData);
  registerLearnFeature(sl, useMock: useMockData);
  registerLessonFeature(sl, useMock: useMockData);
  if (!useMockData) registerAiTutorFeature(sl);
  registerTutorChatFeature(sl, useMock: useMockData);
  registerPracticeFeature(sl, useMock: useMockData);
  registerAssignmentsFeature(sl, useMock: useMockData);
  registerDigitalBlackboardFeature(sl, useMock: useMockData);
  registerProgressFeature(sl, useMock: useMockData);
  registerStudentAccountFeature(sl, useMock: useMockData);
  registerParentDashboardFeature(sl, useMock: useMockData);
  registerParentReportsFeature(sl, useMock: useMockData);
  registerParentSettingsFeature(sl, useMock: useMockData);
  registerParentPaymentsFeature(sl, useMock: useMockData);
}
