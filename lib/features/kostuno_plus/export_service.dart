import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:kostencheck/features/total_costs/total_costs.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

String costTypeLabel(CostType type) => switch (type) {
  CostType.subscription => 'Abos',
  CostType.fuel => 'Fahrtkosten',
  CostType.electricity => 'Strom / Geräte',
  CostType.heating => 'Heizkosten',
  CostType.general => 'Sonstige Kosten',
};

class KostunoCsvExporter {
  const KostunoCsvExporter();

  Uint8List create(TotalCosts totals) {
    final rows = <List<String>>[
      const [
        'Bezeichnung',
        'Kostenart',
        'Zeitraum',
        'Kosten pro Tag',
        'Kosten pro Woche',
        'Kosten pro Monat',
        'Kosten pro Jahr',
        'Einmalig',
        'In Gesamtkosten',
        'Erstellt am',
      ],
      for (final entry in totals.entries)
        [
          _safeUserText(entry.label),
          costTypeLabel(entry.type),
          entry.isOneTime ? 'Einmalig' : 'Laufend',
          entry.isOneTime ? '' : _decimal(entry.costFor(CostPeriod.day)),
          entry.isOneTime ? '' : _decimal(entry.costFor(CostPeriod.week)),
          entry.isOneTime ? '' : _decimal(entry.costFor(CostPeriod.month)),
          entry.isOneTime ? '' : _decimal(entry.costFor(CostPeriod.year)),
          entry.isOneTime ? _decimal(entry.oneTimeAmount ?? 0) : '',
          entry.includeInTotal ? 'Ja' : 'Nein',
          entry.createdAt == null
              ? ''
              : DateFormat('dd.MM.yyyy').format(entry.createdAt!),
        ],
    ];
    final csv = rows.map((row) => row.map(_quote).join(';')).join('\r\n');
    return Uint8List.fromList([0xef, 0xbb, 0xbf, ...utf8.encode(csv)]);
  }

  String _decimal(double value) =>
      value.toStringAsFixed(2).replaceAll('.', ',');

  String _safeUserText(String value) {
    final trimmedLeft = value.trimLeft();
    if (trimmedLeft.isNotEmpty && '=+-@'.contains(trimmedLeft[0])) {
      return "'$value";
    }
    return value;
  }

  String _quote(String value) => '"${value.replaceAll('"', '""')}"';
}

class KostunoPdfExporter {
  const KostunoPdfExporter();

  Future<Uint8List> create(TotalCosts totals, {DateTime? createdAt}) async {
    final regularFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/roboto-regular.ttf'),
    );
    final boldFont = pw.Font.ttf(
      await rootBundle.load('assets/fonts/roboto-bold.ttf'),
    );
    final document = pw.Document(
      title: 'Kostuno Kostenübersicht',
      author: 'Kostuno',
    );
    final recurring = totals.activeEntries
        .where((entry) => !entry.isOneTime)
        .toList();
    final oneTime = totals.entries.where((entry) => entry.isOneTime).toList();
    final created = createdAt ?? DateTime.now();
    document.addPage(
      pw.MultiPage(
        theme: pw.ThemeData.withFont(base: regularFont, bold: boldFont),
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        header: (context) => pw.Container(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Kostuno',
            style: pw.TextStyle(
              color: PdfColors.blueGrey800,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        footer: (context) => pw.Align(
          alignment: pw.Alignment.centerRight,
          child: pw.Text(
            'Seite ${context.pageNumber} von ${context.pagesCount}',
          ),
        ),
        build: (context) => [
          pw.Text(
            'Kostenübersicht',
            style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.Text('Erstellt am: ${DateFormat('dd.MM.yyyy').format(created)}'),
          pw.SizedBox(height: 20),
          pw.Text(
            'Laufende Gesamtkosten',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          _summaryTable(totals),
          pw.SizedBox(height: 20),
          pw.Text(
            'Laufende Kostenpositionen',
            style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          recurring.isEmpty
              ? pw.Text('Keine aktiven laufenden Kosten vorhanden.')
              : _recurringTable(recurring),
          if (oneTime.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            pw.Text(
              'Einmalige Kosten',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 8),
            _oneTimeTable(oneTime),
          ],
        ],
      ),
    );
    return document.save();
  }

  pw.Widget _summaryTable(TotalCosts totals) => pw.TableHelper.fromTextArray(
    headers: const ['Zeitraum', 'Betrag'],
    data: [
      ['Pro Tag', _currency(totals.forPeriod(CostPeriod.day))],
      ['Pro Woche', _currency(totals.forPeriod(CostPeriod.week))],
      ['Pro Monat', _currency(totals.forPeriod(CostPeriod.month))],
      ['Pro Jahr', _currency(totals.forPeriod(CostPeriod.year))],
    ],
    headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
    headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey100),
    cellAlignment: pw.Alignment.centerLeft,
  );

  pw.Widget _recurringTable(List<TotalCostEntry> entries) =>
      pw.TableHelper.fromTextArray(
        headers: const ['Bezeichnung', 'Kostenart', 'Monat', 'Jahr'],
        data: [
          for (final entry in entries)
            [
              entry.label,
              costTypeLabel(entry.type),
              _currency(entry.costFor(CostPeriod.month)),
              _currency(entry.costFor(CostPeriod.year)),
            ],
        ],
        headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
        headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey100),
        cellStyle: const pw.TextStyle(fontSize: 9),
      );

  pw.Widget _oneTimeTable(List<TotalCostEntry> entries) =>
      pw.TableHelper.fromTextArray(
        headers: const ['Bezeichnung', 'Kostenart', 'Betrag', 'Erstellt am'],
        data: [
          for (final entry in entries)
            [
              entry.label,
              costTypeLabel(entry.type),
              _currency(entry.oneTimeAmount ?? 0),
              entry.createdAt == null
                  ? ''
                  : DateFormat('dd.MM.yyyy').format(entry.createdAt!),
            ],
        ],
        headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
        headerDecoration: const pw.BoxDecoration(color: PdfColors.blueGrey100),
        cellStyle: const pw.TextStyle(fontSize: 9),
      );

  String _currency(double value) =>
      '${NumberFormat('#,##0.00', 'de_DE').format(value)} €';
}
