enum BillingCycle { monthly, yearly }

class SubscriptionItem {
  const SubscriptionItem({
    required this.name,
    required this.amount,
    required this.billingCycle,
    this.includeInTotal = false,
  });

  final String name;
  final double amount;
  final BillingCycle billingCycle;
  final bool includeInTotal;

  SubscriptionItem copyWith({
    String? name,
    double? amount,
    BillingCycle? billingCycle,
    bool? includeInTotal,
  }) => SubscriptionItem(
    name: name ?? this.name,
    amount: amount ?? this.amount,
    billingCycle: billingCycle ?? this.billingCycle,
    includeInTotal: includeInTotal ?? this.includeInTotal,
  );

  double get monthlyCost {
    return switch (billingCycle) {
      BillingCycle.monthly => amount,
      BillingCycle.yearly => amount / 12,
    };
  }

  double get yearlyCost => monthlyCost * 12;

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'amount': amount,
      'billingCycle': billingCycle.name,
      'includeInTotal': includeInTotal,
    };
  }

  factory SubscriptionItem.fromJson(Map<String, dynamic> json) {
    final billingCycleName = json['billingCycle'] as String?;

    final billingCycle = BillingCycle.values.firstWhere(
      (cycle) => cycle.name == billingCycleName,
      orElse: () => BillingCycle.monthly,
    );

    return SubscriptionItem(
      name: json['name'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      billingCycle: billingCycle,
      includeInTotal: json['includeInTotal'] == true,
    );
  }
}
