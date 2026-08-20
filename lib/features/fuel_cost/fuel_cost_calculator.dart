import 'package:kostencheck/features/fuel_cost/fuel_cost_result.dart';

FuelForDistanceResult calculateFuelForDistance({
  required double distanceKm,
  required double consumptionLitersPer100Km,
  required double fuelPricePerLiter,
}) {
  if (!distanceKm.isFinite || distanceKm <= 0) {
    throw ArgumentError('Die Entfernung muss größer als 0 sein.');
  }
  if (!consumptionLitersPer100Km.isFinite || consumptionLitersPer100Km <= 0) {
    throw ArgumentError('Der Verbrauch muss größer als 0 sein.');
  }
  if (!fuelPricePerLiter.isFinite || fuelPricePerLiter <= 0) {
    throw ArgumentError('Der Kraftstoffpreis muss größer als 0 sein.');
  }
  final fuelNeededLiters = distanceKm * consumptionLitersPer100Km / 100;
  return FuelForDistanceResult(
    fuelNeededLiters: fuelNeededLiters,
    cost: fuelNeededLiters * fuelPricePerLiter,
  );
}

OneTimeFuelCostResult calculateOneTimeFuelCost({
  required double oneWayDistanceKm,
  required bool roundTrip,
  required double consumptionLitersPer100Km,
  required double fuelPricePerLiter,
}) {
  final totalDistanceKm = oneWayDistanceKm * (roundTrip ? 2 : 1);
  final usage = calculateFuelForDistance(
    distanceKm: totalDistanceKm,
    consumptionLitersPer100Km: consumptionLitersPer100Km,
    fuelPricePerLiter: fuelPricePerLiter,
  );
  return OneTimeFuelCostResult(
    totalDistanceKm: totalDistanceKm,
    fuelNeededLiters: usage.fuelNeededLiters,
    totalCost: usage.cost,
  );
}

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

  final dailyUsage = calculateFuelForDistance(
    distanceKm: dailyDistanceKm,
    consumptionLitersPer100Km: consumptionLitersPer100Km,
    fuelPricePerLiter: fuelPricePerLiter,
  );
  final costPerDay = dailyUsage.cost;
  final weeklyCost = costPerDay * daysPerWeek;
  final yearlyCost = weeklyCost * 52;
  final monthlyCost = yearlyCost / 12;

  return FuelCostResult(
    costPerDay: costPerDay,
    weeklyCost: weeklyCost,
    monthlyCost: monthlyCost,
    yearlyCost: yearlyCost,
    yearlyDistanceKm: yearlyDistanceKm,
  );
}
