import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/features/subscription_cost/subscription_item.dart';

void main() {
  test('Abo kann als JSON gespeichert und wiederhergestellt werden', () {
    const original = SubscriptionItem(
      name: 'Netflix',
      amount: 13.99,
      billingCycle: BillingCycle.monthly,
    );

    final restored = SubscriptionItem.fromJson(original.toJson());

    expect(restored.name, 'Netflix');
    expect(restored.amount, 13.99);
    expect(restored.billingCycle, BillingCycle.monthly);
  });

  test('jährliches Abo wird korrekt wiederhergestellt', () {
    const original = SubscriptionItem(
      name: 'Cloud',
      amount: 119.88,
      billingCycle: BillingCycle.yearly,
    );

    final restored = SubscriptionItem.fromJson(original.toJson());

    expect(restored.name, 'Cloud');
    expect(restored.amount, 119.88);
    expect(restored.billingCycle, BillingCycle.yearly);
    expect(restored.monthlyCost, closeTo(9.99, 0.001));
  });
}
