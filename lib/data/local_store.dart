import 'package:shared_preferences/shared_preferences.dart';
import '../models/record.dart';

class LocalStore {
  static const _legacyKey = 'jidi_state_v1';
  static const _currentBookKey = 'jidi_current_book_v1';

  static String stateKey(String bookId) => 'jidi_state_v2_$bookId';

  Future<PersistedState> load(String bookId) async {
    final prefs = await SharedPreferences.getInstance();
    var raw = prefs.getString(stateKey(bookId));
    // 从单书版本迁移：旧的 jidi_state_v1 归到《概论》这本书
    if (raw == null && bookId == 'xi_gai_lun') {
      raw = prefs.getString(_legacyKey);
      if (raw != null) {
        await prefs.setString(stateKey(bookId), raw);
      }
    }
    if (raw == null || raw.isEmpty) return PersistedState();
    try {
      return PersistedState.decode(raw);
    } catch (_) {
      return PersistedState();
    }
  }

  Future<void> save(String bookId, PersistedState state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(stateKey(bookId), state.encode());
  }

  Future<void> clear(String bookId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(stateKey(bookId));
    // 旧键只属于《概论》；清空该书时一并移除，避免下次启动又迁移回来
    if (bookId == 'xi_gai_lun') {
      await prefs.remove(_legacyKey);
    }
  }

  Future<String?> loadCurrentBookId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_currentBookKey);
  }

  Future<void> saveCurrentBookId(String bookId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_currentBookKey, bookId);
  }
}
