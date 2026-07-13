import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/app.dart';
import 'package:kostencheck/features/home/home_page.dart';

void main() {
  testWidgets('Hauptnavigation zeigt alle Bereiche und startet mit Rechner', (
    tester,
  ) async {
    await tester.pumpWidget(const KostenCheckApp());

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('Rechner'), findsOneWidget);
    expect(find.text('Verlauf'), findsOneWidget);
    expect(find.text('Einstellungen'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(IconButton),
      ),
      findsNothing,
    );
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
  });
}
