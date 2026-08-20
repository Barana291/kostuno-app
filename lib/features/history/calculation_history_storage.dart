import 'dart:convert';

import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CalculationHistoryStorage {
  static const String _storageKey = 'calculation_history_v1';
  static const int _maximumItems = 50;

  Future<List<CalculationHistoryItem>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final encodedHistory = preferences.getString(_storageKey);

    if (encodedHistory == null || encodedHistory.isEmpty) {
      return [];
    }

    try {
      final decodedData = jsonDecode(encodedHistory);

      if (decodedData is! List) {
        return [];
      }

      final items = decodedData
          .whereType<Map>()
          .map(
            (item) => CalculationHistoryItem.fromJson(
              Map<String, dynamic>.from(item),
            ),
          )
          .where((item) => item.id.isNotEmpty)
          .toList();

      items.sort(
        (first, second) => second.createdAt.compareTo(first.createdAt),
      );

      return items;
    } on FormatException {
      return [];
    }
  }

  Future<void> add(CalculationHistoryItem item) async {
    final items = await load();

    items.insert(0, item);

    final limitedItems = items.take(_maximumItems).toList();

    await _save(limitedItems);
  }

  Future<void> remove(String id) async {
    final items = await load();

    items.removeWhere((item) => item.id == id);

    await _save(items);
  }

  Future<void> update(CalculationHistoryItem updatedItem) async {
    final items = await load();
    final index = items.indexWhere((item) => item.id == updatedItem.id);
    if (index == -1) return;
    items[index] = updatedItem;
    await _save(items);
  }

  Future<void> replaceAll(Iterable<CalculationHistoryItem> items) =>
      _save(items.take(_maximumItems));

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_storageKey);
  }

  Future<void> _save(Iterable<CalculationHistoryItem> items) async {
    final encodedHistory = jsonEncode(
      items.map((item) => item.toJson()).toList(),
    );

    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_storageKey, encodedHistory);
  }
}
