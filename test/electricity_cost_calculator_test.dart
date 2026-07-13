import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/features/electricity_cost/electricity_cost_calculator.dart';

void main() {
  group('Stromkostenrechner', () {
    test('berechnet Stromkosten korrekt', () {
      final result = calculateElectricityCost(
        powerWatts: 1000,
        hoursPerDay: 2,
        daysPerWeek: 7,
        pricePerKwh: 0.40,
      );

      expect(result.costPerUsageDay, closeTo(0.80, 0.0001));
      expect(result.weeklyCost, closeTo(5.60, 0.0001));
      expect(result.yearlyCost, closeTo(291.20, 0.0001));
      expect(result.monthlyCost, closeTo(24.2667, 0.001));
      expect(result.yearlyConsumptionKwh, closeTo(728, 0.0001));
    });

    test('lehnt mehr als 24 Stunden Nutzung ab', () {
      expect(
        () => calculateElectricityCost(
          powerWatts: 1000,
          hoursPerDay: 25,
          daysPerWeek: 7,
          pricePerKwh: 0.40,
        ),
        throwsArgumentError,
      );
    });

    test('lehnt mehr als sieben Nutzungstage ab', () {
      expect(
        () => calculateElectricityCost(
          powerWatts: 1000,
          hoursPerDay: 2,
          daysPerWeek: 8,
          pricePerKwh: 0.40,
        ),
        throwsArgumentError,
      );
    });
  });
}
