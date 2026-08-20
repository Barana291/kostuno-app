import 'package:intl/intl.dart';

final NumberFormat _currencyFormatter = NumberFormat.currency(
  locale: 'de_DE',
  symbol: '€',
  decimalDigits: 2,
);

final NumberFormat _wholeNumberFormatter = NumberFormat('#,##0', 'de_DE');

final NumberFormat _oneDecimalFormatter = NumberFormat('#,##0.0', 'de_DE');

final NumberFormat _twoDecimalFormatter = NumberFormat('#,##0.00', 'de_DE');
final NumberFormat _percentageFormatter = NumberFormat('#,##0.0', 'de_DE');

String formatCurrency(double value) {
  return _currencyFormatter.format(value);
}

String formatDistanceKm(double value) {
  return '${_wholeNumberFormatter.format(value)} km';
}

String formatConsumptionKwh(double value) {
  return '${_oneDecimalFormatter.format(value)} kWh';
}

String formatVolumeLiters(double value) {
  return '${_twoDecimalFormatter.format(value)} l';
}

String formatPercentage(double value) {
  return '${_percentageFormatter.format(value)} %';
}
