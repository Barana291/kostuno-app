import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/features/total_costs/cost_analysis.dart';
import 'package:kostencheck/features/total_costs/total_costs.dart';

void main() {
  TotalCostEntry entry(
    String id,
    String label,
    double monthly, {
    String source = 'Sonstige Kosten',
    bool active = true,
  }) => TotalCostEntry(
    id: id,
    label: label,
    source: source,
    yearlyCost: monthly * 12,
    includeInTotal: active,
    type: CostType.general,
  );

  group('Sortierung', () {
    final entries = [
      entry('a', 'A', 100),
      entry('b', 'B', 300),
      entry('c', 'C', 50),
    ];

    test('sortiert höchste Kosten zuerst für den gewählten Zeitraum', () {
      for (final period in CostPeriod.values) {
        expect(
          sortCostEntries(
            entries,
            period: period,
            order: CostSortOrder.highestFirst,
          ).map((item) => item.label),
          ['B', 'A', 'C'],
        );
      }
    });

    test('sortiert niedrigste Kosten zuerst', () {
      expect(
        sortCostEntries(
          entries,
          period: CostPeriod.month,
          order: CostSortOrder.lowestFirst,
        ).map((item) => item.label),
        ['C', 'A', 'B'],
      );
    });

    test('sortiert Namen in beide Richtungen', () {
      expect(
        sortCostEntries(
          entries.reversed,
          period: CostPeriod.month,
          order: CostSortOrder.nameAscending,
        ).map((item) => item.label),
        ['A', 'B', 'C'],
      );
      expect(
        sortCostEntries(
          entries,
          period: CostPeriod.month,
          order: CostSortOrder.nameDescending,
        ).map((item) => item.label),
        ['C', 'B', 'A'],
      );
    });
  });

  group('Kostenanalyse', () {
    test('ermittelt größte Position, Anteil und Herkunft', () {
      final analysis = analyzeTotalCosts(
        TotalCosts([
          entry('fahrt', 'Arbeitsweg', 300, source: 'Fahrtkosten'),
          entry('strom', 'Strom', 100, source: 'Stromkosten'),
          entry('abo', 'Abos', 50, source: 'Abo-Kosten'),
        ]),
      );

      expect(analysis.totalYearlyCost, 5400);
      expect(analysis.largestEntry!.label, 'Arbeitsweg');
      expect(
        analysis.shareOfTotal(analysis.largestEntry!),
        closeTo(66.666666, 1e-5),
      );
      expect(analysis.yearlyBySource['Abo-Kosten'], 600);
    });

    test('ignoriert inaktive und einmalige Positionen', () {
      final analysis = analyzeTotalCosts(
        TotalCosts([
          entry('active', 'Aktiv', 100),
          entry('inactive', 'Inaktiv', 500, active: false),
          const TotalCostEntry(
            id: 'once',
            label: 'Einmalig',
            source: 'Sonstige Kosten',
            yearlyCost: 0,
            includeInTotal: false,
            isOneTime: true,
            oneTimeAmount: 600,
            type: CostType.general,
          ),
        ]),
      );
      expect(analysis.entries.map((item) => item.label), ['Aktiv']);
      expect(analysis.totalYearlyCost, 1200);
    });

    test('funktioniert mit keiner oder nur einer aktiven Position', () {
      expect(analyzeTotalCosts(const TotalCosts([])).isEmpty, isTrue);
      final analysis = analyzeTotalCosts(
        TotalCosts([entry('only', 'Einzig', 0.99)]),
      );
      expect(analysis.shareOfTotal(analysis.entries.single), 100);
      expect(analysis.totalYearlyCost, closeTo(11.88, 1e-10));
    });

    test('behält große Beträge intern präzise', () {
      final analysis = analyzeTotalCosts(
        TotalCosts([entry('large', 'Groß', 12500)]),
      );
      expect(analysis.totalYearlyCost, 150000);
    });
  });

  group('Was-wäre-wenn-Simulation', () {
    test('berechnet 5, 10 und 20 Prozent für 450 Euro monatlich', () {
      for (final expected in {5.0: 22.5, 10.0: 45.0, 20.0: 90.0}.entries) {
        final result = simulateSavings(
          yearlyCost: 450 * 12,
          percentage: expected.key,
        );
        expect(result.reductionFor(CostPeriod.month), expected.value);
      }
      final tenPercent = simulateSavings(yearlyCost: 5400, percentage: 10);
      expect(tenPercent.simulatedFor(CostPeriod.month), 405);
      expect(tenPercent.reductionFor(CostPeriod.year), 540);
    });

    test('Einzelposition verändert keine anderen Kosten', () {
      final result = simulateSavings(yearlyCost: 300 * 12, percentage: 10);
      expect(result.reductionFor(CostPeriod.month), 30);
      expect(result.simulatedFor(CostPeriod.month), 270);
    });

    test('validiert Prozentgrenzen und Dezimalwerte', () {
      expect(
        () => simulateSavings(yearlyCost: 100, percentage: 0),
        throwsArgumentError,
      );
      expect(
        () => simulateSavings(yearlyCost: 100, percentage: -1),
        throwsArgumentError,
      );
      expect(
        () => simulateSavings(yearlyCost: 100, percentage: 100.1),
        throwsArgumentError,
      );
      expect(
        simulateSavings(yearlyCost: 100, percentage: 100).simulatedYearly,
        0,
      );
      expect(
        simulateSavings(yearlyCost: 100, percentage: 12.5).reductionYearly,
        12.5,
      );
    });

    test('manueller Referenzfall bleibt von Einmalkosten getrennt', () {
      final totals = TotalCosts([
        entry('shopping', 'Wocheneinkauf', 400),
        entry('trip', 'Arbeitsweg', 300),
        entry('power', 'Strom', 120),
        entry('netflix', 'Netflix', 20),
        const TotalCostEntry(
          id: 'holiday',
          label: 'Urlaubsfahrt',
          source: 'Fahrtkosten',
          yearlyCost: 0,
          includeInTotal: false,
          isOneTime: true,
          oneTimeAmount: 180,
          type: CostType.fuel,
        ),
        const TotalCostEntry(
          id: 'washer',
          label: 'Waschmaschine',
          source: 'Sonstige Kosten',
          yearlyCost: 0,
          includeInTotal: false,
          isOneTime: true,
          oneTimeAmount: 600,
          type: CostType.general,
        ),
      ]);
      final analysis = analyzeTotalCosts(totals);
      expect(totals.forPeriod(CostPeriod.month), 840);
      expect(analysis.entries.map((item) => item.label), [
        'Wocheneinkauf',
        'Arbeitsweg',
        'Strom',
        'Netflix',
      ]);
      final simulation = simulateSavings(
        yearlyCost: analysis.totalYearlyCost,
        percentage: 10,
      );
      expect(simulation.reductionFor(CostPeriod.month), 84);
      expect(simulation.simulatedFor(CostPeriod.month), 756);
      expect(
        totals.entries
            .where((item) => item.isOneTime)
            .fold<double>(0, (sum, item) => sum + item.oneTimeAmount!),
        780,
      );
    });
  });
}
