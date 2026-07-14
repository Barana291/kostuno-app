import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/core/theme/app_theme.dart';
import 'package:kostencheck/features/electricity_cost/electricity_cost_page.dart';
import 'package:kostencheck/features/fuel_cost/fuel_cost_page.dart';
import 'package:kostencheck/features/heating_cost/heating_cost_page.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/history/calculation_history_page.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpHistory(
    WidgetTester tester,
    CalculationHistoryItem item,
  ) async {
    await CalculationHistoryStorage().add(item);
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const CalculationHistoryPage()),
    );
    await tester.pumpAndSettle();
  }

  CalculationHistoryItem itemWith(CalculationInputs inputs, {String? label}) {
    final type = switch (inputs) {
      FuelCalculationInputs() => CalculationType.fuel,
      ElectricityCalculationInputs() => CalculationType.electricity,
      HeatingCalculationInputs() => CalculationType.heating,
    };
    return CalculationHistoryItem(
      id: 'entry',
      type: type,
      monthlyCost: 100,
      yearlyCost: 1200,
      summary: 'Originalwerte',
      createdAt: DateTime(2026, 7, 14, 12),
      inputs: inputs,
      label: label,
    );
  }

  List<String> fieldValues(WidgetTester tester) => tester
      .widgetList<TextFormField>(find.byType(TextFormField))
      .map((field) => field.controller!.text)
      .toList();

  testWidgets('Fahrtkosteneintrag öffnet vorausgefüllten Rechner', (
    tester,
  ) async {
    await pumpHistory(
      tester,
      itemWith(
        const FuelCalculationInputs(
          oneWayDistanceKm: 25,
          daysPerWeek: 5,
          consumptionLitersPer100Km: 7.2,
          fuelPricePerLiter: 1.75,
        ),
      ),
    );
    await tester.tap(find.text('Fahrtkosten'));
    await tester.pumpAndSettle();

    expect(find.byType(FuelCostPage), findsOneWidget);
    expect(fieldValues(tester), ['', '25.0', '5.0', '7.2', '1.75']);
    expect(await CalculationHistoryStorage().load(), hasLength(1));
  });

  testWidgets('Stromkosteneintrag öffnet vorausgefüllten Rechner', (
    tester,
  ) async {
    await pumpHistory(
      tester,
      itemWith(
        const ElectricityCalculationInputs(
          powerWatts: 1000,
          hoursPerDay: 2,
          daysPerWeek: 7,
          pricePerKwh: 0.4,
        ),
      ),
    );
    await tester.tap(find.text('Stromkosten'));
    await tester.pumpAndSettle();

    expect(find.byType(ElectricityCostPage), findsOneWidget);
    expect(fieldValues(tester), ['', '1000.0', '2.0', '7.0', '0.4']);
    expect(await CalculationHistoryStorage().load(), hasLength(1));
  });

  testWidgets('Heizkosteneintrag öffnet vorausgefüllten Rechner', (
    tester,
  ) async {
    await pumpHistory(
      tester,
      itemWith(
        const HeatingCalculationInputs(
          yearlyConsumptionKwh: 18000,
          energyPricePerKwh: 0.12,
          monthlyBasePrice: 15,
          livingAreaSquareMeters: 90,
        ),
        label: 'Wohnung 2026',
      ),
    );
    expect(find.text('Wohnung 2026'), findsOneWidget);
    expect(find.text('Heizkosten'), findsOneWidget);
    await tester.tap(find.text('Wohnung 2026'));
    await tester.pumpAndSettle();

    expect(find.byType(HeatingCostPage), findsOneWidget);
    expect(fieldValues(tester), [
      'Wohnung 2026',
      '18000.0',
      '0.12',
      '15.0',
      '90.0',
    ]);
    expect(await CalculationHistoryStorage().load(), hasLength(1));
  });

  testWidgets('Löschen zeigt Rückgängig und öffnet keinen Rechner', (
    tester,
  ) async {
    final original = itemWith(
      const FuelCalculationInputs(
        oneWayDistanceKm: 10,
        daysPerWeek: 3,
        consumptionLitersPer100Km: 6,
        fuelPricePerLiter: 1.8,
      ),
      label: 'Arbeitsweg',
    );
    await pumpHistory(tester, original);
    await tester.tap(find.byTooltip('Eintrag löschen'));
    await tester.pumpAndSettle();

    expect(find.text('Eintrag gelöscht'), findsOneWidget);
    expect(find.text('Rückgängig'), findsOneWidget);
    expect(find.byType(FuelCostPage), findsNothing);
    expect(await CalculationHistoryStorage().load(), isEmpty);

    await tester.tap(find.text('Rückgängig'));
    await tester.pumpAndSettle();
    final restored = (await CalculationHistoryStorage().load()).single;
    final inputs = restored.inputs as FuelCalculationInputs;
    expect(restored.id, original.id);
    expect(restored.createdAt, original.createdAt);
    expect(restored.label, 'Arbeitsweg');
    expect(inputs.fuelPricePerLiter, 1.8);
  });

  testWidgets('Bezeichnung ist auf 40 Zeichen begrenzt', (tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const FuelCostPage()),
    );
    const longLabel = '123456789012345678901234567890123456789012345';
    await tester.enterText(
      find.byKey(const Key('calculation-label')),
      longLabel,
    );
    await tester.pump();

    final field = tester.widget<TextFormField>(
      find.byKey(const Key('calculation-label')),
    );
    expect(field.controller!.text, hasLength(40));
  });

  testWidgets('gesamter Verlauf behält seinen Bestätigungsdialog', (
    tester,
  ) async {
    await pumpHistory(
      tester,
      itemWith(
        const HeatingCalculationInputs(
          yearlyConsumptionKwh: 10000,
          energyPricePerKwh: 0.1,
          monthlyBasePrice: 10,
        ),
      ),
    );
    await tester.tap(find.byTooltip('Gesamten Verlauf löschen'));
    await tester.pumpAndSettle();

    expect(find.text('Verlauf löschen?'), findsOneWidget);
    expect(find.text('Abbrechen'), findsOneWidget);
    expect(find.text('Löschen'), findsOneWidget);
  });
}
