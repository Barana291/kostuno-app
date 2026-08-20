import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/core/theme/app_theme.dart';
import 'package:kostencheck/features/subscription_cost/subscription_cost_page.dart';
import 'package:kostencheck/features/subscription_cost/subscription_item.dart';
import 'package:kostencheck/features/subscription_cost/subscription_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const originalSubscription = SubscriptionItem(
    name: 'Streamingdienst',
    amount: 13.99,
    billingCycle: BillingCycle.monthly,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await SubscriptionStorage().save([originalSubscription]);
  });

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        home: const SubscriptionCostPage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openEditor(WidgetTester tester) async {
    final subscriptionCard = find.byKey(const Key('subscription-card-0'));
    await tester.scrollUntilVisible(
      subscriptionCard,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(subscriptionCard);
    await tester.pumpAndSettle();
  }

  Future<void> openDeleteConfirmation(WidgetTester tester) async {
    final subscriptionCard = find.byKey(const Key('subscription-card-0'));
    await tester.scrollUntilVisible(
      subscriptionCard,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Abo entfernen'));
    await tester.pumpAndSettle();
  }

  testWidgets('öffnet beim Antippen eines Abos die Bearbeitung', (
    tester,
  ) async {
    await pumpPage(tester);
    await openEditor(tester);

    expect(find.text('Abo bearbeiten'), findsOneWidget);
    expect(find.text('Speichern'), findsOneWidget);
  });

  testWidgets('zeigt keine aggregierte Abo-Gesamtsumme mehr', (tester) async {
    await pumpPage(tester);

    expect(find.text('Gesamtkosten'), findsNothing);
    expect(find.text('In fünf Jahren'), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const Key('subscription-card-0')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('subscription-card-0')), findsOneWidget);
    expect(find.textContaining('13,99'), findsWidgets);
    expect(find.text('In Gesamtkosten berücksichtigen'), findsOneWidget);
  });

  testWidgets('zeigt die vorhandenen Werte vorausgefüllt', (tester) async {
    await pumpPage(tester);
    await openEditor(tester);

    final nameField = tester.widget<TextFormField>(
      find.byKey(const Key('edit-subscription-name')),
    );
    final amountField = tester.widget<TextFormField>(
      find.byKey(const Key('edit-subscription-amount')),
    );
    final cycleSelector = tester.widget<SegmentedButton<BillingCycle>>(
      find.byType(SegmentedButton<BillingCycle>).last,
    );

    expect(nameField.controller!.text, 'Streamingdienst');
    expect(amountField.controller!.text, '13,99');
    expect(cycleSelector.selected, {BillingCycle.monthly});
  });

  testWidgets('ändert Name, Preis und Abrechnungsintervall', (tester) async {
    await pumpPage(tester);
    await openEditor(tester);

    await tester.enterText(
      find.byKey(const Key('edit-subscription-name')),
      'Cloud-Speicher',
    );
    await tester.enterText(
      find.byKey(const Key('edit-subscription-amount')),
      '119,88',
    );
    await tester.tap(find.text('Jährlich').last);
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    expect(find.text('Abo bearbeiten'), findsNothing);
    expect(find.text('Cloud-Speicher'), findsOneWidget);
    expect(find.textContaining('119,88'), findsWidgets);
    expect(find.textContaining('jährlich'), findsOneWidget);
  });

  testWidgets('verhindert das Speichern ungültiger Eingaben', (tester) async {
    await pumpPage(tester);
    await openEditor(tester);

    await tester.enterText(
      find.byKey(const Key('edit-subscription-name')),
      '   ',
    );
    await tester.enterText(
      find.byKey(const Key('edit-subscription-amount')),
      '0',
    );
    await tester.tap(find.text('Speichern'));
    await tester.pump();

    expect(find.text('Abo bearbeiten'), findsOneWidget);
    expect(find.text('Bitte einen Namen eingeben.'), findsOneWidget);
    expect(find.text('Bitte einen gültigen Preis eingeben.'), findsOneWidget);

    final stored = await SubscriptionStorage().load();
    expect(stored.single.name, originalSubscription.name);
    expect(stored.single.amount, originalSubscription.amount);
  });

  testWidgets('speichert Änderungen dauerhaft im SubscriptionStorage', (
    tester,
  ) async {
    await pumpPage(tester);
    await openEditor(tester);

    await tester.enterText(
      find.byKey(const Key('edit-subscription-name')),
      'Musik-Abo',
    );
    await tester.enterText(
      find.byKey(const Key('edit-subscription-amount')),
      '99,90',
    );
    await tester.tap(find.text('Jährlich').last);
    await tester.tap(find.text('Speichern'));
    await tester.pumpAndSettle();

    final stored = await SubscriptionStorage().load();
    expect(stored, hasLength(1));
    expect(stored.single.name, 'Musik-Abo');
    expect(stored.single.amount, 99.90);
    expect(stored.single.billingCycle, BillingCycle.yearly);
  });

  testWidgets('öffnet beim Tippen auf den Papierkorb den Löschdialog', (
    tester,
  ) async {
    await pumpPage(tester);
    await openDeleteConfirmation(tester);

    expect(find.text('Streamingdienst wirklich löschen?'), findsOneWidget);
    expect(find.text('Abbrechen'), findsOneWidget);
    expect(find.text('Löschen'), findsOneWidget);
  });

  testWidgets('Abbrechen behält das Abo unverändert', (tester) async {
    await pumpPage(tester);
    await openDeleteConfirmation(tester);

    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('subscription-card-0')), findsOneWidget);
    final stored = await SubscriptionStorage().load();
    expect(stored, hasLength(1));
    expect(stored.single.name, 'Streamingdienst');
  });

  testWidgets('Bestätigen löscht und speichert das Abo dauerhaft', (
    tester,
  ) async {
    await pumpPage(tester);
    await openDeleteConfirmation(tester);

    await tester.tap(find.text('Löschen'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('subscription-card-0')), findsNothing);
    expect(await SubscriptionStorage().load(), isEmpty);
  });

  testWidgets('Papierkorb öffnet nicht gleichzeitig die Bearbeitung', (
    tester,
  ) async {
    await pumpPage(tester);
    await openDeleteConfirmation(tester);

    expect(find.text('Abo bearbeiten'), findsNothing);
    expect(find.text('Streamingdienst wirklich löschen?'), findsOneWidget);
  });
}
