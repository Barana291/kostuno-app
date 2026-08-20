import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';

void main() {
  group('Berechnungsverlauf', () {
    test('Fahrtkosten können als JSON gespeichert werden', () {
      final original = CalculationHistoryItem(
        id: '123',
        type: CalculationType.fuel,
        monthlyCost: 136.50,
        yearlyCost: 1638,
        summary: '25 km · 5 Tage · 7,2 l/100 km',
        createdAt: DateTime(2026, 7, 13, 18, 30),
      );

      final restored = CalculationHistoryItem.fromJson(original.toJson());

      expect(restored.id, '123');
      expect(restored.type, CalculationType.fuel);
      expect(restored.title, 'Fahrtkosten');
      expect(restored.monthlyCost, 136.50);
      expect(restored.yearlyCost, 1638);
      expect(restored.createdAt, DateTime(2026, 7, 13, 18, 30));
    });

    test('Stromkosten erhalten den richtigen Titel', () {
      final item = CalculationHistoryItem(
        id: '456',
        type: CalculationType.electricity,
        monthlyCost: 24.27,
        yearlyCost: 291.20,
        summary: '1000 W · 2 Stunden täglich',
        createdAt: DateTime.now(),
      );

      expect(item.title, 'Stromkosten');
    });

    test('Heizkosten werden mit Typ und Titel wiederhergestellt', () {
      final original = CalculationHistoryItem(
        id: '789',
        type: CalculationType.heating,
        monthlyCost: 195,
        yearlyCost: 2340,
        summary: '18000 kWh/Jahr · 0,12 €/kWh · 90 m²',
        createdAt: DateTime(2026, 7, 14),
      );

      final restored = CalculationHistoryItem.fromJson(original.toJson());

      expect(restored.type, CalculationType.heating);
      expect(restored.title, 'Heizkosten');
    });

    test('serialisiert und lädt strukturierte Eingabedaten', () {
      final original = CalculationHistoryItem(
        id: 'inputs',
        type: CalculationType.fuel,
        monthlyCost: 100,
        yearlyCost: 1200,
        summary: 'Zusammenfassung',
        createdAt: DateTime(2026, 7, 14),
        inputs: const FuelCalculationInputs(
          oneWayDistanceKm: 25,
          daysPerWeek: 5,
          consumptionLitersPer100Km: 7.2,
          fuelPricePerLiter: 1.75,
        ),
      );
      final restored = CalculationHistoryItem.fromJson(original.toJson());
      final inputs = restored.inputs as FuelCalculationInputs;
      expect(inputs.oneWayDistanceKm, 25);
      expect(inputs.daysPerWeek, 5);
      expect(inputs.consumptionLitersPer100Km, 7.2);
      expect(inputs.fuelPricePerLiter, 1.75);
    });

    test('speichert alle Fahrt- und Kraftstoffangaben verlustfrei', () {
      for (final fuelType in FuelType.values) {
        final original = CalculationHistoryItem(
          id: fuelType.name,
          type: CalculationType.fuel,
          monthlyCost: 0,
          yearlyCost: 0,
          summary: 'Einmalige Fahrt',
          createdAt: DateTime(2026),
          inputs: FuelCalculationInputs(
            oneWayDistanceKm: 350,
            consumptionLitersPer100Km: 7.5,
            fuelPricePerLiter: 1.8,
            tripType: TripType.oneTime,
            oneTimeDirection: OneTimeTripDirection.oneWay,
            fuelType: fuelType,
          ),
        );

        final inputs =
            CalculationHistoryItem.fromJson(original.toJson()).inputs
                as FuelCalculationInputs;
        expect(inputs.tripType, TripType.oneTime);
        expect(inputs.oneTimeDirection, OneTimeTripDirection.oneWay);
        expect(inputs.daysPerWeek, isNull);
        expect(inputs.fuelType, fuelType);
      }
    });

    test('migriert alte Fahrtdaten neutral als regelmäßige Rückfahrt', () {
      final restored = CalculationHistoryItem.fromJson({
        'id': 'legacy-fuel',
        'type': 'fuel',
        'monthlyCost': 100,
        'yearlyCost': 1200,
        'summary': 'Alter Arbeitsweg',
        'createdAt': '2026-01-01T12:00:00.000',
        'inputs': {
          'oneWayDistanceKm': 25,
          'daysPerWeek': 5,
          'consumptionLitersPer100Km': 7.2,
          'fuelPricePerLiter': 1.75,
        },
      });

      final inputs = restored.inputs as FuelCalculationInputs;
      expect(inputs.tripType, TripType.recurring);
      expect(inputs.oneTimeDirection, OneTimeTripDirection.roundTrip);
      expect(inputs.fuelType, isNull);
      expect(inputs.daysPerWeek, 5);
      expect(restored.monthlyCost, 100);
      expect(restored.yearlyCost, 1200);
    });

    test('lädt alte Einträge ohne Eingabedaten weiterhin', () {
      final restored = CalculationHistoryItem.fromJson({
        'id': 'legacy',
        'type': 'electricity',
        'monthlyCost': 20,
        'yearlyCost': 240,
        'summary': 'Alter Eintrag',
        'createdAt': '2026-01-01T12:00:00.000',
      });
      expect(restored.type, CalculationType.electricity);
      expect(restored.title, 'Stromkosten');
      expect(restored.inputs, isNull);
      expect(restored.label, isNull);
    });

    test('speichert und lädt eine getrimmte Bezeichnung', () {
      final item = CalculationHistoryItem(
        id: 'label',
        type: CalculationType.electricity,
        monthlyCost: 10,
        yearlyCost: 120,
        summary: 'Test',
        createdAt: DateTime(2026),
        label: '  Wäschetrockner  ',
      );

      final restored = CalculationHistoryItem.fromJson(item.toJson());
      expect(restored.label, 'Wäschetrockner');
    });
  });
}
