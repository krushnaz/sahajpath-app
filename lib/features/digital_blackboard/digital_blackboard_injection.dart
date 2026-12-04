import 'package:get_it/get_it.dart';
import 'package:sahajpath_app/core/config/app_config.dart';
import 'package:sahajpath_app/features/digital_blackboard/data/repositories/board_session_repository_impl.dart';
import 'package:sahajpath_app/features/digital_blackboard/data/repositories/mock_board_session_repository.dart';
import 'package:sahajpath_app/features/digital_blackboard/domain/board_session.dart';

/// Registers saved tutor boards (Full Step 4): `/students/:id/tutor/board-sessions`, or an
/// empty list in mock mode. The live board itself runs inside the tutor page (ai_tutor).
void registerDigitalBlackboardFeature(
  GetIt sl, {
  bool useMock = AppConfig.useMockData,
}) {
  sl.registerLazySingleton<BoardSessionRepository>(
    useMock
        ? MockBoardSessionRepository.new
        : () => BoardSessionRepositoryImpl(sl()),
  );
}
