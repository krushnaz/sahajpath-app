import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sahajpath_app/features/authentication/presentation/bloc/session_cubit.dart';
import 'package:sahajpath_app/features/student_profile/domain/entities/student.dart';

/// The child currently learning. A student login selects its own profile; a parent chooses
/// one on the profile screen. Cleared whenever the session ends.
class ActiveStudentCubit extends Cubit<Student?> {
  ActiveStudentCubit(SessionCubit session)
    : super(session.state.session?.student) {
    _subscription = session.stream.listen((state) {
      emit(state.session?.student);
    });
  }

  late final StreamSubscription<SessionState> _subscription;

  void select(Student student) => emit(student);

  /// Back to "no child chosen" (the parent returns to the profile chooser).
  void clear() => emit(null);

  @override
  Future<void> close() {
    _subscription.cancel();
    return super.close();
  }
}
