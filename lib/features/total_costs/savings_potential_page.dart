import 'package:flutter/material.dart';
import 'package:kostencheck/core/formatters/input_parsers.dart';
import 'package:kostencheck/core/formatters/number_formatters.dart';
import 'package:kostencheck/core/theme/app_spacing.dart';
import 'package:kostencheck/core/widgets/app_empty_state.dart';
import 'package:kostencheck/core/widgets/app_number_field.dart';
import 'package:kostencheck/features/total_costs/cost_analysis.dart';
import 'package:kostencheck/features/total_costs/total_costs.dart';
import 'package:kostencheck/features/total_costs/total_costs_controller.dart';

enum SimulationTarget { all, single }

class SavingsPotentialPage extends StatefulWidget {
  const SavingsPotentialPage({super.key});

  @override
  State<SavingsPotentialPage> createState() => _SavingsPotentialPageState();
}

class _SavingsPotentialPageState extends State<SavingsPotentialPage> {
  static const _presets = [5.0, 10.0, 20.0];
  final _customPercentageController = TextEditingController();
  double _percentage = 10;
  bool _usesCustomPercentage = false;
  SimulationTarget _target = SimulationTarget.all;
  String? _selectedEntryId;
  String? _percentageError;

  @override
  void dispose() {
    _customPercentageController.dispose();
    super.dispose();
  }

  void _selectPreset(double percentage) => setState(() {
    _percentage = percentage;
    _usesCustomPercentage = false;
    _percentageError = null;
  });

  void _applyCustomPercentage(String value) {
    final parsed = parseLocalizedDouble(value);
    setState(() {
      _usesCustomPercentage = true;
      if (parsed == null || !parsed.isFinite || parsed <= 0 || parsed > 100) {
        _percentageError = 'Bitte einen Wert über 0 bis 100 eingeben.';
      } else {
        _percentage = parsed;
        _percentageError = null;
      }
    });
  }

  String _percentageLabel(double value) {
    final formatted = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toString().replaceAll('.', ',');
    return '$formatted %';
  }

  @override
  Widget build(BuildContext context) {
    final analysis = analyzeTotalCosts(TotalCostsScope.of(context).totals);
    if (analysis.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Sparpotenzial')),
        body: const SafeArea(
          child: AppEmptyState(
            icon: Icons.insights_outlined,
            title: 'Noch kein Sparpotenzial berechenbar',
            description:
                'Füge zunächst regelmäßige Kosten zu deinen Gesamtkosten hinzu.',
          ),
        ),
      );
    }

