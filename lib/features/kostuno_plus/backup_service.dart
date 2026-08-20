import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:kostencheck/core/theme/theme_mode_storage.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:kostencheck/features/subscription_cost/subscription_item.dart';
import 'package:kostencheck/features/subscription_cost/subscription_storage.dart';

class KostunoBackupException implements Exception {
  const KostunoBackupException(this.message);
  final String message;

  @override
  String toString() => message;
}

class KostunoBackupData {
  const KostunoBackupData({
    required this.history,
    required this.subscriptions,
    required this.themeMode,
  });

  final List<CalculationHistoryItem> history;
  final List<SubscriptionItem> subscriptions;
  final ThemeMode themeMode;
}

class KostunoBackupService {
  KostunoBackupService({
    CalculationHistoryStorage? historyStorage,
    SubscriptionStorage? subscriptionStorage,
    ThemeModeStorage? themeStorage,
  }) : _historyStorage = historyStorage ?? CalculationHistoryStorage(),
       _subscriptionStorage = subscriptionStorage ?? SubscriptionStorage(),
       _themeStorage = themeStorage ?? ThemeModeStorage();

  static const format = 'kostuno-backup';
  static const schemaVersion = 1;

  final CalculationHistoryStorage _historyStorage;
  final SubscriptionStorage _subscriptionStorage;
  final ThemeModeStorage _themeStorage;

  Future<String> createBackup({
    required String appVersion,
    DateTime? createdAt,
  }) async {
    final history = await _historyStorage.load();
    final subscriptions = await _subscriptionStorage.load();
    final themeMode = await _themeStorage.load();
    return jsonEncode({
      'format': format,
      'schemaVersion': schemaVersion,
      'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
      'appVersion': appVersion,
      'data': {
        'history': history.map((item) => item.toJson()).toList(),
        'subscriptions': subscriptions.map((item) => item.toJson()).toList(),
        'settings': {'themeMode': themeMode.name},
      },
    });
  }

  KostunoBackupData decodeAndValidate(String encoded) {
    dynamic decoded;
    try {
      decoded = jsonDecode(encoded);
    } on FormatException {
      throw const KostunoBackupException('Backup enthält kein gültiges JSON.');
    }
    if (decoded is! Map) {
      throw const KostunoBackupException('Backup hat ein ungültiges Format.');
    }
    final root = Map<String, dynamic>.from(decoded);
    if (root['format'] != format) {
      throw const KostunoBackupException('Datei ist kein Kostuno-Backup.');
    }
    if (root['schemaVersion'] != schemaVersion) {
      throw const KostunoBackupException(
        'Backup-Version wird nicht unterstützt.',
      );
    }
    final rawData = root['data'];
    if (rawData is! Map) {
      throw const KostunoBackupException('Backup-Daten fehlen.');
    }
    final data = Map<String, dynamic>.from(rawData);
    final history = _validateHistory(data['history']);
    final subscriptions = _validateSubscriptions(data['subscriptions']);
    final rawSettings = data['settings'];
    final settings = rawSettings is Map
        ? Map<String, dynamic>.from(rawSettings)
        : const <String, dynamic>{};
    final themeMode = ThemeMode.values.firstWhere(
      (mode) => mode.name == settings['themeMode'],
      orElse: () => ThemeMode.system,
    );
    return KostunoBackupData(
      history: history,
      subscriptions: subscriptions,
      themeMode: themeMode,
    );
  }

  List<CalculationHistoryItem> _validateHistory(dynamic rawHistory) {
    if (rawHistory == null) return [];
    if (rawHistory is! List) {
      throw const KostunoBackupException('Verlauf hat ein ungültiges Format.');
    }
    return [
      for (final raw in rawHistory)
        if (raw is Map)
          _validateHistoryItem(Map<String, dynamic>.from(raw))
        else
          throw const KostunoBackupException('Verlaufseintrag ist ungültig.'),
    ];
  }

  CalculationHistoryItem _validateHistoryItem(Map<String, dynamic> json) {
    if (json['id'] is! String ||
        (json['id'] as String).isEmpty ||
        json['type'] is! String ||
        !CalculationType.values.any((type) => type.name == json['type']) ||
        json['monthlyCost'] is! num ||
        json['yearlyCost'] is! num ||
        json['summary'] is! String ||
        json['createdAt'] is! String ||
        DateTime.tryParse(json['createdAt'] as String) == null) {
      throw const KostunoBackupException('Verlaufseintrag ist unvollständig.');
    }
    final monthly = (json['monthlyCost'] as num).toDouble();
    final yearly = (json['yearlyCost'] as num).toDouble();
    if (!monthly.isFinite || monthly < 0 || !yearly.isFinite || yearly < 0) {
      throw const KostunoBackupException(
        'Verlaufseintrag enthält ungültige Kosten.',
      );
    }
    return CalculationHistoryItem.fromJson(json);
  }

  List<SubscriptionItem> _validateSubscriptions(dynamic rawSubscriptions) {
    if (rawSubscriptions == null) return [];
    if (rawSubscriptions is! List) {
      throw const KostunoBackupException(
        'Abonnements haben ein ungültiges Format.',
      );
    }
    return [
      for (final raw in rawSubscriptions)
        if (raw is Map)
          _validateSubscription(Map<String, dynamic>.from(raw))
        else
          throw const KostunoBackupException('Abonnement ist ungültig.'),
    ];
  }

  SubscriptionItem _validateSubscription(Map<String, dynamic> json) {
    if (json['name'] is! String ||
        (json['name'] as String).trim().isEmpty ||
        json['amount'] is! num ||
        !BillingCycle.values.any(
          (cycle) => cycle.name == json['billingCycle'],
        )) {
      throw const KostunoBackupException('Abonnement ist unvollständig.');
    }
    final amount = (json['amount'] as num).toDouble();
    if (!amount.isFinite || amount <= 0) {
      throw const KostunoBackupException(
        'Abonnement enthält ungültige Kosten.',
      );
    }
    return SubscriptionItem.fromJson(json);
  }

  Future<void> restore(KostunoBackupData data) async {
    final previous = KostunoBackupData(
      history: await _historyStorage.load(),
      subscriptions: await _subscriptionStorage.load(),
      themeMode: await _themeStorage.load(),
    );
    try {
      await _historyStorage.replaceAll(data.history);
      await _subscriptionStorage.save(data.subscriptions);
      await _themeStorage.save(data.themeMode);
    } catch (_) {
      await _historyStorage.replaceAll(previous.history);
      await _subscriptionStorage.save(previous.subscriptions);
      await _themeStorage.save(previous.themeMode);
      rethrow;
    }
  }
}
