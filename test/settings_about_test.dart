import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/core/theme/app_theme.dart';
import 'package:kostencheck/core/theme/app_theme_controller.dart';
import 'package:kostencheck/features/settings/about_kostuno_page.dart';
import 'package:kostencheck/features/settings/settings_page.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  Future<void> pumpSettings(
    WidgetTester tester, {
    Future<bool> Function(Uri)? uriLauncher,
  }) async {
    final controller = AppThemeController();
    await tester.pumpWidget(
      AppThemeScope(
        controller: controller,
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          home: SettingsPage(
            packageInfoLoader: () async => PackageInfo(
              appName: 'Kostuno',
              packageName: 'de.kostuno.app',
              version: '1.2.3',
              buildNumber: '45',
            ),
            uriLauncher: uriLauncher,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> reveal(WidgetTester tester, String text) async {
    await tester.scrollUntilVisible(
      find.text(text),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
  }

  Future<void> openAbout(WidgetTester tester) async {
    await reveal(tester, 'Über Kostuno');
    await tester.tap(find.text('Über Kostuno'));
    await tester.pumpAndSettle();
  }

  testWidgets('Einstellungen zeigen nur den kompakten Über-Eintrag', (
    tester,
  ) async {
    await pumpSettings(tester);
    await reveal(tester, 'Über Kostuno');

    expect(find.text('Über Kostuno'), findsOneWidget);
    expect(
      find.text('App-Informationen, Support und Rechtliches'),
      findsOneWidget,
    );
    expect(find.text('support@kostuno.de'), findsNothing);
    expect(find.text('Datenschutzerklärung'), findsNothing);
  });

  testWidgets('Antippen öffnet Beschreibung, Version und Support', (
    tester,
  ) async {
    await pumpSettings(tester);
    await openAbout(tester);

    expect(find.byType(AboutKostunoPage), findsOneWidget);
    expect(
      find.text(
        'Kostuno hilft dir, Fahrt-, Strom-, Heiz- und Abokosten einfach '
        'zu berechnen und zu verwalten.',
      ),
      findsOneWidget,
    );
    expect(find.text('Version 1.2.3 (Build 45)'), findsOneWidget);
    expect(find.text('Support kontaktieren'), findsOneWidget);
    expect(find.text('support@kostuno.de'), findsOneWidget);
  });

  testWidgets('Webeinträge sind aktiviert und verwenden die korrekten URLs', (
    tester,
  ) async {
    final openedUris = <Uri>[];
    await pumpSettings(
      tester,
      uriLauncher: (uri) async {
        openedUris.add(uri);
        return true;
      },
    );
    await openAbout(tester);

    for (final title in ['Website', 'Datenschutzerklärung', 'Impressum']) {
      await reveal(tester, title);
      final tile = tester.widget<ListTile>(
        find.ancestor(of: find.text(title), matching: find.byType(ListTile)),
      );
      expect(tile.enabled, isTrue);
      expect(tile.onTap, isNotNull);
      await tester.tap(find.text(title));
      await tester.pump();
    }
    expect(find.text('Noch nicht verfügbar'), findsNothing);
    expect(openedUris, [
      Uri.parse('https://kostuno.de'),
      Uri.parse('https://kostuno.de/datenschutz/'),
      Uri.parse('https://kostuno.de/impressum/'),
    ]);
  });

  testWidgets('Fehler beim Öffnen einer Webseite zeigt eine Snackbar', (
    tester,
  ) async {
    await pumpSettings(tester, uriLauncher: (_) async => false);
    await openAbout(tester);
    await reveal(tester, 'Datenschutzerklärung');

    await tester.tap(find.text('Datenschutzerklärung'));
    await tester.pumpAndSettle();

    expect(
      find.text('Die Webseite konnte nicht geöffnet werden.'),
      findsOneWidget,
    );
  });

  testWidgets('Support bleibt funktionsfähig', (tester) async {
    final openedUris = <Uri>[];
    await pumpSettings(
      tester,
      uriLauncher: (uri) async {
        openedUris.add(uri);
        return true;
      },
    );
    await openAbout(tester);

    await tester.tap(find.text('Support kontaktieren'));
    await tester.pump();

    expect(openedUris, [Uri.parse('mailto:support@kostuno.de')]);
  });

  testWidgets('Open-Source-Lizenzen sind anklickbar', (tester) async {
    await pumpSettings(tester);
    await openAbout(tester);
    await reveal(tester, 'Open-Source-Lizenzen');

    await tester.tap(find.text('Open-Source-Lizenzen'));
    await tester.pumpAndSettle();

    expect(find.byType(LicensePage), findsOneWidget);
  });

  testWidgets('zeigt transparente Hinweise zu Daten und Berechnungen', (
    tester,
  ) async {
    await pumpSettings(tester);
    await openAbout(tester);
    await reveal(tester, 'Daten & Hinweise');

    expect(find.text('Daten & Hinweise'), findsOneWidget);
    expect(find.text('Datenspeicherung'), findsOneWidget);
    expect(
      find.textContaining('werden lokal auf diesem Gerät gespeichert'),
      findsOneWidget,
    );
    expect(
      find.textContaining('nicht automatisch in einer Cloud'),
      findsOneWidget,
    );

    await reveal(tester, 'Hinweis zu Berechnungen');
    expect(find.text('Hinweis zu Berechnungen'), findsOneWidget);
    expect(
      find.textContaining('unverbindliche Näherungswerte'),
      findsOneWidget,
    );
    for (final term in [
      'Gerät',
      'benötigt',
      'können',
      'Näherungswerte',
      'Tatsächliche',
    ]) {
      expect(find.textContaining(term), findsWidgets);
    }
  });

  testWidgets('bleibt bei 320 dp und 250 Prozent Text ohne Overflow', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 700));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 700),
            textScaler: TextScaler.linear(2.5),
          ),
          child: AboutKostunoPage(
            packageInfoLoader: () async => PackageInfo(
              appName: 'Kostuno',
              packageName: 'de.kostuno.app',
              version: '1.2.3',
              buildNumber: '45',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scrollable = find.byType(ListView);
    for (var index = 0; index < 12; index++) {
      await tester.drag(scrollable, const Offset(0, -500));
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Zurück führt von Über Kostuno zu den Einstellungen', (
    tester,
  ) async {
    await pumpSettings(tester);
    await openAbout(tester);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.byType(AboutKostunoPage), findsNothing);
    expect(find.text('Einstellungen'), findsOneWidget);
  });
}
