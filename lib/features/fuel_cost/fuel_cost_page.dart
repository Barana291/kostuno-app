import 'package:flutter/material.dart';
import 'package:kostencheck/core/formatters/input_parsers.dart';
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
import 'package:kostencheck/features/total_costs/total_costs_controller.dart';

class FuelCostPage extends StatefulWidget {
  const FuelCostPage({this.initialValues, this.initialLabel, super.key});

  final FuelCalculationInputs? initialValues;
  final String? initialLabel;

  @override
  State<FuelCostPage> createState() => _FuelCostPageState();
}

class _FuelCostPageState extends State<FuelCostPage> {
  final _formKey = GlobalKey<FormState>();
  final _historyStorage = CalculationHistoryStorage();
  late final TextEditingController _distanceController;
  late final TextEditingController _daysController;
  late final TextEditingController _consumptionController;
  late final TextEditingController _fuelPriceController;
  late final TextEditingController _labelController;
  late TripType _tripType;
  late OneTimeTripDirection _oneTimeDirection;
  FuelType? _fuelType;
  FuelCostResult? _recurringResult;
  OneTimeFuelCostResult? _oneTimeResult;
  bool _includeInTotal = true;

  @override
  void initState() {
    super.initState();
    final values = widget.initialValues;
    _tripType = values?.tripType ?? TripType.recurring;
    _oneTimeDirection =
        values?.oneTimeDirection ?? OneTimeTripDirection.roundTrip;
    _fuelType = values?.fuelType;
    _labelController = TextEditingController(text: widget.initialLabel ?? '');
    _distanceController = TextEditingController(
      text: values?.oneWayDistanceKm.toString() ?? '',
    );
    _daysController = TextEditingController(
      text: values?.daysPerWeek?.toString() ?? '',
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

  String? _validateLabel(String? value) => value == null || value.trim().isEmpty
      ? 'Bitte eine Bezeichnung eingeben.'
      : null;

  String? _validatePositiveNumber(String? value) {
    final number = parseLocalizedDouble(value ?? '');
    return number == null || !number.isFinite || number <= 0
        ? 'Bitte einen gültigen Wert eingeben.'
        : null;
  }

  String? _validateDays(String? value) {
    final number = parseLocalizedDouble(value ?? '');
    return number == null || !number.isFinite || number < 1 || number > 7
        ? 'Bitte einen Wert zwischen 1 und 7 eingeben.'
        : null;
  }

  String _fuelTypeLabel(FuelType type) => switch (type) {
    FuelType.diesel => 'Diesel',
    FuelType.superE5 => 'Super E5',
    FuelType.superE10 => 'Super E10',
    FuelType.superPlus => 'Super Plus',
    FuelType.lpg => 'Autogas (LPG)',
    FuelType.other => 'Sonstiger Kraftstoff',
  };

  String _directionLabel(OneTimeTripDirection direction) => switch (direction) {
    OneTimeTripDirection.oneWay => 'Nur einfache Fahrt',
    OneTimeTripDirection.roundTrip => 'Hin- und Rückfahrt',
  };

  Future<void> _calculate() async {
    if (!_formKey.currentState!.validate()) return;
    if (_fuelType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bitte eine Kraftstoffart auswählen.')),
      );
      return;
    }

    final distance = parseLocalizedDouble(_distanceController.text)!;
    final consumption = parseLocalizedDouble(_consumptionController.text)!;
    final fuelPrice = parseLocalizedDouble(_fuelPriceController.text)!;
    final isRecurring = _tripType == TripType.recurring;
    final days = isRecurring
        ? parseLocalizedDouble(_daysController.text)!
        : null;

    final recurringResult = isRecurring
        ? calculateFuelCost(
            oneWayDistanceKm: distance,
            daysPerWeek: days!,
            consumptionLitersPer100Km: consumption,
            fuelPricePerLiter: fuelPrice,
          )
        : null;
    final oneTimeResult = isRecurring
        ? null
        : calculateOneTimeFuelCost(
            oneWayDistanceKm: distance,
            roundTrip: _oneTimeDirection == OneTimeTripDirection.roundTrip,
            consumptionLitersPer100Km: consumption,
            fuelPricePerLiter: fuelPrice,
          );
    setState(() {
      _recurringResult = recurringResult;
      _oneTimeResult = oneTimeResult;
    });
    FocusScope.of(context).unfocus();

    final fuelLabel = _fuelTypeLabel(_fuelType!);
    final modeSummary = isRecurring
        ? 'Regelmäßige Fahrt · ${_daysController.text.trim()} Tage/Woche'
        : 'Einmalige Fahrt · ${_directionLabel(_oneTimeDirection)} · '
              '${formatDistanceKm(oneTimeResult!.totalDistanceKm)} gesamt';
    final now = DateTime.now();
    final historyItem = CalculationHistoryItem(
      id: now.microsecondsSinceEpoch.toString(),
      type: CalculationType.fuel,
      monthlyCost: recurringResult?.monthlyCost ?? 0,
      yearlyCost: recurringResult?.yearlyCost ?? 0,
      summary:
          '$modeSummary · $fuelLabel · '
          '${_distanceController.text.trim()} km einfache Strecke · '
          '${_consumptionController.text.trim()} l/100 km · '
          '${_fuelPriceController.text.trim()} €/l',
      createdAt: now,
      inputs: FuelCalculationInputs(
        oneWayDistanceKm: distance,
        daysPerWeek: days,
        consumptionLitersPer100Km: consumption,
        fuelPricePerLiter: fuelPrice,
        tripType: _tripType,
        oneTimeDirection: _oneTimeDirection,
        fuelType: _fuelType,
      ),
      label: _labelController.text.trim(),
      includeInTotal: isRecurring && _includeInTotal,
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

  void _selectTripType(TripType type) {
    setState(() {
      _tripType = type;
      _recurringResult = null;
      _oneTimeResult = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isRecurring = _tripType == TripType.recurring;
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
              AppPageHeader(
                title: 'Kraftstoffkosten berechnen',
                description: isRecurring
                    ? 'Hin- und Rückfahrt werden berücksichtigt. Weitere Fahrzeugkosten sind nicht enthalten.'
                    : 'Berechne die Kraftstoffkosten einer konkreten Fahrt ohne laufende Hochrechnung.',
              ),
              const SizedBox(height: AppSpacing.xxl),
              _ChoiceWrap<TripType>(
                title: 'Fahrtart',
                choices: const [
                  (value: TripType.recurring, label: 'Regelmäßige Fahrt'),
                  (value: TripType.oneTime, label: 'Einmalige Fahrt'),
                ],
                selected: _tripType,
                onSelected: _selectTripType,
              ),
              const SizedBox(height: AppSpacing.xl),
              TextFormField(
                key: const Key('calculation-label'),
                controller: _labelController,
                validator: _validateLabel,
                maxLength: 40,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  labelText: 'Bezeichnung',
                  hintText: isRecurring ? 'Arbeitsweg' : 'Urlaubsfahrt',
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              AppSectionCard(
                title: 'Angaben zur Fahrt',
                icon: Icons.tune_rounded,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppNumberField(
                      key: const Key('fuel-distance'),
                      controller: _distanceController,
                      label: 'Einfache Strecke',
                      suffix: 'km',
                      hint: isRecurring ? '25' : '350',
                      validator: _validatePositiveNumber,
                    ),
                    if (isRecurring) ...[
                      const SizedBox(height: AppSpacing.lg),
                      AppNumberField(
                        key: const Key('fuel-days'),
                        controller: _daysController,
                        label: 'Fahrtage pro Woche',
                        suffix: 'Tage',
                        hint: '5',
                        validator: _validateDays,
                      ),
                    ] else ...[
                      const SizedBox(height: AppSpacing.lg),
                      _ChoiceWrap<OneTimeTripDirection>(
                        title: 'Fahrt',
                        choices: const [
                          (
                            value: OneTimeTripDirection.oneWay,
                            label: 'Nur einfache Fahrt',
                          ),
                          (
                            value: OneTimeTripDirection.roundTrip,
                            label: 'Hin- und Rückfahrt',
                          ),
                        ],
                        selected: _oneTimeDirection,
                        onSelected: (direction) =>
                            setState(() => _oneTimeDirection = direction),
                      ),
                    ],
                    const SizedBox(height: AppSpacing.lg),
                    AppNumberField(
                      key: const Key('fuel-consumption'),
                      controller: _consumptionController,
                      label: 'Verbrauch',
                      suffix: 'l/100 km',
                      hint: '7,2',
                      validator: _validatePositiveNumber,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    DropdownButtonFormField<FuelType>(
                      key: const Key('fuel-type'),
                      initialValue: _fuelType,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Kraftstoffart',
                      ),
                      hint: const Text('Bitte auswählen'),
                      items: [
                        for (final type in FuelType.values)
                          DropdownMenuItem(
                            value: type,
                            child: Text(_fuelTypeLabel(type)),
                          ),
                      ],
                      validator: (value) => value == null
                          ? 'Bitte eine Kraftstoffart auswählen.'
                          : null,
                      onChanged: (value) => setState(() => _fuelType = value),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppNumberField(
                      key: const Key('fuel-price'),
                      controller: _fuelPriceController,
                      label: 'Kraftstoffpreis',
                      suffix: '€/l',
                      hint: '1,75',
                      validator: _validatePositiveNumber,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              if (isRecurring)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('In Gesamtkosten berücksichtigen'),
                  value: _includeInTotal,
                  onChanged: (value) =>
                      setState(() => _includeInTotal = value ?? true),
                )
              else
                Text(
                  'Einmalige Fahrten werden im Verlauf gespeichert, aber nicht als laufende Gesamtkosten hochgerechnet.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: AppSpacing.sm),
              FilledButton.icon(
                onPressed: _calculate,
                icon: const Icon(Icons.calculate_outlined),
                label: const Text('Kosten berechnen'),
              ),
              if (_recurringResult != null) ...[
                const SizedBox(height: AppSpacing.xxl),
                CostSummaryCard(
                  title: 'Deine Fahrtkosten',
                  primaryItems: [
                    CostSummaryItem(
                      label: 'Pro Monat',
                      value: formatCurrency(_recurringResult!.monthlyCost),
                    ),
                    CostSummaryItem(
                      label: 'Pro Jahr',
                      value: formatCurrency(_recurringResult!.yearlyCost),
                    ),
                  ],
                  secondaryItems: [
                    CostSummaryItem(
                      label: 'Pro Fahrtag',
                      value: formatCurrency(_recurringResult!.costPerDay),
                    ),
                    CostSummaryItem(
                      label: 'Pro Woche',
                      value: formatCurrency(_recurringResult!.weeklyCost),
                    ),
                    CostSummaryItem(
                      label: 'Kilometer pro Jahr',
                      value: formatDistanceKm(
                        _recurringResult!.yearlyDistanceKm,
                      ),
                    ),
                  ],
                ),
              ],
              if (_oneTimeResult != null) ...[
                const SizedBox(height: AppSpacing.xxl),
                CostSummaryCard(
                  title: 'Fahrtkosten',
                  primaryItems: [
                    CostSummaryItem(
                      label: 'Einmalige Kosten',
                      value: formatCurrency(_oneTimeResult!.totalCost),
                    ),
                  ],
                  secondaryItems: [
                    CostSummaryItem(
                      label: 'Gesamtstrecke',
                      value: formatDistanceKm(_oneTimeResult!.totalDistanceKm),
                    ),
                    CostSummaryItem(
                      label: 'Kraftstoffbedarf',
                      value: formatVolumeLiters(
                        _oneTimeResult!.fuelNeededLiters,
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

class _ChoiceWrap<T> extends StatelessWidget {
  const _ChoiceWrap({
    required this.title,
    required this.choices,
    required this.selected,
    required this.onSelected,
  });

  final String title;
  final List<({T value, String label})> choices;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final choice in choices)
              ChoiceChip(
                label: Text(choice.label),
                selected: selected == choice.value,
                onSelected: (_) => onSelected(choice.value),
              ),
          ],
        ),
      ],
    );
  }
}
