import 'package:kostencheck/features/total_costs/total_costs.dart';

enum CostSortOrder { highestFirst, lowestFirst, nameAscending, nameDescending }

List<TotalCostEntry> sortCostEntries(
  Iterable<TotalCostEntry> entries, {
  required CostPeriod period,
  required CostSortOrder order,
}) {
  final sorted = entries.toList();
  sorted.sort((a, b) {
    final comparison = switch (order) {
      CostSortOrder.highestFirst =>
        b.costFor(period).compareTo(a.costFor(period)),
      CostSortOrder.lowestFirst =>
        a.costFor(period).compareTo(b.costFor(period)),
      CostSortOrder.nameAscending => a.label.toLowerCase().compareTo(
        b.label.toLowerCase(),
      ),
      CostSortOrder.nameDescending => b.label.toLowerCase().compareTo(
        a.label.toLowerCase(),
      ),
    };
    return comparison != 0 ? comparison : a.id.compareTo(b.id);
  });
  return sorted;
}

List<TotalCostEntry> sortOneTimeEntries(
  Iterable<TotalCostEntry> entries, {
  required CostSortOrder order,
}) {
  final sorted = entries.toList();
  sorted.sort((a, b) {
    final comparison = switch (order) {
      CostSortOrder.highestFirst => (b.oneTimeAmount ?? 0).compareTo(
        a.oneTimeAmount ?? 0,
      ),
      CostSortOrder.lowestFirst => (a.oneTimeAmount ?? 0).compareTo(
        b.oneTimeAmount ?? 0,
      ),
      CostSortOrder.nameAscending => a.label.toLowerCase().compareTo(
        b.label.toLowerCase(),
      ),
      CostSortOrder.nameDescending => b.label.toLowerCase().compareTo(
        a.label.toLowerCase(),
      ),
    };
    return comparison != 0 ? comparison : a.id.compareTo(b.id);
  });
  return sorted;
}

class CostAnalysis {
  const CostAnalysis({required this.entries, required this.totalYearlyCost});

  final List<TotalCostEntry> entries;
  final double totalYearlyCost;

  bool get isEmpty => entries.isEmpty;
  TotalCostEntry? get largestEntry => entries.isEmpty ? null : entries.first;

  double shareOfTotal(TotalCostEntry entry) =>
      totalYearlyCost <= 0 ? 0 : entry.yearlyCost / totalYearlyCost * 100;

  Map<String, double> get yearlyBySource {
    final result = <String, double>{};
    for (final entry in entries) {
      result.update(
        entry.source,
        (value) => value + entry.yearlyCost,
        ifAbsent: () => entry.yearlyCost,
      );
    }
    return result;
  }
}

CostAnalysis analyzeTotalCosts(TotalCosts totals) {
  final entries = sortCostEntries(
    totals.activeEntries.where((entry) => !entry.isOneTime),
    period: CostPeriod.year,
    order: CostSortOrder.highestFirst,
  );
  return CostAnalysis(
    entries: entries,
    totalYearlyCost: entries.fold(0, (sum, entry) => sum + entry.yearlyCost),
  );
}

class SavingsSimulation {
  const SavingsSimulation({
    required this.percentage,
    required this.currentYearlyCost,
  });

  final double percentage;
  final double currentYearlyCost;

  double get reductionYearly => currentYearlyCost * percentage / 100;
  double get simulatedYearly => currentYearlyCost - reductionYearly;
  double reductionFor(CostPeriod period) =>
      costForPeriod(reductionYearly, period);
  double simulatedFor(CostPeriod period) =>
      costForPeriod(simulatedYearly, period);
}

SavingsSimulation simulateSavings({
  required double yearlyCost,
  required double percentage,
}) {
  if (!yearlyCost.isFinite || yearlyCost < 0) {
    throw ArgumentError('Die Kosten dürfen nicht negativ sein.');
  }
  if (!percentage.isFinite || percentage <= 0 || percentage > 100) {
    throw ArgumentError('Der Prozentsatz muss über 0 und höchstens 100 sein.');
  }
  return SavingsSimulation(
    percentage: percentage,
    currentYearlyCost: yearlyCost,
  );
}
