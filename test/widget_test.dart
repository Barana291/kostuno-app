import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/main.dart';

void main() {
  test('Fahrtkosten werden korrekt berechnet', () {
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
}