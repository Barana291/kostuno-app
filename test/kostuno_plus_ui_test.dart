import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/core/theme/app_theme.dart';
import 'package:kostencheck/core/theme/app_theme_controller.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:kostencheck/features/kostuno_plus/feature_access.dart';
import 'package:kostencheck/features/kostuno_plus/backup_service.dart';
import 'package:kostencheck/features/kostuno_plus/kostuno_plus_page.dart';
import 'package:kostencheck/features/kostuno_plus/local_file_service.dart';
import 'package:kostencheck/features/settings/settings_page.dart';
import 'package:kostencheck/features/total_costs/total_costs_controller.dart';
import 'package:kostencheck/features/total_costs/total_costs.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFileService implements KostunoFileService {
  Uint8List? pickedBackup;
  String? savedName;
  Uint8List? savedBytes;
  String? sharedName;

  @override
  Future<Uint8List?> pickBackup() async => pickedBackup;

  @override
  Future<bool> save({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    required List<String> allowedExtensions,
  }) async {
    savedName = fileName;
    savedBytes = bytes;
    return true;
  }

  @override
  Future<void> share({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
  }) async {
    sharedName = fileName;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  PackageInfo packageInfo() => PackageInfo(
    appName: 'Kostuno',
    packageName: 'de.kostuno.app',
    version: '1.0.0',
    buildNumber: '2',
  );

  Future<({TotalCostsController totals, AppThemeController theme})> pumpPlus(
    WidgetTester tester, {
    required FeatureAccess access,
    KostunoFileService? fileService,
    double width = 800,
    bool dark = false,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final themeController = AppThemeController();
    final totalsController = TotalCostsController();
    addTearDown(themeController.dispose);
    addTearDown(totalsController.dispose);
    await totalsController.load();
    await tester.pumpWidget(
      AppThemeScope(
        controller: themeController,
        child: TotalCostsScope(
          controller: totalsController,
          child: MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: dark ? ThemeMode.dark : ThemeMode.light,
            home: KostunoPlusPage(
              featureAccess: access,
              fileService: fileService,
              packageInfoLoader: () async => packageInfo(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (totals: totalsController, theme: themeController);
  }

  testWidgets(
    'Release-Vorschau kommuniziert nicht kaufbar und zeigt keine Aktionen',
    (tester) async {
      await pumpPlus(
        tester,
        access: const FeatureAccess(previewEnabled: false),
      );
      expect(find.text('Bald verfügbar'), findsOneWidget);
      expect(find.textContaining('derzeit noch nicht gekauft'), findsOneWidget);
      expect(find.text('Backup & Wiederherstellung'), findsOneWidget);
      expect(find.text('PDF- und CSV-Export'), findsOneWidget);
      expect(find.text('Backup erstellen'), findsNothing);
      expect(find.text('Jetzt kaufen'), findsNothing);
      expect(find.textContaining('€'), findsNothing);
    },
  );

  testWidgets('Debug-Vorschau kann Backup, CSV und PDF erzeugen', (
    tester,
  ) async {
    await CalculationHistoryStorage().add(
      CalculationHistoryItem(
        id: 'cost',
        type: CalculationType.general,
        monthlyCost: 100,
        yearlyCost: 1200,
        summary: 'Test',
        label: 'Testkosten',
        createdAt: DateTime(2026),
        includeInTotal: true,
      ),
    );
    final files = _FakeFileService();
    await pumpPlus(
      tester,
      access: const FeatureAccess(previewEnabled: true),
      fileService: files,
    );

    Future<void> tapAction(String label) async {
      await tester.scrollUntilVisible(
        find.text(label),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await tapAction('Backup erstellen');
    expect(files.savedName, startsWith('kostuno-backup-'));
    expect(files.savedName, endsWith('.json'));
    expect(files.savedBytes, isNotEmpty);

    await tapAction('CSV speichern');
    expect(files.savedName, endsWith('.csv'));
    expect(files.savedBytes, isNotEmpty);

    await tapAction('PDF speichern');
    expect(files.savedName, endsWith('.pdf'));
    expect(files.savedBytes, isNotEmpty);
  });

  testWidgets(
    'Kostuno+ bleibt auf kleinen Displays und bei großer Schrift responsiv',
    (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pumpPlus(
        tester,
        access: const FeatureAccess(previewEnabled: true),
        fileService: _FakeFileService(),
        width: 320,
        dark: true,
      );
      await tester.drag(find.byType(ListView), const Offset(0, -1200));
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Kostuno+ ist über Einstellungen erreichbar', (tester) async {
    final themeController = AppThemeController();
    final totalsController = TotalCostsController();
    addTearDown(themeController.dispose);
    addTearDown(totalsController.dispose);
    await totalsController.load();
    await tester.pumpWidget(
      AppThemeScope(
        controller: themeController,
        child: TotalCostsScope(
          controller: totalsController,
          child: MaterialApp(
            theme: AppTheme.light,
            home: SettingsPage(packageInfoLoader: () async => packageInfo()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('kostuno-plus-entry')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('kostuno-plus-entry')));
    await tester.pumpAndSettle();
    expect(find.byType(KostunoPlusPage), findsOneWidget);
    expect(find.textContaining('derzeit noch nicht gekauft'), findsOneWidget);
  });

  testWidgets('erfolgreicher Restore lädt Gesamtkosten ohne Neustart neu', (
    tester,
  ) async {
    final historyStorage = CalculationHistoryStorage();
    await historyStorage.add(
      CalculationHistoryItem(
        id: 'restore',
        type: CalculationType.general,
        monthlyCost: 100,
        yearlyCost: 1200,
        summary: 'Wiederhergestellt',
        createdAt: DateTime(2026),
        includeInTotal: true,
      ),
    );
    final backup = await KostunoBackupService().createBackup(
      appVersion: 'test',
    );
    await historyStorage.clear();
    final files = _FakeFileService()
      ..pickedBackup = Uint8List.fromList(utf8.encode(backup));
    final controllers = await pumpPlus(
      tester,
      access: const FeatureAccess(previewEnabled: true),
      fileService: files,
    );
    expect(controllers.totals.totals.forPeriod(CostPeriod.month), 0);

    await tester.scrollUntilVisible(
      find.text('Backup wiederherstellen'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Backup wiederherstellen'));
    await tester.pump();
    expect(find.text('Backup wiederherstellen?'), findsOneWidget);
    await tester.tap(find.text('Wiederherstellen'));
    await tester.pumpAndSettle();

    expect(controllers.totals.totals.forPeriod(CostPeriod.month), 100);
    expect((await historyStorage.load()).single.id, 'restore');
    expect(find.text('Backup wiederhergestellt.'), findsOneWidget);
  });
}
