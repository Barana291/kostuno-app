import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:kostencheck/features/subscription_cost/subscription_item.dart';
import 'package:kostencheck/features/subscription_cost/subscription_storage.dart';
import 'package:kostencheck/features/total_costs/total_costs.dart';
import 'package:kostencheck/features/total_costs/cost_analysis.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  CalculationHistoryItem history({
    String id = '1',
    double yearly = 1200,
    bool included = true,
  }) => CalculationHistoryItem(
    id: id,
    type: CalculationType.heating,
    monthlyCost: yearly / 12,
    yearlyCost: yearly,
    summary: 'Test',
    createdAt: DateTime(2026),
    includeInTotal: included,
  );

  test('keine aktiven Kosten ergeben null', () {
    final totals = calculateTotalCosts(history: [history(included: false)]);
    expect(totals.forPeriod(CostPeriod.year), 0);
  });

  test('aktive und inaktive Positionen werden korrekt normalisiert', () {
    final totals = calculateTotalCosts(
      history: [
        history(yearly: 1200),
        history(id: '2', included: false),
      ],
      subscriptions: const [
        SubscriptionItem(
          name: 'Abo',
          amount: 15,
          billingCycle: BillingCycle.monthly,
          includeInTotal: true,
        ),
      ],
    );
    expect(totals.forPeriod(CostPeriod.year), 1380);
    expect(totals.forPeriod(CostPeriod.month), 115);
    expect(totals.forPeriod(CostPeriod.week), closeTo(1380 / 52, 1e-10));
    expect(totals.forPeriod(CostPeriod.day), closeTo(1380 / 365, 1e-10));
  });

  test('große Dezimalwerte bleiben bis zur Anzeige präzise', () {
    final totals = calculateTotalCosts(history: [history(yearly: 1245830.405)]);
    expect(totals.forPeriod(CostPeriod.year), 1245830.405);
    expect(
      totals.forPeriod(CostPeriod.month),
      closeTo(103819.20041666667, 1e-9),
    );
  });

  test('Aktivieren, Deaktivieren und Löschen aktualisiert deterministisch', () {
    final inactive = history(included: false);
    expect(
      calculateTotalCosts(history: [inactive]).forPeriod(CostPeriod.month),
      0,
    );
    final active = inactive.copyWith(includeInTotal: true);
    expect(
      calculateTotalCosts(history: [active]).forPeriod(CostPeriod.month),
      100,
    );
    expect(
      calculateTotalCosts(
        history: [active.copyWith(includeInTotal: false)],
      ).forPeriod(CostPeriod.month),
      0,
    );
    expect(calculateTotalCosts().forPeriod(CostPeriod.month), 0);
  });

  test('manueller P0-Testfall ergibt die erwarteten Werte', () {
    final totals = calculateTotalCosts(
      history: [
        history(yearly: 240 * 12),
        history(id: 'strom', yearly: 1200),
      ],
      subscriptions: const [
        SubscriptionItem(
          name: 'Abo',
          amount: 15,
          billingCycle: BillingCycle.monthly,
          includeInTotal: true,
        ),
      ],
    );
    expect(totals.forPeriod(CostPeriod.month), 355);
    expect(totals.forPeriod(CostPeriod.year), 4260);
    expect(totals.forPeriod(CostPeriod.week), closeTo(81.923076923, 1e-8));
    expect(totals.forPeriod(CostPeriod.day), closeTo(11.671232877, 1e-8));
  });

  test('einmalige Fahrt wird nicht als laufende Ausgabe hochgerechnet', () {
    final oneTimeTrip = CalculationHistoryItem(
      id: 'urlaub',
      type: CalculationType.fuel,
      monthlyCost: 0,
      yearlyCost: 0,
      summary: 'Einmalige Fahrt',
      createdAt: DateTime(2026),
      includeInTotal: true,
      inputs: const FuelCalculationInputs(
        oneWayDistanceKm: 350,
        consumptionLitersPer100Km: 7.5,
        fuelPricePerLiter: 1.8,
        tripType: TripType.oneTime,
        oneTimeDirection: OneTimeTripDirection.roundTrip,
        fuelType: FuelType.diesel,
      ),
    );

    final totals = calculateTotalCosts(history: [oneTimeTrip]);
    expect(totals.forPeriod(CostPeriod.day), 0);
    expect(totals.forPeriod(CostPeriod.month), 0);
    expect(totals.entries.single.isOneTime, isTrue);
    expect(totals.entries.single.oneTimeAmount, 94.5);
  });

  test('filtert anhand fachlicher Kostenarten und berechnet neue Summen', () {
    final totals = calculateTotalCosts(
      history: [
        CalculationHistoryItem(
          id: 'fahrt',
          type: CalculationType.fuel,
          monthlyCost: 300,
          yearlyCost: 3600,
          summary: 'Arbeitsweg',
          createdAt: DateTime(2026),
          includeInTotal: true,
        ),
        CalculationHistoryItem(
          id: 'strom',
          type: CalculationType.electricity,
          monthlyCost: 50,
          yearlyCost: 600,
          summary: 'Trockner',
          createdAt: DateTime(2026),
          includeInTotal: true,
        ),
        CalculationHistoryItem(
          id: 'sonstige',
          type: CalculationType.general,
          monthlyCost: 400,
          yearlyCost: 4800,
          summary: 'Wocheneinkauf',
          createdAt: DateTime(2026),
          includeInTotal: true,
        ),
      ],
      subscriptions: const [
        SubscriptionItem(
          name: 'Netflix',
          amount: 20,
          billingCycle: BillingCycle.monthly,
          includeInTotal: true,
        ),
      ],
    );

    expect(
      filterTotalCosts(totals, CostTypeFilter.all).forPeriod(CostPeriod.month),
      770,
    );
    expect(
      filterTotalCosts(
        totals,
        CostTypeFilter.subscriptions,
      ).forPeriod(CostPeriod.month),
      20,
    );
    expect(
      filterTotalCosts(totals, CostTypeFilter.fuel).forPeriod(CostPeriod.month),
      300,
    );
    expect(
      filterTotalCosts(
        totals,
        CostTypeFilter.electricity,
      ).forPeriod(CostPeriod.month),
      50,
    );
    expect(
      filterTotalCosts(
        totals,
        CostTypeFilter.general,
      ).forPeriod(CostPeriod.month),
      400,
    );
    expect(
      filterTotalCosts(
        totals,
        CostTypeFilter.subscriptions,
      ).forPeriod(CostPeriod.day),
      closeTo(240 / 365, 1e-10),
    );
    expect(
      filterTotalCosts(
        totals,
        CostTypeFilter.subscriptions,
      ).forPeriod(CostPeriod.year),
      240,
    );
    expect(
      filterTotalCosts(
        totals,
        CostTypeFilter.general,
      ).forPeriod(CostPeriod.week),
      closeTo(4800 / 52, 1e-10),
    );
  });

  test('Kostenartenfilter trennt einmalige Fahrten ohne Hochrechnung', () {
    final totals = calculateTotalCosts(
      history: [
        CalculationHistoryItem(
          id: 'arbeit',
          type: CalculationType.fuel,
          monthlyCost: 300,
          yearlyCost: 3600,
          summary: 'Arbeitsweg',
          createdAt: DateTime(2026),
          includeInTotal: true,
        ),
        CalculationHistoryItem(
          id: 'urlaub',
          type: CalculationType.fuel,
          monthlyCost: 0,
          yearlyCost: 0,
          summary: 'Urlaubsfahrt',
          createdAt: DateTime(2026),
          inputs: const FuelCalculationInputs(
            oneWayDistanceKm: 100,
            consumptionLitersPer100Km: 10,
            fuelPricePerLiter: 9,
            tripType: TripType.oneTime,
            oneTimeDirection: OneTimeTripDirection.roundTrip,
          ),
        ),
      ],
    );
    final fuel = filterTotalCosts(totals, CostTypeFilter.fuel);
    expect(fuel.forPeriod(CostPeriod.month), 300);
    expect(
      fuel.entries.where((entry) => entry.isOneTime).single.oneTimeAmount,
      180,
    );
  });

  test('Abo-Filter und Sortierung arbeiten gemeinsam', () {
    final subscriptions = calculateTotalCosts(
      subscriptions: const [
        SubscriptionItem(
          name: 'Netflix',
          amount: 20,
          billingCycle: BillingCycle.monthly,
          includeInTotal: true,
        ),
        SubscriptionItem(
          name: 'Spotify',
          amount: 11,
          billingCycle: BillingCycle.monthly,
          includeInTotal: true,
        ),
        SubscriptionItem(
          name: 'Disney+',
          amount: 9,
          billingCycle: BillingCycle.monthly,
          includeInTotal: true,
        ),
      ],
    );
    final filtered = filterTotalCosts(
      subscriptions,
      CostTypeFilter.subscriptions,
    );
    expect(
      sortCostEntries(
        filtered.activeEntries,
        period: CostPeriod.month,
        order: CostSortOrder.highestFirst,
      ).map((entry) => entry.label),
      ['Netflix', 'Spotify', 'Disney+'],
    );
    expect(
      sortCostEntries(
        filtered.activeEntries,
        period: CostPeriod.month,
        order: CostSortOrder.lowestFirst,
      ).map((entry) => entry.label),
      ['Disney+', 'Spotify', 'Netflix'],
    );
  });

  group('Persistenzmigration', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('includeInTotal bleibt nach Neuladen erhalten', () async {
      await CalculationHistoryStorage().add(history());
      await SubscriptionStorage().save(const [
        SubscriptionItem(
          name: 'Abo',
          amount: 12.5,
          billingCycle: BillingCycle.monthly,
          includeInTotal: true,
        ),
      ]);
      expect(
        (await CalculationHistoryStorage().load()).single.includeInTotal,
        isTrue,
      );
      expect(
        (await SubscriptionStorage().load()).single.includeInTotal,
        isTrue,
      );
    });

    test('alte Datensätze bleiben erhalten und sind sicher inaktiv', () async {
      SharedPreferences.setMockInitialValues({
        'calculation_history_v1': jsonEncode([
          {
            'id': 'alt',
            'type': 'fuel',
            'monthlyCost': 10,
            'yearlyCost': 120,
            'summary': 'Alt',
            'createdAt': '2025-01-01T00:00:00.000',
          },
        ]),
        'subscriptions_v1': jsonEncode([
          {'name': 'Alt-Abo', 'amount': 10, 'billingCycle': 'monthly'},
        ]),
      });
      final oldHistory = await CalculationHistoryStorage().load();
      final oldSubscriptions = await SubscriptionStorage().load();
      expect(oldHistory.single.id, 'alt');
      expect(oldHistory.single.includeInTotal, isFalse);
      expect(oldSubscriptions.single.name, 'Alt-Abo');
      expect(oldSubscriptions.single.includeInTotal, isFalse);
    });
  });
}
