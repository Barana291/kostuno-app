import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/core/theme/app_theme.dart';
import 'package:kostencheck/core/widgets/app_number_field.dart';
import 'package:kostencheck/features/electricity_cost/electricity_cost_page.dart';
import 'package:kostencheck/features/fuel_cost/fuel_cost_page.dart';
import 'package:kostencheck/features/general_cost/general_cost_page.dart';
import 'package:kostencheck/features/heating_cost/heating_cost_page.dart';
import 'package:kostencheck/features/subscription_cost/subscription_cost_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  List<String> units(WidgetTester tester) => tester
      .widgetList<AppNumberField>(find.byType(AppNumberField))
      .map((field) => field.suffix)
      .toList();

  testWidgets('alle Rechnerfelder tragen die erwarteten Einheiten', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const ElectricityCostPage()),
    );
    expect(units(tester), ['W', 'Std.', 'Tage', 'ct/kWh']);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const FuelCostPage()),
    );
    expect(units(tester), ['km', 'Tage', 'l/100 km', '€/l']);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const HeatingCostPage()),
    );
    expect(units(tester), ['kWh', 'ct/kWh', '€', 'm²']);

    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const GeneralCostPage()),
    );
    expect(units(tester), ['€']);

    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(
      MaterialApp(theme: AppTheme.light, home: const SubscriptionCostPage()),
    );
    await tester.pumpAndSettle();
    expect(
      tester
          .widgetList<AppInputUnit>(find.byType(AppInputUnit))
          .map((suffix) => suffix.unit),
      contains('€'),
    );
  });

  testWidgets('leere Stromfelder zeigen Einheiten ohne Fokus dauerhaft', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    for (final width in [320.0, 360.0, 390.0, 412.0]) {
      await tester.binding.setSurfaceSize(Size(width, 800));
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(width, 800),
              textScaler: const TextScaler.linear(2),
            ),
            child: const ElectricityCostPage(),
          ),
        ),
      );
      await tester.drag(find.byType(ListView), const Offset(0, -800));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'Breite $width');
    }

    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AppNumberField(
            controller: controller,
            label: 'Strompreis',
            suffix: 'ct/kWh',
            hint: '32,5',
            validator: (_) => null,
          ),
        ),
      ),
    );
    expect(find.text('ct/kWh'), findsOneWidget);
    for (final decoration
        in tester
            .widgetList<TextField>(find.byType(TextField))
            .map((field) => field.decoration!)) {
      expect(decoration.suffixText, isNull);
      expect(decoration.suffixIcon, isA<AppInputUnit>());
    }
    expect(tester.takeException(), isNull);
  });
}
