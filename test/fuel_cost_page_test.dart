import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/core/theme/app_theme.dart';
import 'package:kostencheck/features/fuel_cost/fuel_cost_page.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const FuelCostPage()),
    );
  }

  Future<void> enterCommonValues(
    WidgetTester tester, {
    String distance = '350',
    String consumption = '7,5',
    String price = '1,80',
  }) async {
    await tester.enterText(
      find.byKey(const Key('calculation-label')),
      'Urlaub',
    );
    await tester.enterText(find.byKey(const Key('fuel-distance')), distance);
    await tester.enterText(
      find.byKey(const Key('fuel-consumption')),
      consumption,
    );
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fuel-type')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diesel').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('fuel-price')), price);
  }

  testWidgets('Moduswechsel trennt die modusspezifischen Eingaben', (
    tester,
  ) async {
    await pumpPage(tester);
    expect(find.byKey(const Key('fuel-days')), findsOneWidget);
    expect(find.text('Nur einfache Fahrt'), findsNothing);
    await tester.enterText(find.byKey(const Key('fuel-distance')), '350');
    await tester.enterText(find.byKey(const Key('fuel-days')), '7');

    await tester.tap(find.text('Einmalige Fahrt'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fuel-days')), findsNothing);
    expect(find.text('Nur einfache Fahrt'), findsOneWidget);
    final distanceField = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('fuel-distance')),
        matching: find.byType(EditableText),
      ),
    );
    expect(distanceField.controller.text, '350');

    await tester.tap(find.text('Regelmäßige Fahrt'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fuel-days')), findsOneWidget);
    final daysField = tester.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('fuel-days')),
        matching: find.byType(EditableText),
      ),
    );
    expect(daysField.controller.text, '7');
  });

  testWidgets(
    'einmalige einfache Fahrt wird korrekt angezeigt und gespeichert',
    (tester) async {
      await pumpPage(tester);
      await tester.tap(find.text('Einmalige Fahrt'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Nur einfache Fahrt'));
      await enterCommonValues(tester);
      await tester.ensureVisible(find.text('Kosten berechnen'));
      await tester.tap(find.text('Kosten berechnen'));
      await tester.pumpAndSettle();

      expect(find.text('47,25\u00a0€'), findsOneWidget);
      expect(find.text('350 km'), findsOneWidget);
      expect(find.text('26,25 l'), findsOneWidget);
      final saved = (await CalculationHistoryStorage().load()).single;
      final inputs = saved.inputs as FuelCalculationInputs;
      expect(saved.includeInTotal, isFalse);
      expect(saved.monthlyCost, 0);
      expect(saved.yearlyCost, 0);
      expect(inputs.tripType, TripType.oneTime);
      expect(inputs.oneTimeDirection, OneTimeTripDirection.oneWay);
      expect(inputs.fuelType, FuelType.diesel);
    },
  );

  testWidgets('einmalige Hin- und Rückfahrt wird korrekt angezeigt', (
    tester,
  ) async {
    await pumpPage(tester);
    await tester.tap(find.text('Einmalige Fahrt'));
    await tester.pumpAndSettle();
    await enterCommonValues(tester);
    await tester.ensureVisible(find.text('Kosten berechnen'));
    await tester.tap(find.text('Kosten berechnen'));
    await tester.pumpAndSettle();

    expect(find.text('94,50\u00a0€'), findsOneWidget);
    expect(find.text('700 km'), findsOneWidget);
    expect(find.text('52,50 l'), findsOneWidget);
  });

  testWidgets('Auswahl enthält ausschließlich die sechs Kraftstoffarten', (
    tester,
  ) async {
    await pumpPage(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -350));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('fuel-type')));
    await tester.pumpAndSettle();

    for (final label in const [
      'Diesel',
      'Super E5',
      'Super E10',
      'Super Plus',
      'Autogas (LPG)',
      'Sonstiger Kraftstoff',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('Strom'), findsNothing);
  });

  for (final width in [320.0, 360.0, 390.0, 412.0]) {
    testWidgets('bleibt bei ${width.toInt()} px und großer Schrift nutzbar', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 900),
              textScaler: const TextScaler.linear(1.6),
            ),
            child: const FuelCostPage(),
          ),
        ),
      );
      await tester.tap(find.text('Einmalige Fahrt'));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -500));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
