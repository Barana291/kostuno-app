import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/core/theme/theme_mode_storage.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:kostencheck/features/kostuno_plus/backup_service.dart';
import 'package:kostencheck/features/subscription_cost/subscription_item.dart';
import 'package:kostencheck/features/subscription_cost/subscription_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MemoryHistoryStorage extends CalculationHistoryStorage {
  _MemoryHistoryStorage(this.items);
  List<CalculationHistoryItem> items;

  @override
  Future<List<CalculationHistoryItem>> load() async => [...items];

  @override
  Future<void> replaceAll(Iterable<CalculationHistoryItem> replacement) async {
    items = replacement.toList();
  }
}

class _FailOnceSubscriptionStorage extends SubscriptionStorage {
  _FailOnceSubscriptionStorage(this.items);
  List<SubscriptionItem> items;
  bool _shouldFail = true;

  @override
  Future<List<SubscriptionItem>> load() async => [...items];

  @override
  Future<void> save(Iterable<SubscriptionItem> replacement) async {
    if (_shouldFail) {
      _shouldFail = false;
      throw StateError('simulierter Schreibfehler');
    }
    items = replacement.toList();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => SharedPreferences.setMockInitialValues({}));

  CalculationHistoryItem recurringTrip() => CalculationHistoryItem(
    id: 'trip',
    type: CalculationType.fuel,
    monthlyCost: 300,
    yearlyCost: 3600,
    summary: 'Arbeitsweg',
    label: 'Arbeitsweg',
    createdAt: DateTime(2026, 8, 20),
    includeInTotal: true,
    inputs: const FuelCalculationInputs(
      oneWayDistanceKm: 20,
      daysPerWeek: 5,
      consumptionLitersPer100Km: 7,
      fuelPricePerLiter: 1.8,
      fuelType: FuelType.superE10,
    ),
  );

  CalculationHistoryItem oneTimeTrip() => CalculationHistoryItem(
    id: 'holiday',
    type: CalculationType.fuel,
    monthlyCost: 0,
    yearlyCost: 0,
    summary: 'Urlaubsfahrt',
    label: 'Urlaubsfahrt',
    createdAt: DateTime(2026, 8, 21),
    inputs: const FuelCalculationInputs(
      oneWayDistanceKm: 100,
      consumptionLitersPer100Km: 10,
      fuelPricePerLiter: 0.9,
      tripType: TripType.oneTime,
      oneTimeDirection: OneTimeTripDirection.roundTrip,
      fuelType: FuelType.diesel,
    ),
  );

  test('Backup enthält Format, Schema und alle relevanten Daten', () async {
    await CalculationHistoryStorage().replaceAll([
      recurringTrip(),
      oneTimeTrip(),
      CalculationHistoryItem(
        id: 'power',
        type: CalculationType.electricity,
        monthlyCost: 50,
        yearlyCost: 600,
        summary: 'Trockner',
        createdAt: DateTime(2026),
        includeInTotal: true,
      ),
    ]);
    await SubscriptionStorage().save(const [
      SubscriptionItem(
        name: 'Netflix',
        amount: 20,
        billingCycle: BillingCycle.monthly,
        includeInTotal: true,
      ),
    ]);
    await ThemeModeStorage().save(ThemeMode.dark);

    final encoded = await KostunoBackupService().createBackup(
      appVersion: '1.0.0+2',
      createdAt: DateTime(2026, 8, 22),
    );
    final json = jsonDecode(encoded) as Map<String, dynamic>;
    expect(json['format'], KostunoBackupService.format);
    expect(json['schemaVersion'], KostunoBackupService.schemaVersion);
    expect(json['createdAt'], '2026-08-22T00:00:00.000');
    expect(json['appVersion'], '1.0.0+2');
    final data = json['data'] as Map<String, dynamic>;
    expect(data['history'], hasLength(3));
    expect(data['subscriptions'], hasLength(1));
    expect((data['settings'] as Map)['themeMode'], 'dark');
  });

  test('leerer Datenbestand erzeugt ein gültiges Backup', () async {
    final service = KostunoBackupService();
    final backup = service.decodeAndValidate(
      await service.createBackup(appVersion: 'test'),
    );
    expect(backup.history, isEmpty);
    expect(backup.subscriptions, isEmpty);
  });

