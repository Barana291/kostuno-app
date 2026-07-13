import 'package:flutter_test/flutter_test.dart';
import 'package:kostencheck/core/formatters/number_formatters.dart';

void main() {
  group('Deutsche Zahlenformatierung', () {
    test('formatiert Geldbeträge', () {
      expect(formatCurrency(1638), '1.638,00\u00A0€');
    });

    test('formatiert Kilometer', () {
      expect(formatDistanceKm(13000), '13.000 km');
    });

    test('formatiert Stromverbrauch', () {
      expect(formatConsumptionKwh(3640), '3.640,0 kWh');
    });
  });
}
