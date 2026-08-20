import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/subscription_cost/subscription_item.dart';

enum CostPeriod { day, week, month, year }

enum CostType { subscription, fuel, electricity, heating, general }

enum CostTypeFilter { all, subscriptions, fuel, electricity, heating, general }

const int daysPerYear = 365;
const int weeksPerYear = 52;
const int monthsPerYear = 12;

double costForPeriod(double yearlyCost, CostPeriod period) => switch (period) {
  CostPeriod.day => yearlyCost / daysPerYear,
  CostPeriod.week => yearlyCost / weeksPerYear,
  CostPeriod.month => yearlyCost / monthsPerYear,
  CostPeriod.year => yearlyCost,
};

double yearlyCostForGeneral(double amount, GeneralCostPeriod period) =>
    switch (period) {
      GeneralCostPeriod.once => 0,
      GeneralCostPeriod.daily => amount * daysPerYear,
      GeneralCostPeriod.weekly => amount * weeksPerYear,
      GeneralCostPeriod.monthly => amount * monthsPerYear,
      GeneralCostPeriod.yearly => amount,
    };

bool isOneTimeCost(CalculationHistoryItem item) {
  final inputs = item.inputs;
  return (inputs is GeneralCalculationInputs &&
          inputs.period == GeneralCostPeriod.once) ||
      (inputs is FuelCalculationInputs && inputs.tripType == TripType.oneTime);
}

double? oneTimeAmountFor(CalculationHistoryItem item) {
  final inputs = item.inputs;
  if (inputs is GeneralCalculationInputs) return inputs.amount;
  if (inputs is FuelCalculationInputs && inputs.tripType == TripType.oneTime) {
    final distance =
        inputs.oneWayDistanceKm *
        (inputs.oneTimeDirection == OneTimeTripDirection.roundTrip ? 2 : 1);
    return distance *
        inputs.consumptionLitersPer100Km /
        100 *
        inputs.fuelPricePerLiter;
  }
  return null;
}

class TotalCostEntry {
  const TotalCostEntry({
    required this.id,
    required this.label,
    required this.source,
    required this.yearlyCost,
    required this.includeInTotal,
    required this.type,
    this.isOneTime = false,
    this.oneTimeAmount,
    this.createdAt,
  });
  final String id;
  final String label;
  final String source;
  final double yearlyCost;
  final bool includeInTotal;
  final CostType type;
  final bool isOneTime;
  final double? oneTimeAmount;
  final DateTime? createdAt;

  double costFor(CostPeriod period) => costForPeriod(yearlyCost, period);
}

class TotalCosts {
  const TotalCosts(this.entries);
  final List<TotalCostEntry> entries;
  Iterable<TotalCostEntry> get activeEntries =>
      entries.where((entry) => entry.includeInTotal);
  bool get isEmpty => activeEntries.isEmpty;
  double forPeriod(CostPeriod period) =>
      activeEntries.fold(0, (total, entry) => total + entry.costFor(period));
}

TotalCosts filterTotalCosts(TotalCosts totals, CostTypeFilter filter) {
  if (filter == CostTypeFilter.all) return totals;
  final type = switch (filter) {
    CostTypeFilter.all => throw StateError('Alle Kosten benötigen keinen Typ.'),
    CostTypeFilter.subscriptions => CostType.subscription,
    CostTypeFilter.fuel => CostType.fuel,
    CostTypeFilter.electricity => CostType.electricity,
    CostTypeFilter.heating => CostType.heating,
    CostTypeFilter.general => CostType.general,
  };
  return TotalCosts(
    totals.entries.where((entry) => entry.type == type).toList(),
  );
}

TotalCosts calculateTotalCosts({
  Iterable<CalculationHistoryItem> history = const [],
  Iterable<SubscriptionItem> subscriptions = const [],
}) => TotalCosts([
  for (final item in history)
    TotalCostEntry(
      id: 'history:${item.id}',
      label: item.label ?? item.title,
      source: item.title,
      yearlyCost: item.yearlyCost,
      includeInTotal: item.includeInTotal && !isOneTimeCost(item),
      isOneTime: isOneTimeCost(item),
      oneTimeAmount: oneTimeAmountFor(item),
      createdAt: item.createdAt,
      type: switch (item.type) {
        CalculationType.fuel => CostType.fuel,
        CalculationType.electricity => CostType.electricity,
        CalculationType.heating => CostType.heating,
        CalculationType.general => CostType.general,
      },
    ),
  for (final indexed in subscriptions.indexed)
    TotalCostEntry(
      id: 'subscription:${indexed.$1}',
      label: indexed.$2.name,
      source: 'Abo-Kosten',
      yearlyCost: indexed.$2.yearlyCost,
      includeInTotal: indexed.$2.includeInTotal,
      type: CostType.subscription,
    ),
]);
