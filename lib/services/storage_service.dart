import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class StorageService {
  static const _key = 'moto_tracker_data_v1';

  Future<AppData> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || raw.isEmpty) {
      final defaults = AppData.defaults();
      await save(defaults);
      return defaults;
    }
    try {
      return AppData.fromJsonString(raw);
    } catch (_) {
      final defaults = AppData.defaults();
      await save(defaults);
      return defaults;
    }
  }

  Future<void> save(AppData data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, data.toJsonString());
  }
}
