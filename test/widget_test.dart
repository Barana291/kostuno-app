import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/features/fuel_cost/fuel_cost_calculator.dart';

void main() {
  group('Fahrtkostenrechner', () {
    test('berechnet Fahrtkosten korrekt', () {
      final result = calculateFuelCost(
        oneWayDistanceKm: 10,
        daysPerWeek: 5,
        consumptionLitersPer100Km: 8.6,
        fuelPricePerLiter: 2.13,
      );

      expect(result.costPerDay, closeTo(3.6636, 0.0001));
      expect(result.weeklyCost, closeTo(18.318, 0.0001));
      expect(result.monthlyCost, closeTo(79.378, 0.001));
      expect(result.yearlyCost, closeTo(952.536, 0.001));
      expect(result.yearlyDistanceKm, 5200);
    });

    test('lehnt mehr als sieben Fahrtage ab', () {
      expect(
        () => calculateFuelCost(
          oneWayDistanceKm: 10,
          daysPerWeek: 8,
          consumptionLitersPer100Km: 8,
          fuelPricePerLiter: 2,
        ),
        throwsArgumentError,
      );
    });
  });
}
