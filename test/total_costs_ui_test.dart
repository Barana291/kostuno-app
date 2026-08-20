import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/app.dart';
import 'package:kostencheck/core/theme/app_theme_controller.dart';
import 'package:kostencheck/core/theme/app_theme.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:kostencheck/features/subscription_cost/subscription_item.dart';
import 'package:kostencheck/features/subscription_cost/subscription_storage.dart';
import 'package:kostencheck/features/total_costs/total_costs_page.dart';
import 'package:kostencheck/features/total_costs/total_costs_controller.dart';
import 'package:kostencheck/features/total_costs/savings_potential_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Startseite zeigt den erklärenden Gesamtkosten-Empty-State', (
    tester,
  ) async {
    await tester.pumpWidget(const KostenCheckApp());
    await tester.pumpAndSettle();
    expect(find.text('Noch keine Gesamtkosten'), findsOneWidget);
    expect(find.text('Kosten hinzufügen'), findsOneWidget);
  });

  testWidgets('Gesamtkosten und Zeitraumdetails sind sichtbar', (tester) async {
    await CalculationHistoryStorage().add(
      CalculationHistoryItem(
        id: 'fahrt',
        type: CalculationType.fuel,
        monthlyCost: 240,
        yearlyCost: 2880,
        summary: 'Arbeitsweg',
        label: 'Fahrt zur Arbeit',
        createdAt: DateTime(2026),
        includeInTotal: true,
      ),
    );
    await tester.pumpWidget(const KostenCheckApp());
    await tester.pumpAndSettle();
    expect(find.text('Meine Gesamtkosten'), findsOneWidget);
    expect(find.text('240,00 €'), findsOneWidget);

    await tester.tap(find.byKey(const Key('total-costs-overview')));
    await tester.pumpAndSettle();
    expect(find.byType(TotalCostsPage), findsOneWidget);
    expect(find.text('Fahrt zur Arbeit'), findsOneWidget);
    expect(find.textContaining('240,00'), findsWidgets);
    await tester.tap(find.text('Jahr'));
    await tester.pump();
    expect(find.textContaining('2.880,00'), findsWidgets);
  });

  testWidgets('Gesamtkosten funktionieren im dunklen Theme', (tester) async {
    final themeController = AppThemeController(initialMode: ThemeMode.dark);
    addTearDown(themeController.dispose);
    await tester.pumpWidget(KostenCheckApp(themeController: themeController));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Noch keine Gesamtkosten'), findsOneWidget);
  });

  testWidgets('sortiert laufende und zeigt einmalige Kosten separat', (
    tester,
  ) async {
    final storage = CalculationHistoryStorage();
    await storage.add(
      CalculationHistoryItem(
        id: 'a',
        type: CalculationType.general,
        monthlyCost: 100,
        yearlyCost: 1200,
        summary: 'A',
        label: 'Kosten A',
        createdAt: DateTime(2026, 8, 12),
        includeInTotal: true,
      ),
    );
    await storage.add(
      CalculationHistoryItem(
        id: 'b',
        type: CalculationType.general,
        monthlyCost: 300,
        yearlyCost: 3600,
        summary: 'B',
        label: 'Kosten B',
        createdAt: DateTime(2026, 8, 13),
        includeInTotal: true,
      ),
    );
    await storage.add(
      CalculationHistoryItem(
        id: 'once',
        type: CalculationType.general,
        monthlyCost: 0,
        yearlyCost: 0,
        summary: 'Einmalig',
        label: 'Waschmaschine',
        createdAt: DateTime(2026, 8, 14),
        inputs: const GeneralCalculationInputs(
          amount: 600,
          period: GeneralCostPeriod.once,
        ),
      ),
    );
    await tester.pumpWidget(const KostenCheckApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('total-costs-overview')));
    await tester.pumpAndSettle();

    expect(find.text('Waschmaschine'), findsNothing);
    final highB = tester
        .getTopLeft(find.byKey(const Key('total-entry-history:b')))
        .dy;
    final highA = tester
        .getTopLeft(find.byKey(const Key('total-entry-history:a')))
        .dy;
    expect(highB, lessThan(highA));

    await tester.tap(find.byKey(const Key('total-cost-sort')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Niedrigste zuerst').last);
    await tester.pumpAndSettle();
    final lowA = tester
        .getTopLeft(find.byKey(const Key('total-entry-history:a')))
        .dy;
    final lowB = tester
        .getTopLeft(find.byKey(const Key('total-entry-history:b')))
        .dy;
    expect(lowA, lessThan(lowB));

    await tester.tap(find.byKey(const Key('show-one-time-costs')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Waschmaschine'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Waschmaschine'), findsOneWidget);
    expect(find.text('600,00\u00a0€'), findsWidgets);
    expect(find.textContaining('14.08.2026'), findsOneWidget);
    expect(find.textContaining('400,00'), findsWidgets);
  });

  testWidgets('Sparpotenzial simuliert Gesamt- und Einzelposition lokal', (
    tester,
  ) async {
    final storage = CalculationHistoryStorage();
    for (final item in [
      CalculationHistoryItem(
        id: 'fahrt',
        type: CalculationType.fuel,
        monthlyCost: 300,
        yearlyCost: 3600,
        summary: 'Arbeitsweg',
        label: 'Arbeitsweg',
        createdAt: DateTime(2026),
        includeInTotal: true,
      ),
      CalculationHistoryItem(
        id: 'strom',
        type: CalculationType.electricity,
        monthlyCost: 100,
        yearlyCost: 1200,
        summary: 'Strom',
        label: 'Strom',
        createdAt: DateTime(2026),
        includeInTotal: true,
      ),
      CalculationHistoryItem(
        id: 'sonstige',
        type: CalculationType.general,
        monthlyCost: 50,
        yearlyCost: 600,
        summary: 'Sonstige',
        label: 'Sonstige',
        createdAt: DateTime(2026),
        includeInTotal: true,
      ),
    ]) {
      await storage.add(item);
    }
    await tester.pumpWidget(const KostenCheckApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('total-costs-overview')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('open-savings-potential')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.drag(find.byType(ListView), const Offset(0, -120));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-savings-potential')));
    await tester.pumpAndSettle();

    expect(find.byType(SavingsPotentialPage), findsOneWidget);
    expect(find.text('Arbeitsweg'), findsWidgets);
    expect(find.textContaining('66,7 %'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Weniger pro Monat'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('45,00\u00a0€'), findsOneWidget);
    expect(find.text('405,00\u00a0€'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Einzelposition'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Einzelposition'));
    await tester.pumpAndSettle();
    expect(find.text('30,00\u00a0€'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Kostenartenfilter filtert Liste und laufende Summe gemeinsam', (
    tester,
  ) async {
    final historyStorage = CalculationHistoryStorage();
    for (final item in [
      CalculationHistoryItem(
        id: 'fahrt-filter',
        type: CalculationType.fuel,
        monthlyCost: 300,
        yearlyCost: 3600,
        summary: 'Arbeitsweg',
        label: 'Arbeitsweg',
        createdAt: DateTime(2026),
        includeInTotal: true,
      ),
      CalculationHistoryItem(
        id: 'strom-filter',
        type: CalculationType.electricity,
        monthlyCost: 50,
        yearlyCost: 600,
        summary: 'Trockner',
        label: 'Trockner',
        createdAt: DateTime(2026),
        includeInTotal: true,
      ),
      CalculationHistoryItem(
        id: 'sonstige-filter',
        type: CalculationType.general,
        monthlyCost: 400,
        yearlyCost: 4800,
        summary: 'Wocheneinkauf',
        label: 'Wocheneinkauf',
        createdAt: DateTime(2026),
        includeInTotal: true,
      ),
    ]) {
      await historyStorage.add(item);
    }
    await SubscriptionStorage().save(const [
      SubscriptionItem(
        name: 'Netflix',
        amount: 20,
        billingCycle: BillingCycle.monthly,
        includeInTotal: true,
      ),
    ]);
    await tester.pumpWidget(const KostenCheckApp());
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('total-costs-overview')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('filtered-running-total')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('filtered-running-total')),
        matching: find.text('770,00\u00a0€'),
      ),
      findsOneWidget,
    );

    Future<void> selectFilter(String label) async {
      await tester.scrollUntilVisible(
        find.byKey(const Key('total-cost-type-filter')),
        -200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('total-cost-type-filter')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }

    await selectFilter('Abos');
    expect(find.text('Netflix'), findsOneWidget);
    expect(find.text('Arbeitsweg'), findsNothing);
    expect(find.text('20,00\u00a0€'), findsWidgets);

    await selectFilter('Fahrtkosten');
    expect(find.text('Arbeitsweg'), findsOneWidget);
    expect(find.text('Netflix'), findsNothing);
    expect(find.text('300,00\u00a0€'), findsWidgets);

    await selectFilter('Strom / Geräte');
    expect(find.text('Trockner'), findsOneWidget);
    expect(find.text('50,00\u00a0€'), findsWidgets);

    await selectFilter('Sonstige Kosten');
    expect(find.text('Wocheneinkauf'), findsOneWidget);
    expect(find.text('400,00\u00a0€'), findsWidgets);

    await selectFilter('Heizkosten');
    expect(find.text('Keine Heizkosten in den Gesamtkosten.'), findsOneWidget);
    expect(find.text('0,00\u00a0€'), findsWidgets);
  });

  for (final width in [320.0, 360.0, 390.0, 412.0]) {
    testWidgets(
      'Filter bleiben bei ${width.toInt()} px und großer Schrift nutzbar',
      (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await CalculationHistoryStorage().add(
          CalculationHistoryItem(
            id: 'responsive',
            type: CalculationType.fuel,
            monthlyCost: 300,
            yearlyCost: 3600,
            summary: 'Arbeitsweg',
            label: 'Arbeitsweg',
            createdAt: DateTime(2026),
            includeInTotal: true,
          ),
        );
        await CalculationHistoryStorage().add(
          CalculationHistoryItem(
            id: 'responsive-once',
            type: CalculationType.general,
            monthlyCost: 0,
            yearlyCost: 0,
            summary: 'Einmalig',
            label: 'Einmalige Ausgabe',
            createdAt: DateTime(2026),
            inputs: const GeneralCalculationInputs(
              amount: 100,
              period: GeneralCostPeriod.once,
            ),
          ),
        );
        final totalsController = TotalCostsController();
        addTearDown(totalsController.dispose);
        await totalsController.load();
        await tester.pumpWidget(
          MaterialApp(
            theme: width == 320 ? AppTheme.dark : AppTheme.light,
            home: TotalCostsScope(
              controller: totalsController,
              child: const TotalCostsPage(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('total-cost-type-filter')), findsOneWidget);
        expect(find.byKey(const Key('total-cost-sort')), findsOneWidget);
        expect(find.text('Einmalige Kosten anzeigen'), findsOneWidget);
        await tester.drag(find.byType(ListView), const Offset(0, -600));
        await tester.pump();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
