import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/app.dart';
import 'package:kostencheck/features/home/home_page.dart';

void main() {
  testWidgets('Hauptnavigation zeigt alle Bereiche und startet mit Rechner', (
    tester,
  ) async {
    await tester.pumpWidget(const KostenCheckApp());

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.text('Rechner'), findsOneWidget);
    expect(find.text('Verlauf'), findsOneWidget);
    expect(find.text('Einstellungen'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(IconButton),
      ),
      findsNothing,
    );
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      0,
    );
  });

  testWidgets('Startseite zeigt alle vollständig anklickbaren Rechner-Karten', (
    tester,
  ) async {
    await tester.pumpWidget(const KostenCheckApp());

    const cardKeys = [
      Key('calculator-card-fuel'),
      Key('calculator-card-electricity'),
      Key('calculator-card-heating'),
      Key('calculator-card-subscription'),
      Key('calculator-card-general'),
    ];

    expect(find.text('Fahrtkosten'), findsOneWidget);
    expect(find.text('Stromkosten'), findsOneWidget);
    expect(find.text('Abo-Kosten'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('calculator-card-heating')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Heizkosten'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('calculator-card-general')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Sonstige Kosten'), findsOneWidget);

    final verticalPositions = cardKeys
        .map((key) => tester.getTopLeft(find.byKey(key)).dy)
        .toList();
    expect(verticalPositions, orderedEquals([...verticalPositions]..sort()));

    final badgeColors =
        ['fuel', 'electricity', 'heating', 'subscription', 'general'].map((
          name,
        ) {
          final badge = tester.widget<DecoratedBox>(
            find.descendant(
              of: find.byKey(Key('calculator-badge-$name')),
              matching: find.byType(DecoratedBox),
            ),
          );
          return (badge.decoration as BoxDecoration).color;
        }).toSet();
    expect(badgeColors, hasLength(5));

    for (final key in cardKeys) {
      final card = find.byKey(key);

      expect(card, findsOneWidget);
      expect(
        find.descendant(of: card, matching: find.byType(InkWell)),
        findsOneWidget,
      );
    }
  });
}