    final selectedEntry = analysis.entries.firstWhere(
      (entry) => entry.id == _selectedEntryId,
      orElse: () => analysis.entries.first,
    );
    final simulationYearly = _target == SimulationTarget.all
        ? analysis.totalYearlyCost
        : selectedEntry.yearlyCost;
    final simulation = simulateSavings(
      yearlyCost: simulationYearly,
      percentage: _percentage,
    );
    final largest = analysis.largestEntry!;
    final sourceTotals = analysis.yearlyBySource.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(title: const Text('Sparpotenzial')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.section,
          ),
          children: [
            Text(
              'Deine größten Kosten',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Die Analyse basiert ausschließlich auf deinen aktiven laufenden Kosten.',
            ),
            const SizedBox(height: AppSpacing.lg),
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Größte Kostenposition',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      largest.label,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      '${formatCurrency(largest.costFor(CostPeriod.month))} / Monat',
                    ),
                    Text('${formatCurrency(largest.yearlyCost)} / Jahr'),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '${formatPercentage(analysis.shareOfTotal(largest))} deiner erfassten laufenden Kosten',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            if (analysis.entries.length > 1) ...[
              for (final indexed in analysis.entries.take(3).indexed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(child: Text('${indexed.$1 + 1}')),
                  title: Text(indexed.$2.label),
                  subtitle: Text(indexed.$2.source),
                  trailing: Text(
                    '${formatCurrency(indexed.$2.costFor(CostPeriod.month))}\n/ Monat',
                    textAlign: TextAlign.end,
                  ),
                ),
              const Divider(height: AppSpacing.xxl),
            ],
            Text(
              'Nach Herkunft',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final source in sourceTotals)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(source.key),
                trailing: Text(
                  '${formatCurrency(costForPeriod(source.value, CostPeriod.month))} / Monat',
                ),
              ),
            if (sourceTotals.any((entry) => entry.key == 'Abo-Kosten'))
              Text(
                'Prüfe regelmäßig, welche Abos du tatsächlich nutzt.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            const SizedBox(height: AppSpacing.xxl),
            Text(
              'Was wäre, wenn?',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Simuliere eine rein rechnerische Reduzierung. Deine gespeicherten Kosten bleiben unverändert.',
            ),
            const SizedBox(height: AppSpacing.lg),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final preset in _presets)
                  ChoiceChip(
                    key: Key('savings-preset-${preset.toInt()}'),
                    label: Text(_percentageLabel(preset)),
                    selected: !_usesCustomPercentage && _percentage == preset,
                    onSelected: (_) => _selectPreset(preset),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            AppNumberField(
              key: const Key('custom-savings-percentage'),
              controller: _customPercentageController,
              label: 'Eigener Wert',
              suffix: '%',
              hint: '12,5',
              errorText: _percentageError,
              onChanged: _applyCustomPercentage,
            ),
            const SizedBox(height: AppSpacing.lg),
            SegmentedButton<SimulationTarget>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: SimulationTarget.all,
                  label: Text('Alle Kosten'),
                  icon: Icon(Icons.functions_rounded),
                ),
                ButtonSegment(
                  value: SimulationTarget.single,
                  label: Text('Einzelposition'),
                  icon: Icon(Icons.receipt_outlined),
                ),
              ],
              selected: {_target},
              onSelectionChanged: (value) =>
                  setState(() => _target = value.single),
            ),
            if (_target == SimulationTarget.single) ...[
              const SizedBox(height: AppSpacing.lg),
              DropdownButtonFormField<String>(
                key: const Key('savings-entry-select'),
                initialValue: selectedEntry.id,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Kostenposition auswählen',
                ),
                items: [
                  for (final entry in analysis.entries)
                    DropdownMenuItem(value: entry.id, child: Text(entry.label)),
                ],
                onChanged: (value) => setState(() => _selectedEntryId = value),
              ),
            ],
            const SizedBox(height: AppSpacing.xl),
            if (_percentageError == null)
              _SimulationResultCard(
                percentage: _percentage,
                targetLabel: _target == SimulationTarget.all
                    ? 'alle laufenden Kosten'
                    : selectedEntry.label,
                simulation: simulation,
              ),
          ],
        ),
      ),
    );
  }
}

class _SimulationResultCard extends StatelessWidget {
  const _SimulationResultCard({
    required this.percentage,
    required this.targetLabel,
    required this.simulation,
  });
  final double percentage;
  final String targetLabel;
  final SavingsSimulation simulation;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Rechnerisches Potenzial bei -${formatPercentage(percentage)}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('Simulation für $targetLabel'),
          const SizedBox(height: AppSpacing.lg),
          _ResultRow(
            label: 'Weniger pro Monat',
            value: formatCurrency(simulation.reductionFor(CostPeriod.month)),
          ),
          _ResultRow(
            label: 'Weniger pro Jahr',
            value: formatCurrency(simulation.reductionFor(CostPeriod.year)),
          ),
          const Divider(height: AppSpacing.xxl),
          _ResultRow(
            label: 'Theoretische Kosten / Monat',
            value: formatCurrency(simulation.simulatedFor(CostPeriod.month)),
          ),
          _ResultRow(
            label: 'Theoretische Kosten / Jahr',
            value: formatCurrency(simulation.simulatedFor(CostPeriod.year)),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Bei ${formatPercentage(percentage)} niedrigeren Kosten würdest du rechnerisch ${formatCurrency(simulation.reductionFor(CostPeriod.year))} pro Jahr weniger ausgeben.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    ),
  );
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: AppSpacing.sm),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
      ],
    ),
  );
}
