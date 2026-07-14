import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeModeStorage {
  static const String storageKey = 'theme_mode_v1';

  Future<ThemeMode> load() async {
    final preferences = await SharedPreferences.getInstance();
    final storedValue = preferences.getString(storageKey);

    return ThemeMode.values.firstWhere(
      (mode) => mode.name == storedValue,
      orElse: () => ThemeMode.system,
    );
  }

  Future<void> save(ThemeMode mode) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(storageKey, mode.name);
  }
}
