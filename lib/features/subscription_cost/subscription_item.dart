enum BillingCycle { monthly, yearly }

class SubscriptionItem {
  const SubscriptionItem({
    required this.name,
    required this.amount,
    required this.billingCycle,
  });

  final String name;
  final double amount;
  final BillingCycle billingCycle;

  double get monthlyCost {
    return switch (billingCycle) {
      BillingCycle.monthly => amount,
      BillingCycle.yearly => amount / 12,
    };
  }

  double get yearlyCost => monthlyCost * 12;
}
