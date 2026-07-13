import 'package:flutter/material.dart';
import 'package:kostencheck/features/fuel_cost/fuel_cost_calculator.dart';
import 'package:kostencheck/features/fuel_cost/fuel_cost_result.dart';

class FuelCostPage extends StatefulWidget {
  const FuelCostPage({super.key});

  @override
  State<FuelCostPage> createState() => _FuelCostPageState();
}

class _FuelCostPageState extends State<FuelCostPage> {
  final _formKey = GlobalKey<FormState>();

  final _distanceController = TextEditingController();
  final _daysController = TextEditingController();
  final _consumptionController = TextEditingController();
  final _fuelPriceController = TextEditingController();

  FuelCostResult? _result;

  @override
  void dispose() {
    _distanceController.dispose();
    _daysController.dispose();
    _consumptionController.dispose();
    _fuelPriceController.dispose();
    super.dispose();
  }

  double? _parseNumber(String value) {
    return double.tryParse(value.trim().replaceAll(',', '.'));
  }

  String? _validatePositiveNumber(String? value) {
    final number = _parseNumber(value ?? '');

    if (number == null || number <= 0) {
      return 'Bitte einen gültigen Wert eingeben.';
    }

    return null;
  }

  String? _validateDays(String? value) {
    final number = _parseNumber(value ?? '');

    if (number == null || number < 1 || number > 7) {
      return 'Bitte einen Wert zwischen 1 und 7 eingeben.';
    }

    return null;
  }

  void _calculate() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _result = calculateFuelCost(
        oneWayDistanceKm: _parseNumber(_distanceController.text)!,
        daysPerWeek: _parseNumber(_daysController.text)!,
        consumptionLitersPer100Km: _parseNumber(_consumptionController.text)!,
        fuelPricePerLiter: _parseNumber(_fuelPriceController.text)!,
      );
    });

    FocusScope.of(context).unfocus();
  }

  String _formatCurrency(double value) {
    return '${value.toStringAsFixed(2).replaceAll('.', ',')} €';
  }

  String _formatDistance(double value) {
    return '${value.toStringAsFixed(0)} km';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fahrtkosten')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Berechne deine Kraftstoffkosten',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text(
                'Die Berechnung berücksichtigt Hin- und Rückfahrt. '
                'Verschleiß, Versicherung und Wertverlust sind '
                'noch nicht enthalten.',
              ),
              const SizedBox(height: 24),
              _NumberField(
                controller: _distanceController,
                label: 'Einfache Strecke',
                suffix: 'km',
                hint: '25',
                validator: _validatePositiveNumber,
              ),
              const SizedBox(height: 16),
              _NumberField(
                controller: _daysController,
                label: 'Fahrtage pro Woche',
                suffix: 'Tage',
                hint: '5',
                validator: _validateDays,
              ),
              const SizedBox(height: 16),
              _NumberField(
                controller: _consumptionController,
                label: 'Verbrauch',
                suffix: 'l / 100 km',
                hint: '7,2',
                validator: _validatePositiveNumber,
              ),
              const SizedBox(height: 16),
              _NumberField(
                controller: _fuelPriceController,
                label: 'Kraftstoffpreis',
                suffix: '€ / Liter',
                hint: '1,75',
                validator: _validatePositiveNumber,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _calculate,
                icon: const Icon(Icons.calculate_outlined),
                label: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text('Kosten berechnen'),
                ),
              ),
              if (_result != null) ...[
                const SizedBox(height: 24),
                _ResultCard(
                  result: _result!,
                  formatCurrency: _formatCurrency,
                  formatDistance: _formatDistance,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    required this.suffix,
    required this.hint,
    required this.validator,
  });

  final TextEditingController controller;
  final String label;
  final String suffix;
  final String hint;
  final String? Function(String?) validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        hintText: hint,
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.result,
    required this.formatCurrency,
    required this.formatDistance,
  });

  final FuelCostResult result;
  final String Function(double) formatCurrency;
  final String Function(double) formatDistance;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ergebnis', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            _ResultRow(
              label: 'Pro Fahrtag',
              value: formatCurrency(result.costPerDay),
            ),
            _ResultRow(
              label: 'Pro Woche',
              value: formatCurrency(result.weeklyCost),
            ),
            _ResultRow(
              label: 'Pro Monat',
              value: formatCurrency(result.monthlyCost),
              emphasized: true,
            ),
            _ResultRow(
              label: 'Pro Jahr',
              value: formatCurrency(result.yearlyCost),
              emphasized: true,
            ),
            const Divider(height: 32),
            _ResultRow(
              label: 'Kilometer pro Jahr',
              value: formatDistance(result.yearlyDistanceKm),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = emphasized
        ? Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
        : Theme.of(context).textTheme.bodyLarge;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
