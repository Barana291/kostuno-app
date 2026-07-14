import 'package:flutter/material.dart';
import 'package:kostencheck/core/formatters/number_formatters.dart';
import 'package:kostencheck/core/theme/app_spacing.dart';
import 'package:kostencheck/core/widgets/app_number_field.dart';
import 'package:kostencheck/core/widgets/app_page_header.dart';
import 'package:kostencheck/core/widgets/app_section_card.dart';
import 'package:kostencheck/core/widgets/cost_summary_card.dart';
import 'package:kostencheck/features/fuel_cost/fuel_cost_calculator.dart';
import 'package:kostencheck/features/fuel_cost/fuel_cost_result.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';

class FuelCostPage extends StatefulWidget {
  const FuelCostPage({this.initialValues, this.initialLabel, super.key});

  final FuelCalculationInputs? initialValues;
  final String? initialLabel;

  @override
  State<FuelCostPage> createState() => _FuelCostPageState();
}

class _FuelCostPageState extends State<FuelCostPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _distanceController;
  late final TextEditingController _daysController;
  late final TextEditingController _consumptionController;
  late final TextEditingController _fuelPriceController;
  late final TextEditingController _labelController;

  final CalculationHistoryStorage _historyStorage = CalculationHistoryStorage();

  FuelCostResult? _result;

  @override
  void initState() {
    super.initState();
    final values = widget.initialValues;
    _labelController = TextEditingController(text: widget.initialLabel ?? '');
    _distanceController = TextEditingController(
      text: values?.oneWayDistanceKm.toString() ?? '',
    );
    _daysController = TextEditingController(
      text: values?.daysPerWeek.toString() ?? '',
    );
    _consumptionController = TextEditingController(
      text: values?.consumptionLitersPer100Km.toString() ?? '',
    );
    _fuelPriceController = TextEditingController(
      text: values?.fuelPricePerLiter.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _distanceController.dispose();
    _daysController.dispose();
    _consumptionController.dispose();
    _fuelPriceController.dispose();
    _labelController.dispose();
    super.dispose();
  }

  double? _parseNumber(String value) {
    return double.tryParse(value.trim().replaceAll(',', '.'));
  }

  String? _validatePositiveNumber(String? value) {
    final number = _parseNumber(value ?? '');

    if (number == null || !number.isFinite || number <= 0) {
      return 'Bitte einen gültigen Wert eingeben.';
    }

    return null;
  }

  String? _validateDays(String? value) {
    final number = _parseNumber(value ?? '');

    if (number == null || !number.isFinite || number < 1 || number > 7) {
      return 'Bitte einen Wert zwischen 1 und 7 eingeben.';
    }

    return null;
  }

  Future<void> _calculate() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final distance = _parseNumber(_distanceController.text)!;
    final days = _parseNumber(_daysController.text)!;
    final consumption = _parseNumber(_consumptionController.text)!;
    final fuelPrice = _parseNumber(_fuelPriceController.text)!;

    final result = calculateFuelCost(
      oneWayDistanceKm: distance,
      daysPerWeek: days,
      consumptionLitersPer100Km: consumption,
      fuelPricePerLiter: fuelPrice,
    );

    setState(() {
      _result = result;
    });

    FocusScope.of(context).unfocus();

    final now = DateTime.now();

    final historyItem = CalculationHistoryItem(
      id: now.microsecondsSinceEpoch.toString(),
      type: CalculationType.fuel,
      monthlyCost: result.monthlyCost,
      yearlyCost: result.yearlyCost,
      summary:
          '${_distanceController.text.trim()} km · '
          '${_daysController.text.trim()} Tage · '
          '${_consumptionController.text.trim()} l/100 km',
      createdAt: now,
      inputs: FuelCalculationInputs(
        oneWayDistanceKm: distance,
        daysPerWeek: days,
        consumptionLitersPer100Km: consumption,
        fuelPricePerLiter: fuelPrice,
      ),
      label: _normalizedLabel,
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

  String? get _normalizedLabel {
    final label = _labelController.text.trim();
    return label.isEmpty ? null : label;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Fahrtkosten')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.md,
              AppSpacing.xl,
              AppSpacing.section,
            ),
            children: [
              const AppPageHeader(
                title: 'Kraftstoffkosten berechnen',
                description:
                    'Hin- und Rückfahrt werden berücksichtigt. Weitere '
                    'Fahrzeugkosten sind nicht enthalten.',
              ),
              const SizedBox(height: AppSpacing.xxl),
              TextFormField(
                key: const Key('calculation-label'),
                controller: _labelController,
                maxLength: 40,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Bezeichnung',
                  hintText: 'Arbeitsweg',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppSectionCard(
                title: 'Angaben zur Fahrt',
                icon: Icons.tune_rounded,
                child: Column(
                  children: [
                    AppNumberField(
                      controller: _distanceController,
                      label: 'Einfache Strecke',
                      suffix: 'km',
                      hint: '25',
                      validator: _validatePositiveNumber,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppNumberField(
                      controller: _daysController,
                      label: 'Fahrtage pro Woche',
                      suffix: 'Tage',
                      hint: '5',
                      validator: _validateDays,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppNumberField(
                      controller: _consumptionController,
                      label: 'Verbrauch',
                      suffix: 'l / 100 km',
                      hint: '7,2',
                      validator: _validatePositiveNumber,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppNumberField(
                      controller: _fuelPriceController,
                      label: 'Kraftstoffpreis',
                      suffix: '€ / Liter',
                      hint: '1,75',
                      validator: _validatePositiveNumber,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              FilledButton.icon(
                onPressed: _calculate,
                icon: const Icon(Icons.calculate_outlined),
                label: const Text('Kosten berechnen'),
              ),
              if (_result != null) ...[
                const SizedBox(height: AppSpacing.xxl),
                CostSummaryCard(
                  title: 'Deine Fahrtkosten',
                  primaryItems: [
                    CostSummaryItem(
                      label: 'Pro Monat',
                      value: formatCurrency(_result!.monthlyCost),
                    ),
                    CostSummaryItem(
                      label: 'Pro Jahr',
                      value: formatCurrency(_result!.yearlyCost),
                    ),
                  ],
                  secondaryItems: [
                    CostSummaryItem(
                      label: 'Pro Fahrtag',
                      value: formatCurrency(_result!.costPerDay),
                    ),
                    CostSummaryItem(
                      label: 'Pro Woche',
                      value: formatCurrency(_result!.weeklyCost),
                    ),
                    CostSummaryItem(
                      label: 'Kilometer pro Jahr',
                      value: formatDistanceKm(_result!.yearlyDistanceKm),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
