import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/features/heating_cost/heating_cost_calculator.dart';

void main() {
  group('Heizkostenrechner', () {
    test('berechnet alle Heizkosten mit Wohnfläche korrekt', () {
      final result = calculateHeatingCost(
        yearlyConsumptionKwh: 18000,
        energyPricePerKwh: 0.12,
        monthlyBasePrice: 15,
        livingAreaSquareMeters: 90,
      );
      expect(result.yearlyConsumptionCost, 2160);
      expect(result.yearlyBaseCost, 180);
      expect(result.yearlyTotalCost, 2340);
      expect(result.monthlyTotalCost, 195);
      expect(result.yearlyCostPerSquareMeter, 26);
    });

    test('lässt Wohnfläche weg und akzeptiert Grundpreis null', () {
      final result = calculateHeatingCost(
        yearlyConsumptionKwh: 10000,
        energyPricePerKwh: 0.10,
        monthlyBasePrice: 0,
      );
      expect(result.yearlyTotalCost, 1000);
      expect(result.yearlyCostPerSquareMeter, isNull);
    });

    test('lehnt ungültige Eingaben ab', () {
      expect(
        () => calculateHeatingCost(
          yearlyConsumptionKwh: double.infinity,
          energyPricePerKwh: 0.12,
          monthlyBasePrice: 15,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateHeatingCost(
          yearlyConsumptionKwh: 0,
          energyPricePerKwh: 0.12,
          monthlyBasePrice: 15,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateHeatingCost(
          yearlyConsumptionKwh: 18000,
          energyPricePerKwh: 0,
          monthlyBasePrice: 15,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateHeatingCost(
          yearlyConsumptionKwh: 18000,
          energyPricePerKwh: 0.12,
          monthlyBasePrice: -1,
        ),
        throwsArgumentError,
      );
      expect(
        () => calculateHeatingCost(
          yearlyConsumptionKwh: 18000,
          energyPricePerKwh: 0.12,
          monthlyBasePrice: 15,
          livingAreaSquareMeters: 0,
        ),
        throwsArgumentError,
      );
    });
  });
}
