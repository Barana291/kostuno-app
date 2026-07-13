import 'package:flutter/material.dart';
import 'package:kostencheck/features/electricity_cost/electricity_cost_calculator.dart';
import 'package:kostencheck/features/electricity_cost/electricity_cost_result.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';

class ElectricityCostPage extends StatefulWidget {
  const ElectricityCostPage({super.key});

  @override
  State<ElectricityCostPage> createState() => _ElectricityCostPageState();
}

class _ElectricityCostPageState extends State<ElectricityCostPage> {
  final _formKey = GlobalKey<FormState>();

  final _powerController = TextEditingController();
  final _hoursController = TextEditingController();
  final _daysController = TextEditingController();
  final _priceController = TextEditingController();
  final CalculationHistoryStorage _historyStorage = CalculationHistoryStorage();

  ElectricityCostResult? _result;

  @override
  void dispose() {
    _powerController.dispose();
    _hoursController.dispose();
    _daysController.dispose();
    _priceController.dispose();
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

  String? _validateHours(String? value) {
    final number = _parseNumber(value ?? '');

    if (number == null || number <= 0 || number > 24) {
      return 'Bitte einen Wert zwischen 0 und 24 eingeben.';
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

  Future<void> _calculate() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final powerWatts = _parseNumber(_powerController.text)!;
    final hoursPerDay = _parseNumber(_hoursController.text)!;
    final daysPerWeek = _parseNumber(_daysController.text)!;
    final pricePerKwh = _parseNumber(_priceController.text)!;

    final result = calculateElectricityCost(
      powerWatts: powerWatts,
      hoursPerDay: hoursPerDay,
      daysPerWeek: daysPerWeek,
      pricePerKwh: pricePerKwh,
    );

    setState(() {
      _result = result;
    });

    FocusScope.of(context).unfocus();

    final now = DateTime.now();

    final historyItem = CalculationHistoryItem(
      id: now.microsecondsSinceEpoch.toString(),
      type: CalculationType.electricity,
      monthlyCost: result.monthlyCost,
      yearlyCost: result.yearlyCost,
      summary:
          '${_powerController.text.trim()} W · '
          '${_hoursController.text.trim()} Std./Tag · '
          '${_daysController.text.trim()} Tage/Woche · '
          '${_priceController.text.trim()} €/kWh',
      createdAt: now,
    );

    try {
      await _historyStorage.add(historyItem);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Berechnung im Verlauf gespeichert.')),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Die Berechnung konnte nicht gespeichert werden.'),
        ),
      );
    }
  }

  String _formatCurrency(double value) {
    return '${value.toStringAsFixed(2).replaceAll('.', ',')} €';
  }

  String _formatConsumption(double value) {
    return '${value.toStringAsFixed(1).replaceAll('.', ',')} kWh';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Stromkosten')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Berechne die Stromkosten eines Geräts',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              const Text(
                'Gib Leistung, Nutzungsdauer und deinen '
                'Strompreis ein.',
              ),
              const SizedBox(height: 24),
              _NumberField(
                controller: _powerController,
                label: 'Leistung des Geräts',
                suffix: 'Watt',
                hint: '1000',
                validator: _validatePositiveNumber,
              ),
              const SizedBox(height: 16),
              _NumberField(
                controller: _hoursController,
                label: 'Nutzung pro Tag',
                suffix: 'Stunden',
                hint: '2',
                validator: _validateHours,
              ),
              const SizedBox(height: 16),
              _NumberField(
                controller: _daysController,
                label: 'Nutzungstage pro Woche',
                suffix: 'Tage',
                hint: '7',
                validator: _validateDays,
              ),
              const SizedBox(height: 16),
              _NumberField(
                controller: _priceController,
                label: 'Strompreis',
                suffix: '€ / kWh',
                hint: '0,40',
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
                  formatConsumption: _formatConsumption,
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
    required this.formatConsumption,
  });

  final ElectricityCostResult result;
  final String Function(double) formatCurrency;
  final String Function(double) formatConsumption;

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
              label: 'Pro Nutzungstag',
              value: formatCurrency(result.costPerUsageDay),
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
              label: 'Verbrauch pro Jahr',
              value: formatConsumption(result.yearlyConsumptionKwh),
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
