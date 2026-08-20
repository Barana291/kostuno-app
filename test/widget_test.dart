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

    test('berechnet den angeforderten regelmäßigen Testfall', () {
      final result = calculateFuelCost(
        oneWayDistanceKm: 12.5,
        daysPerWeek: 5,
        consumptionLitersPer100Km: 8,
        fuelPricePerLiter: 2,
      );

      expect(result.costPerDay, 4);
      expect(result.weeklyCost, 20);
      expect(result.monthlyCost, closeTo(1040 / 12, 1e-10));
      expect(result.yearlyCost, 1040);
      expect(result.yearlyDistanceKm, 6500);
    });

    test('berechnet eine einmalige einfache Fahrt', () {
      final result = calculateOneTimeFuelCost(
        oneWayDistanceKm: 350,
        roundTrip: false,
        consumptionLitersPer100Km: 7.5,
        fuelPricePerLiter: 1.8,
      );

      expect(result.totalDistanceKm, 350);
      expect(result.fuelNeededLiters, 26.25);
      expect(result.totalCost, 47.25);
    });

    test('berechnet eine einmalige Hin- und Rückfahrt', () {
      final result = calculateOneTimeFuelCost(
        oneWayDistanceKm: 350,
        roundTrip: true,
        consumptionLitersPer100Km: 7.5,
        fuelPricePerLiter: 1.8,
      );

      expect(result.totalDistanceKm, 700);
      expect(result.fuelNeededLiters, 52.5);
      expect(result.totalCost, 94.5);
    });
  });
}
