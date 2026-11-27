import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Whether this device has already seen the welcome carousel. State is `true` once seen.
/// Persisted locally only: it is a device preference, not account data.
class IntroCubit extends Cubit<bool> {
  IntroCubit(this._prefs) : super(_prefs.getBool(_key) ?? false);

  final SharedPreferences _prefs;
  static const _key = 'sp_intro_seen';

  Future<void> markSeen() async {
    if (state) return;
    emit(true);
    await _prefs.setBool(_key, true);
  }
}
