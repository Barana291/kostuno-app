import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/core/theme/app_theme.dart';
import 'package:kostencheck/core/theme/app_theme_controller.dart';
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

  testWidgets('zeigt Beschreibung, Support und dynamische Version', (
    tester,
  ) async {
    await pumpSettings(tester);
    await reveal(tester, 'Über Kostuno');

    expect(
      find.text(
        'Kostuno hilft dir, Fahrt-, Strom-, Heiz- und Abokosten einfach '
        'zu berechnen und zu verwalten.',
      ),
      findsOneWidget,
    );
    expect(find.text('support@kostuno.de'), findsOneWidget);
    expect(find.text('Version 1.2.3 (Build 45)'), findsOneWidget);
  });

  testWidgets('zeigt Datenschutz, Impressum und öffnet die Lizenzseite', (
    tester,
  ) async {
    await pumpSettings(tester);

    await reveal(tester, 'Datenschutzerklärung');
    expect(find.text('Impressum'), findsOneWidget);
    expect(find.text('Open-Source-Lizenzen'), findsOneWidget);

    await tester.tap(find.text('Open-Source-Lizenzen'));
    await tester.pumpAndSettle();

    expect(find.byType(LicensePage), findsOneWidget);
    expect(find.text('Kostuno'), findsWidgets);
  });

  testWidgets('Linkfehler zeigt eine verständliche Snackbar', (tester) async {
    final openedUris = <Uri>[];
    await pumpSettings(
      tester,
      uriLauncher: (uri) async {
        openedUris.add(uri);
        return false;
      },
    );

    await reveal(tester, 'Support kontaktieren');
    await tester.tap(find.text('Support kontaktieren'));
    await tester.pumpAndSettle();

    expect(openedUris, [Uri.parse('mailto:support@kostuno.de')]);
    expect(find.text('Der Link konnte nicht geöffnet werden.'), findsOneWidget);
  });

  testWidgets('Datenschutz und Impressum verwenden die festgelegten URLs', (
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

    await reveal(tester, 'Datenschutzerklärung');
    await tester.tap(find.text('Datenschutzerklärung'));
    await tester.pump();
    await tester.tap(find.text('Impressum'));
    await tester.pump();

    expect(openedUris, [
      Uri.parse('https://kostuno.de/datenschutz'),
      Uri.parse('https://kostuno.de/impressum'),
    ]);
  });
}
