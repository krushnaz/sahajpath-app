import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/features/tutor_chat/data/repositories/mock_tutor_chat_repository.dart';
import 'package:sahajpath_app/features/tutor_chat/domain/repositories/tutor_chat_repository.dart';
import 'package:sahajpath_app/features/tutor_chat/presentation/bloc/tutor_chat_cubit.dart';

/// Registers tutor chat. Demo data only until the tutor/doubts backend module exists.
void registerTutorChatFeature(GetIt sl) {
  sl
    ..registerLazySingleton<TutorChatRepository>(MockTutorChatRepository.new)
    ..registerFactory(() => TutorChatCubit(sl()))
    ..registerFactory(() => DoubtHistoryCubit(sl()));
}
