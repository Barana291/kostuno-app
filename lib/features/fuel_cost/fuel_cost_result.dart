class FuelCostResult {
  const FuelCostResult({
    required this.costPerDay,
    required this.weeklyCost,
    required this.monthlyCost,
    required this.yearlyCost,
    required this.yearlyDistanceKm,
  });

  final double costPerDay;
  final double weeklyCost;
  final double monthlyCost;
  final double yearlyCost;
  final double yearlyDistanceKm;
}
