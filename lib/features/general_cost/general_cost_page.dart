import 'package:flutter/material.dart';
import 'package:kostencheck/core/formatters/number_formatters.dart';
import 'package:kostencheck/core/formatters/input_parsers.dart';
import 'package:kostencheck/core/theme/app_spacing.dart';
import 'package:kostencheck/core/widgets/app_number_field.dart';
import 'package:kostencheck/core/widgets/app_page_header.dart';
import 'package:kostencheck/core/widgets/app_section_card.dart';
import 'package:kostencheck/core/widgets/cost_summary_card.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:kostencheck/features/total_costs/total_costs.dart';
import 'package:kostencheck/features/total_costs/total_costs_controller.dart';

class GeneralCostPage extends StatefulWidget {
  const GeneralCostPage({this.initialValues, this.initialLabel, super.key});

  final GeneralCalculationInputs? initialValues;
  final String? initialLabel;

  @override
  State<GeneralCostPage> createState() => _GeneralCostPageState();
}

class _GeneralCostPageState extends State<GeneralCostPage> {
  final _formKey = GlobalKey<FormState>();
  final _storage = CalculationHistoryStorage();
  late final TextEditingController _labelController;
  late final TextEditingController _amountController;
  late GeneralCostPeriod _period;
  bool _includeInTotal = true;
  double? _yearlyCost;

  @override
  void initState() {
    super.initState();
    final values = widget.initialValues;
    _labelController = TextEditingController(text: widget.initialLabel ?? '');
    _amountController = TextEditingController(
      text: values?.amount.toString().replaceAll('.', ',') ?? '',
    );
    _period = values?.period ?? GeneralCostPeriod.monthly;
    if (_period == GeneralCostPeriod.once) _includeInTotal = false;
  }

  @override
  void dispose() {
    _labelController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  double? _parseNumber(String value) => parseLocalizedDouble(value);

  String? _validateLabel(String? value) => value == null || value.trim().isEmpty
      ? 'Bitte eine Bezeichnung eingeben.'
      : null;

  String? _validateAmount(String? value) {
    final amount = _parseNumber(value ?? '');
    return amount == null || !amount.isFinite || amount <= 0
        ? 'Bitte einen gültigen Betrag eingeben.'
        : null;
  }

  String _periodLabel(GeneralCostPeriod period) => switch (period) {
    GeneralCostPeriod.once => 'Einmalig',
    GeneralCostPeriod.daily => 'Pro Tag',
    GeneralCostPeriod.weekly => 'Pro Woche',
    GeneralCostPeriod.monthly => 'Pro Monat',
    GeneralCostPeriod.yearly => 'Pro Jahr',
  };

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final amount = _parseNumber(_amountController.text)!;
    final yearlyCost = yearlyCostForGeneral(amount, _period);
    final isRecurring = _period != GeneralCostPeriod.once;
    setState(() => _yearlyCost = yearlyCost);
    FocusScope.of(context).unfocus();

    final now = DateTime.now();
    final item = CalculationHistoryItem(
      id: now.microsecondsSinceEpoch.toString(),
      type: CalculationType.general,
      monthlyCost: isRecurring
          ? costForPeriod(yearlyCost, CostPeriod.month)
          : 0,
      yearlyCost: yearlyCost,
      summary: '${formatCurrency(amount)} · ${_periodLabel(_period)}',
      createdAt: now,
      label: _labelController.text.trim(),
      inputs: GeneralCalculationInputs(amount: amount, period: _period),
      includeInTotal: isRecurring && _includeInTotal,
    );

    try {
      await _storage.add(item);
      if (mounted) await TotalCostsScope.maybeOf(context)?.refresh();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kosten im Verlauf gespeichert.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Die Kosten konnten nicht gespeichert werden.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRecurring = _period != GeneralCostPeriod.once;
    return Scaffold(
      appBar: AppBar(title: const Text('Sonstige Kosten')),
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
                title: 'Allgemeine Ausgabe erfassen',
                description:
                    'Für regelmäßige oder einmalige Kosten ohne eigenen Rechner.',
              ),
              const SizedBox(height: AppSpacing.xxl),
              AppSectionCard(
                title: 'Kostenangaben',
                icon: Icons.receipt_long_outlined,
                child: Column(
                  children: [
                    TextFormField(
                      key: const Key('general-cost-label'),
                      controller: _labelController,
                      validator: _validateLabel,
                      maxLength: 40,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                        labelText: 'Bezeichnung',
                        hintText: 'Wocheneinkauf',
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    AppNumberField(
                      key: const Key('general-cost-amount'),
                      controller: _amountController,
                      label: 'Betrag',
                      suffix: '€',
                      hint: '85,00',
                      validator: _validateAmount,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    DropdownButtonFormField<GeneralCostPeriod>(
                      key: const Key('general-cost-period'),
                      initialValue: _period,
                      decoration: const InputDecoration(labelText: 'Zeitraum'),
                      items: [
                        for (final period in GeneralCostPeriod.values)
                          DropdownMenuItem(
                            value: period,
                            child: Text(_periodLabel(period)),
                          ),
                      ],
                      onChanged: (period) {
                        if (period == null) return;
                        setState(() {
                          _period = period;
                          if (!isRecurring &&
                              period != GeneralCostPeriod.once) {
                            _includeInTotal = true;
                          }
                          if (period == GeneralCostPeriod.once) {
                            _includeInTotal = false;
                          }
                        });
                      },
                    ),
                    if (!isRecurring) ...[
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        'Einmalige Kosten werden gespeichert, aber nicht als laufende Gesamtkosten hochgerechnet.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('In Gesamtkosten berücksichtigen'),
                subtitle: isRecurring
                    ? null
                    : const Text('Bei einmaligen Kosten nicht verfügbar'),
                value: isRecurring && _includeInTotal,
                onChanged: isRecurring
                    ? (value) => setState(() => _includeInTotal = value ?? true)
                    : null,
              ),
              FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save_outlined),
                label: const Text('Kosten speichern'),
              ),
              if (_yearlyCost != null) ...[
                const SizedBox(height: AppSpacing.xxl),
                if (isRecurring)
                  CostSummaryCard(
                    title: 'Deine sonstigen Kosten',
                    primaryItems: [
                      CostSummaryItem(
                        label: 'Pro Monat',
                        value: formatCurrency(
                          costForPeriod(_yearlyCost!, CostPeriod.month),
                        ),
                      ),
                      CostSummaryItem(
                        label: 'Pro Jahr',
                        value: formatCurrency(_yearlyCost!),
                      ),
                    ],
                    secondaryItems: [
                      CostSummaryItem(
                        label: 'Pro Tag',
                        value: formatCurrency(
                          costForPeriod(_yearlyCost!, CostPeriod.day),
                        ),
                      ),
                      CostSummaryItem(
                        label: 'Pro Woche',
                        value: formatCurrency(
                          costForPeriod(_yearlyCost!, CostPeriod.week),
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
