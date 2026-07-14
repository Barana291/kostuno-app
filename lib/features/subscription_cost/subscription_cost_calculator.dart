import 'package:kostencheck/features/subscription_cost/subscription_item.dart';

class SubscriptionCostResult {
  const SubscriptionCostResult({
    required this.monthlyCost,
    required this.yearlyCost,
    required this.fiveYearCost,
  });

  final double monthlyCost;
  final double yearlyCost;
  final double fiveYearCost;
}

SubscriptionCostResult calculateSubscriptionCosts(
  Iterable<SubscriptionItem> subscriptions,
) {
  var monthlyCost = 0.0;

  for (final subscription in subscriptions) {
    if (!subscription.amount.isFinite || subscription.amount < 0) {
      throw ArgumentError(
        'Der Preis eines Abonnements darf nicht negativ sein.',
      );
    }

    monthlyCost += subscription.monthlyCost;
  }

  final yearlyCost = monthlyCost * 12;

  return SubscriptionCostResult(
    monthlyCost: monthlyCost,
    yearlyCost: yearlyCost,
    fiveYearCost: yearlyCost * 5,
  );
}
