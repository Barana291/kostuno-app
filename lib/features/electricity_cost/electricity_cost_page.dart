import 'package:flutter/material.dart';
import 'package:kostencheck/core/formatters/number_formatters.dart';
import 'package:kostencheck/core/formatters/input_parsers.dart';
import 'package:kostencheck/core/theme/app_spacing.dart';
import 'package:kostencheck/core/widgets/app_number_field.dart';
import 'package:kostencheck/core/widgets/app_page_header.dart';
import 'package:kostencheck/core/widgets/app_section_card.dart';
import 'package:kostencheck/core/widgets/cost_summary_card.dart';
import 'package:kostencheck/features/electricity_cost/electricity_cost_calculator.dart';
import 'package:kostencheck/features/electricity_cost/electricity_cost_result.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:kostencheck/features/total_costs/total_costs_controller.dart';

class ElectricityCostPage extends StatefulWidget {
  const ElectricityCostPage({this.initialValues, this.initialLabel, super.key});

  final ElectricityCalculationInputs? initialValues;
  final String? initialLabel;

  @override
  State<ElectricityCostPage> createState() => _ElectricityCostPageState();
}

class _ElectricityCostPageState extends State<ElectricityCostPage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _powerController;
  late final TextEditingController _hoursController;
  late final TextEditingController _daysController;
  late final TextEditingController _priceController;
  late final TextEditingController _labelController;
  final CalculationHistoryStorage _historyStorage = CalculationHistoryStorage();

  ElectricityCostResult? _result;
  bool _includeInTotal = true;

  @override
  void initState() {
    super.initState();
    final values = widget.initialValues;
    _labelController = TextEditingController(text: widget.initialLabel ?? '');
    _powerController = TextEditingController(
      text: values?.powerWatts.toString() ?? '',
    );
    _hoursController = TextEditingController(
      text: values?.hoursPerDay.toString() ?? '',
    );
    _daysController = TextEditingController(
      text: values?.daysPerWeek.toString() ?? '',
    );
    _priceController = TextEditingController(
      text: values == null
          ? ''
          : centsPerKwhFromEuros(
              values.pricePerKwh,
            ).toString().replaceAll('.', ','),
    );
  }

  @override
  void dispose() {
    _powerController.dispose();
    _hoursController.dispose();
    _daysController.dispose();
    _priceController.dispose();
    _labelController.dispose();
    super.dispose();
  }

  double? _parseNumber(String value) {
    return parseLocalizedDouble(value);
  }

  String? _validatePositiveNumber(String? value) {
    final number = _parseNumber(value ?? '');

    if (number == null || !number.isFinite || number <= 0) {
      return 'Bitte einen gültigen Wert eingeben.';
    }

    return null;
  }

  String? _validateHours(String? value) {
    final number = _parseNumber(value ?? '');

    if (number == null || !number.isFinite || number <= 0 || number > 24) {
      return 'Bitte einen Wert zwischen 0 und 24 eingeben.';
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

    final powerWatts = _parseNumber(_powerController.text)!;
    final hoursPerDay = _parseNumber(_hoursController.text)!;
    final daysPerWeek = _parseNumber(_daysController.text)!;
    final priceInCentsPerKwh = _parseNumber(_priceController.text)!;
    final pricePerKwh = eurosPerKwhFromCents(priceInCentsPerKwh);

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
          '${_priceController.text.trim()} ct/kWh',
      createdAt: now,
      inputs: ElectricityCalculationInputs(
        powerWatts: powerWatts,
        hoursPerDay: hoursPerDay,
        daysPerWeek: daysPerWeek,
        pricePerKwh: pricePerKwh,
      ),
      label: _normalizedLabel,
      includeInTotal: _includeInTotal,
    );

    try {
      await _historyStorage.add(historyItem);
      if (mounted) await TotalCostsScope.maybeOf(context)?.refresh();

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
      appBar: AppBar(title: const Text('Stromkosten')),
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
                title: 'Gerätekosten berechnen',
                description:
                    'Ermittle die Stromkosten anhand von Leistung, Nutzung '
                    'und deinem aktuellen Strompreis.',
              ),
              const SizedBox(height: AppSpacing.xxl),
              TextFormField(
                key: const Key('calculation-label'),
                controller: _labelController,
                maxLength: 40,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Bezeichnung',
                  hintText: 'Wäschetrockner',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppSectionCard(
                title: 'Angaben zum Gerät',
                icon: Icons.tune_rounded,
                child: Column(
                  children: [
                    AppNumberField(
                      controller: _powerController,
                      label: 'Leistung des Geräts',
                      suffix: 'W',
                      hint: '1000',
                      validator: _validatePositiveNumber,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppNumberField(
                      controller: _hoursController,
                      label: 'Nutzung pro Tag',
                      suffix: 'Std.',
                      hint: '2',
                      validator: _validateHours,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppNumberField(
                      controller: _daysController,
                      label: 'Nutzungstage pro Woche',
                      suffix: 'Tage',
                      hint: '7',
                      validator: _validateDays,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppNumberField(
                      controller: _priceController,
                      label: 'Strompreis',
                      suffix: 'ct/kWh',
                      hint: '32,5',
                      validator: _validatePositiveNumber,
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
                  title: 'Deine Stromkosten',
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
                      label: 'Pro Nutzungstag',
                      value: formatCurrency(_result!.costPerUsageDay),
                    ),
                    CostSummaryItem(
                      label: 'Pro Woche',
                      value: formatCurrency(_result!.weeklyCost),
                    ),
                    CostSummaryItem(
                      label: 'Verbrauch pro Jahr',
                      value: formatConsumptionKwh(
                        _result!.yearlyConsumptionKwh,
                      ),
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
