import 'package:flutter/material.dart';

void main() {
  runApp(const KostenCheckApp());
}

class KostenCheckApp extends StatelessWidget {
  const KostenCheckApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KostenCheck',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('KostenCheck'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Was möchtest du berechnen?',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Berechne deine tatsächlichen Alltagskosten in wenigen Sekunden.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: const CircleAvatar(
                  child: Icon(Icons.directions_car_outlined),
                ),
                title: const Text('Fahrtkosten'),
                subtitle: const Text(
                  'Kraftstoffkosten pro Tag, Monat und Jahr',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FuelCostPage(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            const Card(
              child: ListTile(
                enabled: false,
                contentPadding: EdgeInsets.all(16),
                leading: CircleAvatar(
                  child: Icon(Icons.bolt_outlined),
                ),
                title: Text('Stromkosten'),
                subtitle: Text('Folgt in einer späteren Version'),
              ),
            ),
            const SizedBox(height: 12),
            const Card(
              child: ListTile(
                enabled: false,
                contentPadding: EdgeInsets.all(16),
                leading: CircleAvatar(
                  child: Icon(Icons.subscriptions_outlined),
                ),
                title: Text('Abo-Kosten'),
                subtitle: Text('Folgt in einer späteren Version'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FuelCostPage extends StatefulWidget {
  const FuelCostPage({super.key});

  @override
  State<FuelCostPage> createState() => _FuelCostPageState();
}

class _FuelCostPageState extends State<FuelCostPage> {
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
    final normalizedValue = value.trim().replaceAll(',', '.');
    return double.tryParse(normalizedValue);
  }

  void _calculate() {
    final oneWayDistance = _parseNumber(_distanceController.text);
    final daysPerWeek = _parseNumber(_daysController.text);
    final consumption = _parseNumber(_consumptionController.text);
    final fuelPrice = _parseNumber(_fuelPriceController.text);

    final values = [
      oneWayDistance,
      daysPerWeek,
      consumption,
      fuelPrice,
    ];

    if (values.any((value) => value == null || value <= 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Bitte gib in allen Feldern gültige Werte ein.'),
        ),
      );
      return;
    }

    final result = calculateFuelCost(
      oneWayDistanceKm: oneWayDistance!,
      daysPerWeek: daysPerWeek!,
      consumptionLitersPer100Km: consumption!,
      fuelPricePerLiter: fuelPrice!,
    );

    setState(() {
      _result = result;
    });

    FocusScope.of(context).unfocus();
  }

  String _formatCurrency(double value) {
    return '${value.toStringAsFixed(2).replaceAll('.', ',')} €';
  }

  String _formatNumber(double value) {
    return value.toStringAsFixed(0);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fahrtkosten'),
      ),
      body: SafeArea(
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
              'Verschleiß, Versicherung und Wertverlust sind noch nicht enthalten.',
            ),
            const SizedBox(height: 24),
            _NumberField(
              controller: _distanceController,
              label: 'Einfache Strecke',
              suffix: 'km',
              hint: '25',
            ),
            const SizedBox(height: 16),
            _NumberField(
              controller: _daysController,
              label: 'Fahrtage pro Woche',
              suffix: 'Tage',
              hint: '5',
            ),
            const SizedBox(height: 16),
            _NumberField(
              controller: _consumptionController,
              label: 'Verbrauch',
              suffix: 'l / 100 km',
              hint: '7,2',
            ),
            const SizedBox(height: 16),
            _NumberField(
              controller: _fuelPriceController,
              label: 'Kraftstoffpreis',
              suffix: '€ / Liter',
              hint: '1,75',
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
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Ergebnis',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      _ResultRow(
                        label: 'Pro Fahrtag',
                        value: _formatCurrency(_result!.costPerDay),
                      ),
                      _ResultRow(
                        label: 'Pro Woche',
                        value: _formatCurrency(_result!.weeklyCost),
                      ),
                      _ResultRow(
                        label: 'Pro Monat',
                        value: _formatCurrency(_result!.monthlyCost),
                        emphasized: true,
                      ),
                      _ResultRow(
                        label: 'Pro Jahr',
                        value: _formatCurrency(_result!.yearlyCost),
                        emphasized: true,
                      ),
                      const Divider(height: 32),
                      _ResultRow(
                        label: 'Kilometer pro Jahr',
                        value: '${_formatNumber(_result!.yearlyDistanceKm)} km',
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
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
  });

  final TextEditingController controller;
  final String label;
  final String suffix;
  final String hint;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        hintText: hint,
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
        ? Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            )
        : Theme.of(context).textTheme.bodyLarge;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: style),
          ),
          Text(value, style: style),
        ],
      ),
    );
  }
}

class FuelCostResult {
  const FuelCostResult({
    required this.costPerDay,
    required this.weeklyCost,
    required this.monthlyCost,
    required this.yearlyCost,
    required this.yearlyDistanceKm,
  });

  final double costPerDay;
  final double weeklyCost;
  final double monthlyCost;
  final double yearlyCost;
  final double yearlyDistanceKm;
}

FuelCostResult calculateFuelCost({
  required double oneWayDistanceKm,
  required double daysPerWeek,
  required double consumptionLitersPer100Km,
  required double fuelPricePerLiter,
}) {
  final dailyDistanceKm = oneWayDistanceKm * 2;
  final weeklyDistanceKm = dailyDistanceKm * daysPerWeek;
  final yearlyDistanceKm = weeklyDistanceKm * 52;

  final costPerKm =
      consumptionLitersPer100Km / 100 * fuelPricePerLiter;

  final costPerDay = dailyDistanceKm * costPerKm;
  final weeklyCost = weeklyDistanceKm * costPerKm;
  final yearlyCost = yearlyDistanceKm * costPerKm;
  final monthlyCost = yearlyCost / 12;

  return FuelCostResult(
    costPerDay: costPerDay,
    weeklyCost: weeklyCost,
    monthlyCost: monthlyCost,
    yearlyCost: yearlyCost,
    yearlyDistanceKm: yearlyDistanceKm,
  );
}