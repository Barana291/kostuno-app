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

class OneTimeFuelCostResult {
  const OneTimeFuelCostResult({
    required this.totalDistanceKm,
    required this.fuelNeededLiters,
    required this.totalCost,
  });

  final double totalDistanceKm;
  final double fuelNeededLiters;
  final double totalCost;
}

class FuelForDistanceResult {
  const FuelForDistanceResult({
    required this.fuelNeededLiters,
    required this.cost,
  });

  final double fuelNeededLiters;
  final double cost;
}
