import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/app.dart';
import 'package:kostencheck/core/theme/app_theme_controller.dart';
import 'package:kostencheck/core/theme/theme_mode_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('verwendet ohne gespeicherte Auswahl ThemeMode.system', () async {
    final controller = await AppThemeController.load();

    expect(controller.themeMode, ThemeMode.system);
  });

  test('speichert und lädt die Theme-Auswahl', () async {
    final controller = AppThemeController();
    await controller.setThemeMode(ThemeMode.dark);

    final restoredController = await AppThemeController.load();

    expect(restoredController.themeMode, ThemeMode.dark);
  });

  test(
    'unbekannte gespeicherte Werte fallen auf Systemstandard zurück',
    () async {
      SharedPreferences.setMockInitialValues({
        ThemeModeStorage.storageKey: 'unbekannt',
      });

      final controller = await AppThemeController.load();

      expect(controller.themeMode, ThemeMode.system);
    },
  );

  testWidgets('wechselt die App zwischen hellem und dunklem Theme', (
    tester,
  ) async {
    final controller = AppThemeController();
    await tester.pumpWidget(KostenCheckApp(themeController: controller));

    await controller.setThemeMode(ThemeMode.light);
    await tester.pump();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.light,
    );

    await controller.setThemeMode(ThemeMode.dark);
    await tester.pump();
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
  });

  testWidgets('Einstellungen zeigen alle drei Theme-Optionen', (tester) async {
    final controller = AppThemeController();
    await tester.pumpWidget(KostenCheckApp(themeController: controller));

    await tester.tap(find.text('Einstellungen'));
    await tester.pumpAndSettle();

    expect(find.text('Darstellung'), findsOneWidget);
    expect(find.text('Systemstandard'), findsOneWidget);
    expect(find.text('Hell'), findsOneWidget);
    expect(find.text('Dunkel'), findsOneWidget);

    await tester.tap(find.text('Dunkel'));
    await tester.pumpAndSettle();

    expect(controller.themeMode, ThemeMode.dark);
  });
}
