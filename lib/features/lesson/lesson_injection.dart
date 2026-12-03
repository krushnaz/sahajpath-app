import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/lesson/data/repositories/activity_repository_impl.dart';
import 'package:sahajpath_app/features/lesson/data/repositories/lesson_repository_impl.dart';
import 'package:sahajpath_app/features/lesson/data/repositories/lesson_resume_store.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sahajpath_app/features/lesson/data/repositories/mock_lesson_repositories.dart';
import 'package:sahajpath_app/features/lesson/domain/repositories/lesson_repositories.dart';
import 'package:sahajpath_app/features/lesson/presentation/bloc/lesson_cubit.dart';
import 'package:sahajpath_app/features/lesson/presentation/bloc/lesson_summary_cubit.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

/// Registers the lesson feature.
///
/// Real mode: lessons and their videos come from the Master Admin Video library. Voice doubts open
/// the live AI tutor (features/ai_tutor); typed-only doubts still report that they are not built.
/// Mock mode: the designed demo lesson with simulated playback and scripted doubts.
void registerLessonFeature(GetIt sl, {bool useMock = AppConfig.useMockData}) {
  if (useMock) {
    sl
      ..registerLazySingleton<LessonRepository>(MockLessonRepository.new)
      ..registerLazySingleton<DoubtRepository>(MockDoubtRepository.new)
      ..registerLazySingleton<ActivityRepository>(NoopActivityRepository.new);
  } else {
    sl
      ..registerLazySingleton<LessonRepository>(
        () => LessonRepositoryImpl(
          sl(),
          () => sl<ActiveStudentCubit>().state?.id,
        ),
      )
      ..registerLazySingleton<DoubtRepository>(UnavailableDoubtRepository.new)
      ..registerLazySingleton<ActivityRepository>(
        () => ActivityRepositoryImpl(
          sl(),
          () => sl<ActiveStudentCubit>().state?.id,
        ),
      );
  }
  sl
    ..registerLazySingleton<LessonResumeStore>(
      () => PrefsLessonResumeStore(
        sl<SharedPreferences>(),
        () => sl<ActiveStudentCubit>().state?.id,
      ),
    )
    ..registerFactoryParam<LessonCubit, String, void>(
      (lessonId, _) => LessonCubit(
        lessonId: lessonId,
        lessons: sl(),
        doubts: sl(),
        activity: sl(),
        liveTutor: !useMock,
        resume: sl<LessonResumeStore>(),
      ),
    )
    ..registerFactoryParam<LessonSummaryCubit, String, void>(
      (lessonId, _) => LessonSummaryCubit(lessonId: lessonId, lessons: sl()),
    );
}
