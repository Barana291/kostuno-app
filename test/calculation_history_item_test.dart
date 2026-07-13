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
  });
}
