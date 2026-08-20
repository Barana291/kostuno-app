import 'package:flutter/widgets.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:kostencheck/features/subscription_cost/subscription_item.dart';
import 'package:kostencheck/features/subscription_cost/subscription_storage.dart';
import 'package:kostencheck/features/total_costs/total_costs.dart';

class TotalCostsController extends ChangeNotifier {
  TotalCostsController({
    CalculationHistoryStorage? historyStorage,
    SubscriptionStorage? subscriptionStorage,
  }) : _historyStorage = historyStorage ?? CalculationHistoryStorage(),
       _subscriptionStorage = subscriptionStorage ?? SubscriptionStorage();
  final CalculationHistoryStorage _historyStorage;
  final SubscriptionStorage _subscriptionStorage;
  List<CalculationHistoryItem> history = const [];
  List<SubscriptionItem> subscriptions = const [];
  bool isLoading = true;
  TotalCosts get totals =>
      calculateTotalCosts(history: history, subscriptions: subscriptions);

  Future<void> load() async {
    final loadedHistory = await _historyStorage.load();
    final loadedSubscriptions = await _subscriptionStorage.load();
    history = loadedHistory;
    subscriptions = loadedSubscriptions;
    isLoading = false;
    notifyListeners();
  }

  Future<void> refresh() => load();

  Future<void> setHistoryIncluded(String id, bool included) async {
    final item = history.firstWhere((item) => item.id == id);
    await _historyStorage.update(item.copyWith(includeInTotal: included));
    await load();
  }

  Future<void> setSubscriptionIncluded(int index, bool included) async {
    final updated = [...subscriptions];
    updated[index] = updated[index].copyWith(includeInTotal: included);
    await _subscriptionStorage.save(updated);
    await load();
  }
}

class TotalCostsScope extends InheritedNotifier<TotalCostsController> {
  const TotalCostsScope({
    required TotalCostsController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);
  static TotalCostsController of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TotalCostsScope>()!.notifier!;
  static TotalCostsController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TotalCostsScope>()?.notifier;
}
