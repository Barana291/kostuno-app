import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/core/theme/app_theme.dart';
import 'package:kostencheck/features/heating_cost/heating_cost_page.dart';
import 'package:kostencheck/features/history/calculation_history_page.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpHeatingPage(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        home: const HeatingCostPage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder field(Key key) => find.descendant(
    of: find.byKey(key),
    matching: find.byType(TextFormField),
  );

  Future<void> enterValidValues(WidgetTester tester) async {
    await tester.enterText(field(const Key('heating-consumption')), '18000');
    await tester.enterText(field(const Key('heating-energy-price')), '0,12');
    await tester.enterText(field(const Key('heating-base-price')), '15');
    await tester.enterText(field(const Key('heating-living-area')), '90');
  }

  testWidgets('berechnet Kommaeingaben und zeigt alle Ergebnisse', (
    tester,
  ) async {
    await pumpHeatingPage(tester);
    await enterValidValues(tester);
    await tester.tap(find.text('Kosten berechnen'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Deine Heizkosten'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('Deine Heizkosten'), findsOneWidget);
    expect(find.text('Gesamt pro Monat'), findsOneWidget);
    expect(find.text('Gesamt pro Jahr'), findsOneWidget);
    expect(find.text('Verbrauchskosten pro Jahr'), findsOneWidget);
    expect(find.text('Grundkosten pro Jahr'), findsOneWidget);
    expect(find.text('Pro m² und Jahr'), findsOneWidget);
    expect(find.textContaining('2.340,00'), findsOneWidget);
  });

  testWidgets('validiert Pflichtfelder, Grundpreis und optionale Wohnfläche', (
    tester,
  ) async {
    await pumpHeatingPage(tester);
    await tester.enterText(field(const Key('heating-consumption')), '0');
    await tester.enterText(field(const Key('heating-energy-price')), '0');
    await tester.enterText(field(const Key('heating-base-price')), '-1');
    await tester.enterText(field(const Key('heating-living-area')), '0');
    await tester.tap(find.text('Kosten berechnen'));
    await tester.pump();

    expect(
      find.text('Bitte einen Wert größer als 0 eingeben.'),
      findsNWidgets(3),
    );
    expect(find.text('Bitte einen Wert ab 0 eingeben.'), findsOneWidget);
    expect(find.text('Deine Heizkosten'), findsNothing);
    expect(await CalculationHistoryStorage().load(), isEmpty);
  });

  testWidgets('speichert die Berechnung als Heizkosten-Verlaufseintrag', (
    tester,
  ) async {
    await pumpHeatingPage(tester);
    await enterValidValues(tester);
    await tester.tap(find.text('Kosten berechnen'));
    await tester.pumpAndSettle();

    final stored = await CalculationHistoryStorage().load();
    expect(stored, hasLength(1));
    expect(stored.single.title, 'Heizkosten');
    expect(stored.single.monthlyCost, 195);
    expect(stored.single.yearlyCost, 2340);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const CalculationHistoryPage()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Heizkosten'), findsOneWidget);
    expect(find.byIcon(Icons.thermostat_outlined), findsOneWidget);
  });
}
