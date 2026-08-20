import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/core/theme/app_theme.dart';
import 'package:kostencheck/features/general_cost/general_cost_page.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/history/calculation_history_page.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:kostencheck/features/total_costs/total_costs.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  CalculationHistoryItem generalItem({
    GeneralCostPeriod period = GeneralCostPeriod.weekly,
    bool included = true,
  }) {
    final amount = period == GeneralCostPeriod.weekly ? 85.0 : 100.0;
    final yearly = yearlyCostForGeneral(amount, period);
    return CalculationHistoryItem(
      id: 'general-${period.name}',
      type: CalculationType.general,
      monthlyCost: costForPeriod(yearly, CostPeriod.month),
      yearlyCost: yearly,
      summary: '85,00 € · Pro Woche',
      createdAt: DateTime(2026),
      label: 'Wocheneinkauf',
      inputs: GeneralCalculationInputs(amount: amount, period: period),
      includeInTotal: included,
    );
  }

  group('Normalisierung sonstiger Kosten', () {
    test('85 Euro pro Woche', () {
      final yearly = yearlyCostForGeneral(85, GeneralCostPeriod.weekly);
      expect(yearly, 4420);
      expect(costForPeriod(yearly, CostPeriod.month), closeTo(368.3333, 1e-4));
      expect(costForPeriod(yearly, CostPeriod.day), closeTo(12.109589, 1e-6));
    });

    test('100 Euro pro Monat', () {
      expect(yearlyCostForGeneral(100, GeneralCostPeriod.monthly), 1200);
    });

    test('1200 Euro pro Jahr', () {
      expect(yearlyCostForGeneral(1200, GeneralCostPeriod.yearly), 1200);
    });

    test('10 Euro pro Tag', () {
      expect(yearlyCostForGeneral(10, GeneralCostPeriod.daily), 3650);
    });

    test('einmalig wird nie hochgerechnet oder aggregiert', () {
      final item = generalItem(period: GeneralCostPeriod.once);
      expect(yearlyCostForGeneral(100, GeneralCostPeriod.once), 0);
      expect(
        calculateTotalCosts(history: [item]).forPeriod(CostPeriod.year),
        0,
      );
    });

    test('nur aktivierte regelmäßige Position wird summiert', () {
      expect(
        calculateTotalCosts(
          history: [generalItem()],
        ).forPeriod(CostPeriod.year),
        4420,
      );
      expect(
        calculateTotalCosts(
          history: [generalItem(included: false)],
        ).forPeriod(CostPeriod.year),
        0,
      );
    });
  });

  group('Persistenz und UI', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('sonstige Kosten bleiben nach Neuladen erhalten', () async {
      await CalculationHistoryStorage().add(generalItem());
      final loaded = (await CalculationHistoryStorage().load()).single;
      final inputs = loaded.inputs as GeneralCalculationInputs;
      expect(loaded.type, CalculationType.general);
      expect(loaded.includeInTotal, isTrue);
      expect(inputs.amount, 85);
      expect(inputs.period, GeneralCostPeriod.weekly);
    });

    testWidgets('leere Bezeichnung und ungültiger Betrag werden abgelehnt', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const GeneralCostPage()),
      );
      await tester.enterText(
        find.byKey(const Key('general-cost-amount')),
        '-5',
      );
      await tester.tap(find.text('Kosten speichern'));
      await tester.pump();
      expect(find.text('Bitte eine Bezeichnung eingeben.'), findsOneWidget);
      expect(
        find.text('Bitte einen gültigen Betrag eingeben.'),
        findsOneWidget,
      );
      expect(await CalculationHistoryStorage().load(), isEmpty);
    });

    testWidgets('Betragseinheit ist bereits ohne Fokus sichtbar', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const GeneralCostPage()),
      );
      expect(find.text('€'), findsOneWidget);
    });

    testWidgets('85 Euro pro Woche werden aktiv im Verlauf gespeichert', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const GeneralCostPage()),
      );
      await tester.enterText(
        find.byKey(const Key('general-cost-label')),
        'Wocheneinkauf',
      );
      await tester.enterText(
        find.byKey(const Key('general-cost-amount')),
        '85,00',
      );
      await tester.tap(find.byKey(const Key('general-cost-period')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pro Woche').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kosten speichern'));
      await tester.pumpAndSettle();

      final stored = (await CalculationHistoryStorage().load()).single;
      final inputs = stored.inputs as GeneralCalculationInputs;
      expect(stored.includeInTotal, isTrue);
      expect(stored.yearlyCost, 4420);
      expect(inputs.period, GeneralCostPeriod.weekly);
    });

    testWidgets('einmalige Ausgabe wird gespeichert, aber nie aktiviert', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.light, home: const GeneralCostPage()),
      );
      await tester.enterText(
        find.byKey(const Key('general-cost-label')),
        'Reparatur',
      );
      await tester.enterText(
        find.byKey(const Key('general-cost-amount')),
        '250',
      );
      await tester.tap(find.byKey(const Key('general-cost-period')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Einmalig').last);
      await tester.pumpAndSettle();
      final toggle = tester.widget<CheckboxListTile>(
        find.byType(CheckboxListTile),
      );
      expect(toggle.onChanged, isNull);
      await tester.scrollUntilVisible(
        find.text('Kosten speichern'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Kosten speichern'));
      await tester.pumpAndSettle();

      final stored = (await CalculationHistoryStorage().load()).single;
      expect(stored.includeInTotal, isFalse);
      expect(stored.yearlyCost, 0);
      expect(
        (stored.inputs as GeneralCalculationInputs).period,
        GeneralCostPeriod.once,
      );
    });

    testWidgets(
      'Verlauf zeigt sonstige Kosten, Tageswert und inaktiven Status',
      (tester) async {
        await CalculationHistoryStorage().add(generalItem(included: false));
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: ThemeMode.dark,
            home: const CalculationHistoryPage(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Wocheneinkauf'), findsOneWidget);
        expect(find.text('Sonstige Kosten'), findsOneWidget);
        expect(find.text('Pro Tag'), findsOneWidget);
        expect(find.text('12,11 €'), findsOneWidget);
        final toggle = tester.widget<SwitchListTile>(
          find.byKey(const Key('include-in-total-general-weekly')),
        );
        expect(toggle.value, isFalse);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('Löschen entfernt sonstige Kosten aus der Persistenz', (
      tester,
    ) async {
      await CalculationHistoryStorage().add(generalItem());
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const CalculationHistoryPage(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Eintrag löschen'));
      await tester.pumpAndSettle();
      expect(await CalculationHistoryStorage().load(), isEmpty);
    });
  });
}
