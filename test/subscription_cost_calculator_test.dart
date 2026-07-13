import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/features/subscription_cost/subscription_cost_calculator.dart';
import 'package:kostencheck/features/subscription_cost/subscription_item.dart';

void main() {
  group('Abo-Kostenrechner', () {
    test('berechnet monatliche und jährliche Abos korrekt', () {
      const subscriptions = [
        SubscriptionItem(
          name: 'Netflix',
          amount: 13.99,
          billingCycle: BillingCycle.monthly,
        ),
        SubscriptionItem(
          name: 'Cloud',
          amount: 119.88,
          billingCycle: BillingCycle.yearly,
        ),
      ];

      final result = calculateSubscriptionCosts(subscriptions);

      expect(result.monthlyCost, closeTo(23.98, 0.0001));
      expect(result.yearlyCost, closeTo(287.76, 0.0001));
      expect(result.fiveYearCost, closeTo(1438.80, 0.0001));
    });

    test('leere Liste ergibt Kosten von null', () {
      final result = calculateSubscriptionCosts([]);

      expect(result.monthlyCost, 0);
      expect(result.yearlyCost, 0);
      expect(result.fiveYearCost, 0);
    });
  });
}
