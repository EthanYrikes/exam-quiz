import 'package:shared_preferences/shared_preferences.dart';
import '../models/record.dart';

class LocalStore {
  static const _key = 'jidi_state_v1';

  Future<PersistedState> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) return PersistedState();
    try {
      return PersistedState.decode(raw);
    } catch (_) {
      return PersistedState();
    }
  }

  Future<void> save(PersistedState state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, state.encode());
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
