import 'package:sahajpath_app/core/state/load_state.dart';
import 'package:sahajpath_app/features/child_setup/data/repositories/setup_options_repository.dart';
import 'package:sahajpath_app/features/child_setup/domain/entities/setup_options.dart';

/// Loads the Master Admin–managed setup options once for the whole setup flow.
class SetupOptionsCubit extends LoadCubit<SetupOptions> {
  SetupOptionsCubit(this._repository);

  final SetupOptionsRepository _repository;

  @override
  Future<SetupOptions> fetch() => _repository.get();
}
