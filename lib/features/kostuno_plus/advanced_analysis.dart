import 'package:kostencheck/features/total_costs/total_costs.dart';

class CostTypeAnalysis {
  const CostTypeAnalysis({
    required this.type,
    required this.entries,
    required this.yearlyCost,
    required this.share,
  });

  final CostType type;
  final List<TotalCostEntry> entries;
  final double yearlyCost;
  final double share;

  int get count => entries.length;
  TotalCostEntry get mostExpensive => entries.first;
  TotalCostEntry get leastExpensive => entries.last;
  double forPeriod(CostPeriod period) => costForPeriod(yearlyCost, period);
}

class AdvancedCostAnalysis {
  const AdvancedCostAnalysis({
    required this.entries,
    required this.totalYearlyCost,
    required this.byType,
  });

  final List<TotalCostEntry> entries;
  final double totalYearlyCost;
  final List<CostTypeAnalysis> byType;

  bool get isEmpty => entries.isEmpty;
  List<TotalCostEntry> get topFive => entries.take(5).toList();

  double shareFor(TotalCostEntry entry) =>
      totalYearlyCost <= 0 ? 0 : entry.yearlyCost / totalYearlyCost * 100;

  int rankFor(TotalCostEntry entry) =>
      entries.indexWhere((candidate) => candidate.id == entry.id) + 1;
}

AdvancedCostAnalysis createAdvancedAnalysis(TotalCosts totals) {
  final entries =
      totals.activeEntries.where((entry) => !entry.isOneTime).toList()
        ..sort((a, b) {
          final comparison = b.yearlyCost.compareTo(a.yearlyCost);
          return comparison != 0 ? comparison : a.id.compareTo(b.id);
        });
  final total = entries.fold<double>(0, (sum, entry) => sum + entry.yearlyCost);
  final grouped = <CostType, List<TotalCostEntry>>{};
  for (final entry in entries) {
    grouped.putIfAbsent(entry.type, () => []).add(entry);
  }
  final byType = [
    for (final group in grouped.entries)
      CostTypeAnalysis(
        type: group.key,
        entries: group.value,
        yearlyCost: group.value.fold(0, (sum, entry) => sum + entry.yearlyCost),
        share: total <= 0
            ? 0
            : group.value.fold<double>(
                    0,
                    (sum, entry) => sum + entry.yearlyCost,
                  ) /
                  total *
                  100,
      ),
  ]..sort((a, b) => b.yearlyCost.compareTo(a.yearlyCost));
  return AdvancedCostAnalysis(
    entries: entries,
    totalYearlyCost: total,
    byType: byType,
  );
}
