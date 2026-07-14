class HeatingCostResult {
  const HeatingCostResult({
    required this.yearlyConsumptionCost,
    required this.yearlyBaseCost,
    required this.monthlyTotalCost,
    required this.yearlyTotalCost,
    required this.yearlyCostPerSquareMeter,
  });

  final double yearlyConsumptionCost;
  final double yearlyBaseCost;
  final double monthlyTotalCost;
  final double yearlyTotalCost;
  final double? yearlyCostPerSquareMeter;
}