  test(
    'Backup-Roundtrip stellt Typen, Einmalkosten und Einstellungen her',
    () async {
      final history = [recurringTrip(), oneTimeTrip()];
      const subscriptions = [
        SubscriptionItem(
          name: 'Netflix',
          amount: 20,
          billingCycle: BillingCycle.monthly,
          includeInTotal: true,
        ),
      ];
      final historyStorage = CalculationHistoryStorage();
      final subscriptionStorage = SubscriptionStorage();
      final themeStorage = ThemeModeStorage();
      await historyStorage.replaceAll(history);
      await subscriptionStorage.save(subscriptions);
      await themeStorage.save(ThemeMode.dark);
      final service = KostunoBackupService();
      final encoded = await service.createBackup(appVersion: 'test');

      await historyStorage.clear();
      await subscriptionStorage.clear();
      await themeStorage.save(ThemeMode.light);
      await service.restore(service.decodeAndValidate(encoded));

      final restoredHistory = await historyStorage.load();
      expect(
        {for (final item in restoredHistory) item.id: item.toJson()},
        {for (final item in history) item.id: item.toJson()},
      );
      expect(
        (await subscriptionStorage.load())
            .map((item) => item.toJson())
            .toList(),
        subscriptions.map((item) => item.toJson()).toList(),
      );
      expect(await themeStorage.load(), ThemeMode.dark);
    },
  );

  test(
    'optionale Felder dürfen fehlen und unbekannte Felder werden ignoriert',
    () {
      final encoded = jsonEncode({
        'format': KostunoBackupService.format,
        'schemaVersion': 1,
        'futureField': true,
        'data': {
          'history': [
            {
              'id': 'legacy',
              'type': 'general',
              'monthlyCost': 10,
              'yearlyCost': 120,
              'summary': 'Alt',
              'createdAt': '2026-01-01T00:00:00.000',
            },
          ],
          'subscriptions': <dynamic>[],
        },
      });
      final data = KostunoBackupService().decodeAndValidate(encoded);
      expect(data.history.single.id, 'legacy');
      expect(data.history.single.includeInTotal, isFalse);
      expect(data.themeMode, ThemeMode.system);
    },
  );

  for (final invalid in [
    'not-json',
    jsonEncode({'format': 'other', 'schemaVersion': 1, 'data': {}}),
    jsonEncode({
      'format': KostunoBackupService.format,
      'schemaVersion': 99,
      'data': {},
    }),
    jsonEncode({
      'format': KostunoBackupService.format,
      'schemaVersion': 1,
      'data': {'history': 'wrong'},
    }),
  ]) {
    test('ungültiges Backup verändert bestehende Daten nicht', () async {
      await CalculationHistoryStorage().replaceAll([recurringTrip()]);
      expect(
        () => KostunoBackupService().decodeAndValidate(invalid),
        throwsA(isA<KostunoBackupException>()),
      );
      expect((await CalculationHistoryStorage().load()).single.id, 'trip');
    });
  }

  test('großer Datenbestand wird vollständig validiert', () {
    final history = [
      for (var index = 0; index < 50; index++)
        {
          'id': '$index',
          'type': 'general',
          'monthlyCost': index + 1,
          'yearlyCost': (index + 1) * 12,
          'summary': 'Eintrag $index',
          'createdAt': '2026-01-01T00:00:00.000',
        },
    ];
    final data = KostunoBackupService().decodeAndValidate(
      jsonEncode({
        'format': KostunoBackupService.format,
        'schemaVersion': 1,
        'data': {'history': history, 'subscriptions': <dynamic>[]},
      }),
    );
    expect(data.history, hasLength(50));
  });

  test('Schreibfehler stellt den vorherigen Zustand wieder her', () async {
    final previousHistory = recurringTrip();
    const previousSubscription = SubscriptionItem(
      name: 'Alt',
      amount: 10,
      billingCycle: BillingCycle.monthly,
    );
    final historyStorage = _MemoryHistoryStorage([previousHistory]);
    final subscriptionStorage = _FailOnceSubscriptionStorage([
      previousSubscription,
    ]);
    final service = KostunoBackupService(
      historyStorage: historyStorage,
      subscriptionStorage: subscriptionStorage,
    );
    await expectLater(
      service.restore(
        KostunoBackupData(
          history: [oneTimeTrip()],
          subscriptions: const [
            SubscriptionItem(
              name: 'Neu',
              amount: 20,
              billingCycle: BillingCycle.monthly,
            ),
          ],
          themeMode: ThemeMode.dark,
        ),
      ),
      throwsStateError,
    );
    expect(historyStorage.items.single.id, previousHistory.id);
    expect(subscriptionStorage.items.single.name, previousSubscription.name);
  });
}
