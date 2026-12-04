import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/student_profile/presentation/bloc/active_student_cubit.dart';
import 'package:sahajpath_app/features/tutor_chat/data/repositories/mock_tutor_chat_repository.dart';
import 'package:sahajpath_app/features/tutor_chat/data/repositories/tutor_chat_repository_impl.dart';
import 'package:sahajpath_app/features/tutor_chat/domain/repositories/tutor_chat_repository.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/bloc/tutor_chat_cubit.dart';

/// Registers tutor chat: `/students/:id/tutor` (typed chat and "My doubts"), or demo data in
/// mock mode.
void registerTutorChatFeature(
  GetIt sl, {
  bool useMock = AppConfig.useMockData,
}) {
  if (useMock) {
    sl.registerLazySingleton<TutorChatRepository>(MockTutorChatRepository.new);
  } else {
    sl.registerLazySingleton<TutorChatRepository>(
      () => TutorChatRepositoryImpl(
        sl(),
        () => sl<ActiveStudentCubit>().state?.id,
      ),
    );
  }
  sl
    ..registerFactory(() => TutorChatCubit(sl()))
    ..registerFactory(() => DoubtHistoryCubit(sl()));
}
