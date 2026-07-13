class ElectricityCostResult {
  const ElectricityCostResult({
    required this.costPerUsageDay,
    required this.weeklyCost,
    required this.monthlyCost,
    required this.yearlyCost,
    required this.yearlyConsumptionKwh,
  });

  final double costPerUsageDay;
  final double weeklyCost;
  final double monthlyCost;
  final double yearlyCost;
  final double yearlyConsumptionKwh;
}
