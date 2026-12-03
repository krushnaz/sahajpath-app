import 'package:get_it/get_it.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/ai_tutor/data/live_tutor_repository_impl.dart';
import 'package:sahajpath_app/features/ai_tutor/data/tutor_audio_route.dart';
import 'package:sahajpath_app/features/ai_tutor/domain/live_tutor.dart';
import 'package:sahajpath_app/features/ai_tutor/presentation/live_tutor_cubit.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';

/// Registers the live AI tutor ("Ask a doubt" voice conversation). Real backend only: mock mode
/// keeps the scripted demo doubts (see lesson_injection.dart).
void registerAiTutorFeature(GetIt sl) {
  sl
    ..registerLazySingleton<LiveTutorRepository>(
      () => LiveTutorRepositoryImpl(
        sl(),
        () => sl<ActiveStudentCubit>().state?.id,
      ),
    )
    ..registerLazySingleton<TutorPlanRepository>(
      () => TutorPlanRepositoryImpl(
        sl(),
        () => sl<ActiveStudentCubit>().state?.id,
      ),
    )
    ..registerFactoryParam<LiveTutorCubit, LiveTutorTarget, void>(
      (target, _) => LiveTutorCubit(
        target: target,
        repository: sl(),
        requestMicrophone: () async =>
            (await Permission.microphone.request()).isGranted,
        audioRoute: PlatformTutorAudioRoute(),
        // Same server as the API; the backend's session also names it (used if this is null).
        pageUrl: Uri.parse(
          '${AppConfig.apiBaseUrl.replaceAll(RegExp(r'/+$'), '')}/tutor/live-client',
        ),
      ),
    );
}
