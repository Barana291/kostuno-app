import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/core/theme/app_theme.dart';
import 'package:kostencheck/core/widgets/app_number_field.dart';
import 'package:kostencheck/core/formatters/input_parsers.dart';
import 'package:kostencheck/features/electricity_cost/electricity_cost_calculator.dart';
import 'package:kostencheck/features/electricity_cost/electricity_cost_page.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:kostencheck/features/heating_cost/heating_cost_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('ct/kWh wird ohne Faktorfehler in Euro umgerechnet', () {
    for (final entry in {
      '25': 0.25,
      '31,5': 0.315,
      '32.5': 0.325,
      '40': 0.40,
      '45,99': 0.4599,
    }.entries) {
      expect(
        eurosPerKwhFromCents(parseLocalizedDouble(entry.key)!),
        closeTo(entry.value, 1e-12),
      );
    }
    expect(parseLocalizedDouble('-5')! > 0, isFalse);
    expect(parseLocalizedDouble('abc'), isNull);
  });

  testWidgets('ct-Eingabe wird intern weiterhin als Euro gespeichert', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const ElectricityCostPage()),
    );
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(1), '1000');
    await tester.enterText(fields.at(2), '1');
    await tester.enterText(fields.at(3), '7');
    await tester.enterText(fields.at(4), '32,5');
    await tester.scrollUntilVisible(
      find.text('Kosten berechnen'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Kosten berechnen'));
    await tester.pumpAndSettle();

    final stored = (await CalculationHistoryStorage().load()).single;
    final inputs = stored.inputs as ElectricityCalculationInputs;
    expect(inputs.pricePerKwh, closeTo(0.325, 1e-12));
  });

  test('alter gespeicherter Euro-Wert wird als Cent angezeigt', () {
    expect(centsPerKwhFromEuros(0.325), 32.5);
  });

  testWidgets('Strompreis zeigt dauerhaft ct/kWh und konvertiert Altwerte', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const ElectricityCostPage(
          initialValues: ElectricityCalculationInputs(
            powerWatts: 1000,
            hoursPerDay: 1,
            daysPerWeek: 7,
            pricePerKwh: 0.325,
          ),
        ),
      ),
    );
    expect(find.text('ct/kWh'), findsOneWidget);
    final fields = tester.widgetList<TextFormField>(find.byType(TextFormField));
    expect(fields.last.controller!.text, '32,5');
  });

  testWidgets('alter Heiz-Energiepreis wird ebenfalls als ct/kWh angezeigt', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const HeatingCostPage(
          initialValues: HeatingCalculationInputs(
            yearlyConsumptionKwh: 18000,
            energyPricePerKwh: 0.12,
            monthlyBasePrice: 15,
          ),
        ),
      ),
    );
    expect(find.text('ct/kWh'), findsOneWidget);
    final energyPrice = tester.widget<AppNumberField>(
      find.byKey(const Key('heating-energy-price')),
    );
    expect(energyPrice.controller.text, '12,0');
  });

  test('3500 kWh zu 32,5 ct ergeben 1137,50 Euro', () {
    expect(3500 * eurosPerKwhFromCents(32.5), closeTo(1137.50, 1e-10));
  });
}
