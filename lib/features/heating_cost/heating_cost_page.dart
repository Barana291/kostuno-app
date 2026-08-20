import 'package:flutter/material.dart';
import 'package:kostencheck/core/formatters/number_formatters.dart';
import 'package:kostencheck/core/formatters/input_parsers.dart';
import 'package:kostencheck/core/formatters/energy_price_units.dart';
import 'package:kostencheck/core/theme/app_spacing.dart';
import 'package:kostencheck/core/widgets/app_number_field.dart';
import 'package:kostencheck/core/widgets/app_page_header.dart';
import 'package:kostencheck/core/widgets/app_section_card.dart';
import 'package:kostencheck/core/widgets/cost_summary_card.dart';
import 'package:kostencheck/features/heating_cost/heating_cost_calculator.dart';
import 'package:kostencheck/features/heating_cost/heating_cost_result.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:kostencheck/features/total_costs/total_costs_controller.dart';

class HeatingCostPage extends StatefulWidget {
  const HeatingCostPage({this.initialValues, this.initialLabel, super.key});

  final HeatingCalculationInputs? initialValues;
  final String? initialLabel;

  @override
  State<HeatingCostPage> createState() => _HeatingCostPageState();
}

class _HeatingCostPageState extends State<HeatingCostPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _consumptionController;
  late final TextEditingController _energyPriceController;
  late final TextEditingController _basePriceController;
  late final TextEditingController _livingAreaController;
  late final TextEditingController _labelController;
  final _historyStorage = CalculationHistoryStorage();

  HeatingCostResult? _result;
  bool _includeInTotal = true;

  @override
  void initState() {
    super.initState();
    final values = widget.initialValues;
    _labelController = TextEditingController(text: widget.initialLabel ?? '');
    _consumptionController = TextEditingController(
      text: values?.yearlyConsumptionKwh.toString() ?? '',
    );
    _energyPriceController = TextEditingController(
      text: values == null
          ? ''
          : centsPerKwhFromEuros(
              values.energyPricePerKwh,
            ).toString().replaceAll('.', ','),
    );
    _basePriceController = TextEditingController(
      text: values?.monthlyBasePrice.toString() ?? '',
    );
    _livingAreaController = TextEditingController(
      text: values?.livingAreaSquareMeters?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _consumptionController.dispose();
    _energyPriceController.dispose();
    _basePriceController.dispose();
    _livingAreaController.dispose();
    _labelController.dispose();
    super.dispose();
  }

  double? _parseNumber(String value) {
    return parseLocalizedDouble(value);
  }

  String? _validatePositiveNumber(String? value) {
    final number = _parseNumber(value ?? '');
    if (number == null || !number.isFinite || number <= 0) {
      return 'Bitte einen Wert größer als 0 eingeben.';
    }
    return null;
  }

  String? _validateBasePrice(String? value) {
    final number = _parseNumber(value ?? '');
    if (number == null || !number.isFinite || number < 0) {
      return 'Bitte einen Wert ab 0 eingeben.';
    }
    return null;
  }

  String? _validateOptionalLivingArea(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }
    return _validatePositiveNumber(value);
  }

  Future<void> _calculate() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final livingAreaText = _livingAreaController.text.trim();
    final energyPricePerKwh = eurosPerKwhFromCents(
      _parseNumber(_energyPriceController.text)!,
    );
    final result = calculateHeatingCost(
      yearlyConsumptionKwh: _parseNumber(_consumptionController.text)!,
      energyPricePerKwh: energyPricePerKwh,
      monthlyBasePrice: _parseNumber(_basePriceController.text)!,
      livingAreaSquareMeters: livingAreaText.isEmpty
          ? null
          : _parseNumber(livingAreaText),
    );

    setState(() {
      _result = result;
    });
    FocusScope.of(context).unfocus();

    final now = DateTime.now();
    final areaSummary = livingAreaText.isEmpty ? '' : ' · $livingAreaText m²';
    final historyItem = CalculationHistoryItem(
      id: now.microsecondsSinceEpoch.toString(),
      type: CalculationType.heating,
      monthlyCost: result.monthlyTotalCost,
      yearlyCost: result.yearlyTotalCost,
      summary:
          '${_consumptionController.text.trim()} kWh/Jahr · '
          '${_energyPriceController.text.trim()} ct/kWh$areaSummary',
      createdAt: now,
      inputs: HeatingCalculationInputs(
        yearlyConsumptionKwh: _parseNumber(_consumptionController.text)!,
        energyPricePerKwh: energyPricePerKwh,
        monthlyBasePrice: _parseNumber(_basePriceController.text)!,
        livingAreaSquareMeters: livingAreaText.isEmpty
            ? null
            : _parseNumber(livingAreaText),
      ),
      label: _normalizedLabel,
      includeInTotal: _includeInTotal,
    );

    try {
      await _historyStorage.add(historyItem);
      if (mounted) await TotalCostsScope.maybeOf(context)?.refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Berechnung im Verlauf gespeichert.')),
      );
    } catch (_) {
      if (!mounted) return;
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
      appBar: AppBar(title: const Text('Heizkosten')),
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
                title: 'Heizkosten berechnen',
                description:
                    'Ermittle deine jährlichen und monatlichen Heizkosten.',
              ),
              const SizedBox(height: AppSpacing.xxl),
              TextFormField(
                key: const Key('calculation-label'),
                controller: _labelController,
                maxLength: 40,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Bezeichnung',
                  hintText: 'Wohnung 2026',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppSectionCard(
                title: 'Angaben zur Heizung',
                icon: Icons.thermostat_outlined,
                child: Column(
                  children: [
                    AppNumberField(
                      key: const Key('heating-consumption'),
                      controller: _consumptionController,
                      label: 'Jahresverbrauch',
                      suffix: 'kWh',
                      hint: '18000',
                      validator: _validatePositiveNumber,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppNumberField(
                      key: const Key('heating-energy-price'),
                      controller: _energyPriceController,
                      label: 'Energiepreis',
                      suffix: 'ct/kWh',
                      hint: '12',
                      validator: _validatePositiveNumber,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppNumberField(
                      key: const Key('heating-base-price'),
                      controller: _basePriceController,
                      label: 'Monatlicher Grundpreis',
                      suffix: '€',
                      hint: '15',
                      validator: _validateBasePrice,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppNumberField(
                      key: const Key('heating-living-area'),
                      controller: _livingAreaController,
                      label: 'Wohnfläche (optional)',
                      suffix: 'm²',
                      hint: '90',
                      validator: _validateOptionalLivingArea,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.xl),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('In Gesamtkosten berücksichtigen'),
                value: _includeInTotal,
                onChanged: (value) =>
                    setState(() => _includeInTotal = value ?? true),
              ),
              FilledButton.icon(
                onPressed: _calculate,
                icon: const Icon(Icons.calculate_outlined),
                label: const Text('Kosten berechnen'),
              ),
              if (_result != null) ...[
                const SizedBox(height: AppSpacing.xxl),
                CostSummaryCard(
                  title: 'Deine Heizkosten',
                  primaryItems: [
                    CostSummaryItem(
                      label: 'Gesamt pro Monat',
                      value: formatCurrency(_result!.monthlyTotalCost),
                    ),
                    CostSummaryItem(
                      label: 'Gesamt pro Jahr',
                      value: formatCurrency(_result!.yearlyTotalCost),
                    ),
                  ],
                  secondaryItems: [
                    CostSummaryItem(
                      label: 'Verbrauchskosten pro Jahr',
                      value: formatCurrency(_result!.yearlyConsumptionCost),
                    ),
                    CostSummaryItem(
                      label: 'Grundkosten pro Jahr',
                      value: formatCurrency(_result!.yearlyBaseCost),
                    ),
                    if (_result!.yearlyCostPerSquareMeter != null)
                      CostSummaryItem(
                        label: 'Pro m² und Jahr',
                        value:
                            '${formatCurrency(_result!.yearlyCostPerSquareMeter!)} / m²',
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
