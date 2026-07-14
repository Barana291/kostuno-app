import 'package:kostencheck/features/fuel_cost/fuel_cost_result.dart';

FuelCostResult calculateFuelCost({
  required double oneWayDistanceKm,
  required double daysPerWeek,
  required double consumptionLitersPer100Km,
  required double fuelPricePerLiter,
}) {
  if (!oneWayDistanceKm.isFinite || oneWayDistanceKm <= 0) {
    throw ArgumentError('Die Entfernung muss größer als 0 sein.');
  }

  if (!daysPerWeek.isFinite || daysPerWeek <= 0 || daysPerWeek > 7) {
    throw ArgumentError('Die Fahrtage müssen zwischen 1 und 7 liegen.');
  }

  if (!consumptionLitersPer100Km.isFinite || consumptionLitersPer100Km <= 0) {
    throw ArgumentError('Der Verbrauch muss größer als 0 sein.');
  }

  if (!fuelPricePerLiter.isFinite || fuelPricePerLiter <= 0) {
    throw ArgumentError('Der Kraftstoffpreis muss größer als 0 sein.');
  }

  final dailyDistanceKm = oneWayDistanceKm * 2;
  final weeklyDistanceKm = dailyDistanceKm * daysPerWeek;
  final yearlyDistanceKm = weeklyDistanceKm * 52;

  final costPerKm = consumptionLitersPer100Km / 100 * fuelPricePerLiter;

  final costPerDay = dailyDistanceKm * costPerKm;
  final weeklyCost = weeklyDistanceKm * costPerKm;
  final yearlyCost = yearlyDistanceKm * costPerKm;
  final monthlyCost = yearlyCost / 12;

  return FuelCostResult(
    costPerDay: costPerDay,
    weeklyCost: weeklyCost,
    monthlyCost: monthlyCost,
    yearlyCost: yearlyCost,
    yearlyDistanceKm: yearlyDistanceKm,
  );
}
