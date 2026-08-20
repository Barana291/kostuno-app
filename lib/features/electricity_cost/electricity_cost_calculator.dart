import 'package:kostencheck/features/electricity_cost/electricity_cost_result.dart';
export 'package:kostencheck/core/formatters/energy_price_units.dart';

ElectricityCostResult calculateElectricityCost({
  required double powerWatts,
  required double hoursPerDay,
  required double daysPerWeek,
  required double pricePerKwh,
}) {
  if (!powerWatts.isFinite || powerWatts <= 0) {
    throw ArgumentError('Die Leistung muss größer als 0 sein.');
  }

  if (!hoursPerDay.isFinite || hoursPerDay <= 0 || hoursPerDay > 24) {
    throw ArgumentError(
      'Die Nutzungsdauer muss zwischen 0 und 24 Stunden liegen.',
    );
  }

  if (!daysPerWeek.isFinite || daysPerWeek <= 0 || daysPerWeek > 7) {
    throw ArgumentError('Die Nutzungstage müssen zwischen 1 und 7 liegen.');
  }

  if (!pricePerKwh.isFinite || pricePerKwh <= 0) {
    throw ArgumentError('Der Strompreis muss größer als 0 sein.');
  }

  final powerKilowatts = powerWatts / 1000;
  final consumptionPerUsageDayKwh = powerKilowatts * hoursPerDay;
  final weeklyConsumptionKwh = consumptionPerUsageDayKwh * daysPerWeek;
  final yearlyConsumptionKwh = weeklyConsumptionKwh * 52;

  final costPerUsageDay = consumptionPerUsageDayKwh * pricePerKwh;
  final weeklyCost = weeklyConsumptionKwh * pricePerKwh;
  final yearlyCost = yearlyConsumptionKwh * pricePerKwh;
  final monthlyCost = yearlyCost / 12;

  return ElectricityCostResult(
    costPerUsageDay: costPerUsageDay,
    weeklyCost: weeklyCost,
    monthlyCost: monthlyCost,
    yearlyCost: yearlyCost,
    yearlyConsumptionKwh: yearlyConsumptionKwh,
  );
}
