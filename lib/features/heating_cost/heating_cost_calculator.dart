import 'package:kostencheck/features/heating_cost/heating_cost_result.dart';

HeatingCostResult calculateHeatingCost({
  required double yearlyConsumptionKwh,
  required double energyPricePerKwh,
  required double monthlyBasePrice,
  double? livingAreaSquareMeters,
}) {
  if (!yearlyConsumptionKwh.isFinite || yearlyConsumptionKwh <= 0) {
    throw ArgumentError('Der Jahresverbrauch muss größer als 0 sein.');
  }
  if (!energyPricePerKwh.isFinite || energyPricePerKwh <= 0) {
    throw ArgumentError('Der Energiepreis muss größer als 0 sein.');
  }
  if (!monthlyBasePrice.isFinite || monthlyBasePrice < 0) {
    throw ArgumentError('Der Grundpreis darf nicht negativ sein.');
  }
  if (livingAreaSquareMeters != null &&
      (!livingAreaSquareMeters.isFinite || livingAreaSquareMeters <= 0)) {
    throw ArgumentError('Die Wohnfläche muss größer als 0 sein.');
  }

  final yearlyConsumptionCost = yearlyConsumptionKwh * energyPricePerKwh;
  final yearlyBaseCost = monthlyBasePrice * 12;
  final yearlyTotalCost = yearlyConsumptionCost + yearlyBaseCost;

  return HeatingCostResult(
    yearlyConsumptionCost: yearlyConsumptionCost,
    yearlyBaseCost: yearlyBaseCost,
    monthlyTotalCost: yearlyTotalCost / 12,
    yearlyTotalCost: yearlyTotalCost,
    yearlyCostPerSquareMeter: livingAreaSquareMeters == null
        ? null
        : yearlyTotalCost / livingAreaSquareMeters,
  );
}
