import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/features/kostuno_plus/export_service.dart';
import 'package:kostencheck/features/kostuno_plus/local_file_service.dart';
import 'package:kostencheck/features/total_costs/total_costs.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TotalCostEntry recurring(
    String id,
    String label,
    double monthly, {
    CostType type = CostType.general,
  }) => TotalCostEntry(
    id: id,
    label: label,
    source: costTypeLabel(type),
    yearlyCost: monthly * 12,
    includeInTotal: true,
    type: type,
    createdAt: DateTime(2026, 8, 20),
  );

  const once = TotalCostEntry(
    id: 'once',
    label: 'Urlaubsfahrt',
    source: 'Fahrtkosten',
    yearlyCost: 0,
    includeInTotal: false,
    type: CostType.fuel,
    isOneTime: true,
    oneTimeAmount: 180,
  );

  test('CSV ist UTF-8, semikolongetrennt und enthält deutsche Kommawerte', () {
    final bytes = const KostunoCsvExporter().create(
      TotalCosts([recurring('1', 'Wocheneinkauf', 400), once]),
    );
    expect(bytes.take(3), [0xef, 0xbb, 0xbf]);
    final csv = utf8.decode(bytes.skip(3).toList());
    expect(csv, contains('"Bezeichnung";"Kostenart"'));
    expect(csv, contains('"400,00"'));
    expect(csv, contains('"180,00"'));
    expect(csv, contains('"Einmalig"'));
  });

  test('CSV escaped Umlaute, Anführungszeichen und Zeilenumbrüche', () {
    final csv = utf8.decode(
      const KostunoCsvExporter()
          .create(TotalCosts([recurring('1', 'Müller "Spezial"\nNeu', 1.5)]))
          .skip(3)
          .toList(),
    );
    expect(csv, contains('Müller ""Spezial""\nNeu'));
    expect(csv, contains('"1,50"'));
  });

  test('CSV schützt alle relevanten Formelpräfixe', () {
    final entries = [
      '=1+1',
      '+SUM(A1)',
      '-10',
      '@cmd',
    ].indexed.map((item) => recurring('${item.$1}', item.$2, 1)).toList();
    final csv = utf8.decode(
      const KostunoCsvExporter().create(TotalCosts(entries)).skip(3).toList(),
    );
    for (final value in entries.map((entry) => entry.label)) {
      expect(csv, contains("'$value"));
    }
  });

  test('CSV verarbeitet große Beträge', () {
    final csv = utf8.decode(
      const KostunoCsvExporter()
          .create(TotalCosts([recurring('large', 'Groß', 1250000.55)]))
          .skip(3)
          .toList(),
    );
    expect(csv, contains('"1250000,55"'));
  });

  test('Exportdateinamen enthalten ausschließlich festen Präfix und Datum', () {
    expect(
      datedFileName('kostuno-kosten', 'csv', now: DateTime(2026, 8, 20)),
      'kostuno-kosten-2026-08-20.csv',
    );
  });

  test(
    'PDF funktioniert ohne Daten sowie mit Umlauten und Einmalkosten',
    () async {
      final empty = await const KostunoPdfExporter().create(
        const TotalCosts([]),
        createdAt: DateTime(2026, 8, 20),
      );
      final populated = await const KostunoPdfExporter().create(
        TotalCosts([recurring('1', 'Wäschetrockner', 100), once]),
      );
      expect(ascii.decode(empty.take(4).toList()), '%PDF');
      expect(ascii.decode(populated.take(4).toList()), '%PDF');
      expect(populated.length, greaterThan(empty.length));
    },
  );

  test(
    'PDF erzeugt für viele lange Positionen einen mehrseitigen Bericht',
    () async {
      final bytes = await const KostunoPdfExporter().create(
        TotalCosts([
          for (var index = 0; index < 100; index++)
            recurring(
              '$index',
              'Sehr lange Kostenbezeichnung Nummer $index mit Zusatz',
              10000.0 + index,
            ),
        ]),
      );
      expect(ascii.decode(bytes.take(4).toList()), '%PDF');
      expect(bytes.length, greaterThan(10000));
    },
  );
}
