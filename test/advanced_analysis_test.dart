import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/features/kostuno_plus/advanced_analysis.dart';
import 'package:kostencheck/features/total_costs/total_costs.dart';

void main() {
  TotalCostEntry entry(String id, double monthly, CostType type) =>
      TotalCostEntry(
        id: id,
        label: id,
        source: id,
        yearlyCost: monthly * 12,
        includeInTotal: true,
        type: type,
      );

  test('Kostenstruktur und Top-Kosten nutzen exakt die Gesamtkostenbasis', () {
    final totals = TotalCosts([
      entry('Arbeitsweg', 300, CostType.fuel),
      entry('Wocheneinkauf', 400, CostType.general),
      entry('Strom', 100, CostType.electricity),
      entry('Abos', 200, CostType.subscription),
    ]);
    final analysis = createAdvancedAnalysis(totals);
    expect(analysis.totalYearlyCost, 12000);
    expect(totals.forPeriod(CostPeriod.month), 1000);
    expect(analysis.topFive.map((item) => item.label), [
      'Wocheneinkauf',
      'Arbeitsweg',
      'Abos',
      'Strom',
    ]);
    expect(analysis.byType.map((item) => item.share), [40, 30, 20, 10]);
    expect(analysis.rankFor(analysis.entries.first), 1);
    expect(analysis.shareFor(analysis.entries.first), 40);
  });

  test(
    'Detailanalyse liefert Perioden, Anzahl, teuerste und günstigste Position',
    () {
      final analysis = createAdvancedAnalysis(
        TotalCosts([
          entry('Netflix', 20, CostType.subscription),
          entry('Spotify', 10, CostType.subscription),
          entry('Strom', 100, CostType.electricity),
        ]),
      );
      final subscriptions = analysis.byType.firstWhere(
        (item) => item.type == CostType.subscription,
      );
      expect(subscriptions.count, 2);
      expect(subscriptions.forPeriod(CostPeriod.month), 30);
      expect(subscriptions.forPeriod(CostPeriod.year), 360);
      expect(subscriptions.mostExpensive.label, 'Netflix');
      expect(subscriptions.leastExpensive.label, 'Spotify');
      expect(subscriptions.share, closeTo(23.076923, 1e-6));
    },
  );

  test('inaktive und einmalige Kosten fließen nicht in Analysen ein', () {
    final analysis = createAdvancedAnalysis(
      TotalCosts([
        entry('Aktiv', 100, CostType.general),
        const TotalCostEntry(
          id: 'inaktiv',
          label: 'Inaktiv',
          source: 'Sonstige Kosten',
          yearlyCost: 12000,
          includeInTotal: false,
          type: CostType.general,
        ),
        const TotalCostEntry(
          id: 'einmalig',
          label: 'Einmalig',
          source: 'Sonstige Kosten',
          yearlyCost: 0,
          includeInTotal: false,
          type: CostType.general,
          isOneTime: true,
          oneTimeAmount: 500,
        ),
      ]),
    );
    expect(analysis.entries.single.label, 'Aktiv');
    expect(analysis.totalYearlyCost, 1200);
  });
}
