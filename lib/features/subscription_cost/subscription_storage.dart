import 'dart:convert';
import 'package:kostencheck/features/subscription_cost/subscription_item.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SubscriptionStorage {
  static const String _storageKey = 'subscriptions_v1';

  Future<List<SubscriptionItem>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final encodedSubscriptions = preferences.getString(_storageKey);

    if (encodedSubscriptions == null || encodedSubscriptions.isEmpty) {
      return [];
    }

    try {
      final decodedData = jsonDecode(encodedSubscriptions);

      if (decodedData is! List) {
        return [];
      }

      return decodedData
          .whereType<Map>()
          .map(
            (item) =>
                SubscriptionItem.fromJson(Map<String, dynamic>.from(item)),
          )
          .where(
            (subscription) =>
                subscription.name.trim().isNotEmpty && subscription.amount > 0,
          )
          .toList();
    } on FormatException {
      return [];
    }
  }

  Future<void> save(Iterable<SubscriptionItem> subscriptions) async {
    final encodedSubscriptions = jsonEncode(
      subscriptions.map((subscription) => subscription.toJson()).toList(),
    );

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, encodedSubscriptions);
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_storageKey);
  }
}
