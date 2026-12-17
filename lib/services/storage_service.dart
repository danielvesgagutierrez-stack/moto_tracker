import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/models.dart';

class StorageService {
  static const _key = 'moto_tracker_data_v1';
  static const _themeKey = 'moto_tracker_theme';
  static const _catalogCsvKey = 'moto_tracker_catalog_csv_v1';

  const StorageService();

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

  Future<ThemeMode> loadThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    return switch (prefs.getString(_themeKey)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> saveThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_themeKey, value);
  }

  Future<String?> loadCatalogCsv() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_catalogCsvKey);
  }

  Future<void> saveCatalogCsv(String csv) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_catalogCsvKey, csv);
  }

  Future<void> clearCatalogCsv() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_catalogCsvKey);
  }
}
