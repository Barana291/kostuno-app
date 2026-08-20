import 'package:flutter/material.dart';
import 'package:kostencheck/core/formatters/number_formatters.dart';
import 'package:kostencheck/core/theme/app_spacing.dart';
import 'package:kostencheck/core/widgets/app_empty_state.dart';
import 'package:kostencheck/features/kostuno_plus/advanced_analysis.dart';
import 'package:kostencheck/features/kostuno_plus/export_service.dart';
import 'package:kostencheck/features/total_costs/total_costs.dart';
import 'package:kostencheck/features/total_costs/total_costs_controller.dart';

class AdvancedAnalysisPage extends StatefulWidget {
  const AdvancedAnalysisPage({super.key});

  @override
  State<AdvancedAnalysisPage> createState() => _AdvancedAnalysisPageState();
}

class _AdvancedAnalysisPageState extends State<AdvancedAnalysisPage> {
  CostType? _selectedType;

  @override
  Widget build(BuildContext context) {
    final analysis = createAdvancedAnalysis(TotalCostsScope.of(context).totals);
    if (analysis.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Erweiterte Analysen')),
        body: const SafeArea(
          child: AppEmptyState(
            icon: Icons.analytics_outlined,
            title: 'Noch keine Analyse möglich',
            description:
                'Aktiviere zunächst laufende Positionen in deinen Gesamtkosten.',
          ),
        ),
      );
    }
    final selected = analysis.byType.firstWhere(
      (item) => item.type == _selectedType,
      orElse: () => analysis.byType.first,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Erweiterte Analysen')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.section,
          ),
          children: [
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Jahreshochrechnung',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      formatCurrency(analysis.totalYearlyCost),
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const Text(
                      'Deine erfassten aktiven laufenden Kosten pro Jahr.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xxl),
            Text(
              'Kostenstruktur',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final indexed in analysis.byType.indexed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Text('${indexed.$1 + 1}')),
                title: Text(costTypeLabel(indexed.$2.type)),
                subtitle: Text(formatPercentage(indexed.$2.share)),
                trailing: Text(
                  '${formatCurrency(indexed.$2.forPeriod(CostPeriod.month))}\n/ Monat',
                  textAlign: TextAlign.end,
                ),
              ),
            const Divider(height: AppSpacing.section),
            Text('Top-Kosten', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: AppSpacing.sm),
            for (final indexed in analysis.topFive.indexed)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${indexed.$1 + 1}. ${indexed.$2.label}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${formatCurrency(indexed.$2.costFor(CostPeriod.month))} / Monat',
                      ),
                      Text(
                        '${formatPercentage(analysis.shareFor(indexed.$2))} deiner laufenden Kosten',
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: AppSpacing.xxl),
            Text(
              'Detailanalyse nach Kostenart',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<CostType>(
              key: const Key('advanced-analysis-type'),
              initialValue: selected.type,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Kostenart'),
              items: [
                for (final item in analysis.byType)
                  DropdownMenuItem(
                    value: item.type,
                    child: Text(costTypeLabel(item.type)),
                  ),
              ],
              onChanged: (value) => setState(() => _selectedType = value),
            ),
            const SizedBox(height: AppSpacing.lg),
            _TypeDetails(analysis: selected),
            const SizedBox(height: AppSpacing.xxl),
            Text(
              'Einzelpositionen',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            for (final entry in selected.entries)
              ExpansionTile(
                title: Text(entry.label),
                subtitle: Text(
                  '${formatCurrency(entry.costFor(CostPeriod.month))} / Monat',
                ),
                childrenPadding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.lg,
                ),
                children: [
                  for (final period in CostPeriod.values)
                    _ValueRow(
                      label: _periodLabel(period),
                      value: formatCurrency(entry.costFor(period)),
                    ),
                  _ValueRow(
                    label: 'Anteil',
                    value: formatPercentage(analysis.shareFor(entry)),
                  ),
                  _ValueRow(
                    label: 'Rang',
                    value:
                        '${analysis.rankFor(entry)} von ${analysis.entries.length}',
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  String _periodLabel(CostPeriod period) => switch (period) {
    CostPeriod.day => 'Pro Tag',
    CostPeriod.week => 'Pro Woche',
    CostPeriod.month => 'Pro Monat',
    CostPeriod.year => 'Pro Jahr',
  };
}

class _TypeDetails extends StatelessWidget {
  const _TypeDetails({required this.analysis});
  final CostTypeAnalysis analysis;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ValueRow(label: 'Aktive Positionen', value: '${analysis.count}'),
          for (final period in CostPeriod.values)
            _ValueRow(
              label: switch (period) {
                CostPeriod.day => 'Pro Tag',
                CostPeriod.week => 'Pro Woche',
                CostPeriod.month => 'Pro Monat',
                CostPeriod.year => 'Pro Jahr',
              },
              value: formatCurrency(analysis.forPeriod(period)),
            ),
          _ValueRow(
            label: 'Anteil insgesamt',
            value: formatPercentage(analysis.share),
          ),
          _ValueRow(
            label: 'Teuerste Position',
            value: analysis.mostExpensive.label,
          ),
          _ValueRow(
            label: 'Günstigste Position',
            value: analysis.leastExpensive.label,
          ),
        ],
      ),
    ),
  );
}

class _ValueRow extends StatelessWidget {
  const _ValueRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: AppSpacing.sm),
        Flexible(child: Text(value, textAlign: TextAlign.end)),
      ],
    ),
  );
}
