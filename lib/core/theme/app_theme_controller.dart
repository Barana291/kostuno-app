import 'package:flutter/material.dart';
import 'package:kostencheck/core/theme/theme_mode_storage.dart';

class AppThemeController extends ChangeNotifier {
  AppThemeController({ThemeModeStorage? storage, ThemeMode? initialMode})
    : _storage = storage ?? ThemeModeStorage(),
      _themeMode = initialMode ?? ThemeMode.system;

  final ThemeModeStorage _storage;
  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

  static Future<AppThemeController> load({ThemeModeStorage? storage}) async {
    final resolvedStorage = storage ?? ThemeModeStorage();
    final themeMode = await resolvedStorage.load();

    return AppThemeController(storage: resolvedStorage, initialMode: themeMode);
  }

  Future<void> setThemeMode(ThemeMode themeMode) async {
    if (_themeMode == themeMode) {
      return;
    }

    _themeMode = themeMode;
    notifyListeners();
    await _storage.save(themeMode);
  }
}

class AppThemeScope extends InheritedNotifier<AppThemeController> {
  const AppThemeScope({
    required AppThemeController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static AppThemeController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppThemeScope>();
    assert(scope != null, 'No AppThemeScope found in context.');
    return scope!.notifier!;
  }
}
