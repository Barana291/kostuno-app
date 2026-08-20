import 'package:flutter/material.dart';
import 'package:kostencheck/core/formatters/number_formatters.dart';
import 'package:kostencheck/core/theme/app_spacing.dart';
import 'package:kostencheck/core/widgets/app_empty_state.dart';
import 'package:kostencheck/features/total_costs/cost_analysis.dart';
import 'package:kostencheck/features/total_costs/savings_potential_page.dart';
import 'package:kostencheck/features/total_costs/total_costs.dart';
import 'package:kostencheck/features/total_costs/total_costs_controller.dart';

class TotalCostsPage extends StatefulWidget {
  const TotalCostsPage({super.key});
  @override
  State<TotalCostsPage> createState() => _TotalCostsPageState();
}

class _TotalCostsPageState extends State<TotalCostsPage> {
  CostPeriod _period = CostPeriod.month;
  CostSortOrder _sortOrder = CostSortOrder.highestFirst;
  CostTypeFilter _typeFilter = CostTypeFilter.all;
  bool _showOneTimeCosts = false;

  String _periodLabel(CostPeriod period) => switch (period) {
    CostPeriod.day => 'Tag',
    CostPeriod.week => 'Woche',
    CostPeriod.month => 'Monat',
    CostPeriod.year => 'Jahr',
  };

  String _sortLabel(CostSortOrder order) => switch (order) {
    CostSortOrder.highestFirst => 'Höchste zuerst',
    CostSortOrder.lowestFirst => 'Niedrigste zuerst',
    CostSortOrder.nameAscending => 'Name A–Z',
    CostSortOrder.nameDescending => 'Name Z–A',
  };

  String _typeFilterLabel(CostTypeFilter filter) => switch (filter) {
    CostTypeFilter.all => 'Alle',
    CostTypeFilter.subscriptions => 'Abos',
    CostTypeFilter.fuel => 'Fahrtkosten',
    CostTypeFilter.electricity => 'Strom / Geräte',
    CostTypeFilter.heating => 'Heizkosten',
    CostTypeFilter.general => 'Sonstige Kosten',
  };

  String _emptyLabel(CostTypeFilter filter) => switch (filter) {
    CostTypeFilter.all => 'Keine laufenden Kostenpositionen vorhanden.',
    CostTypeFilter.subscriptions => 'Noch keine Abos in den Gesamtkosten.',
    CostTypeFilter.fuel => 'Keine Fahrtkosten in den Gesamtkosten.',
    CostTypeFilter.electricity => 'Keine Strom- oder Gerätekosten vorhanden.',
    CostTypeFilter.heating => 'Keine Heizkosten in den Gesamtkosten.',
    CostTypeFilter.general => 'Keine sonstigen Kosten in den Gesamtkosten.',
  };

  String _date(DateTime value) =>
      '${value.day.toString().padLeft(2, '0')}.'
      '${value.month.toString().padLeft(2, '0')}.${value.year}';

  @override
  Widget build(BuildContext context) {
    final totals = TotalCostsScope.of(context).totals;
    final filteredTotals = filterTotalCosts(totals, _typeFilter);
    final recurring = sortCostEntries(
      filteredTotals.activeEntries.where((entry) => !entry.isOneTime),
      period: _period,
      order: _sortOrder,
    );
    final oneTime = sortOneTimeEntries(
      filteredTotals.entries.where((entry) => entry.isOneTime),
      order: _sortOrder,
    );
    final oneTimeTotal = oneTime.fold<double>(
      0,
      (sum, entry) => sum + (entry.oneTimeAmount ?? 0),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Meine Gesamtkosten')),
      body: SafeArea(
        child: totals.entries.isEmpty
            ? const AppEmptyState(
                icon: Icons.account_balance_wallet_outlined,
                title: 'Noch keine Kostenpositionen',
                description: 'Gespeicherte Berechnungen erscheinen hier.',
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.xl,
                  AppSpacing.section,
                ),
                children: [
                  SegmentedButton<CostPeriod>(
                    showSelectedIcon: false,
                    segments: [
                      for (final period in CostPeriod.values)
                        ButtonSegment(
                          value: period,
                          label: Text(_periodLabel(period)),
                        ),
                    ],
                    selected: {_period},
                    onSelectionChanged: (value) =>
                        setState(() => _period = value.single),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  DropdownButtonFormField<CostTypeFilter>(
                    key: const Key('total-cost-type-filter'),
                    initialValue: _typeFilter,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Kostenart'),
                    items: [
                      for (final filter in CostTypeFilter.values)
                        DropdownMenuItem(
                          value: filter,
                          child: Text(_typeFilterLabel(filter)),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _typeFilter = value);
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  DropdownButtonFormField<CostSortOrder>(
                    key: const Key('total-cost-sort'),
                    initialValue: _sortOrder,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Sortieren nach',
                    ),
                    items: [
                      for (final order in CostSortOrder.values)
                        DropdownMenuItem(
                          value: order,
                          child: Text(_sortLabel(order)),
                        ),
                    ],
                    onChanged: (value) {
                      if (value != null) setState(() => _sortOrder = value);
                    },
                  ),
                  if (oneTime.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.sm),
                    SwitchListTile(
                      key: const Key('show-one-time-costs'),
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Einmalige Kosten anzeigen'),
                      subtitle: const Text(
                        'Getrennt von laufenden Periodenkosten',
                      ),
                      value: _showOneTimeCosts,
                      onChanged: (value) =>
                          setState(() => _showOneTimeCosts = value),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    'Laufende Kosten / ${_periodLabel(_period)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  if (recurring.isEmpty)
                    Text(_emptyLabel(_typeFilter))
                  else
                    for (final entry in recurring)
                      _RecurringCostCard(entry: entry, period: _period),
                  const SizedBox(height: AppSpacing.md),
                  _TotalCard(
                    key: const Key('filtered-running-total'),
                    label: 'Laufende Kosten / ${_periodLabel(_period)}',
                    amount: filteredTotals.forPeriod(_period),
                  ),
                  if (_showOneTimeCosts && oneTime.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xxl),
                    Text(
                      'Einmalige Kosten',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    for (final entry in oneTime)
                      _OneTimeCostCard(
                        entry: entry,
                        formattedDate: entry.createdAt == null
                            ? null
                            : _date(entry.createdAt!),
                      ),
                    _TotalCard(
                      label: 'Einmalige Kosten gesamt',
                      amount: oneTimeTotal,
                      emphasized: false,
                    ),
                  ],
                  const SizedBox(height: AppSpacing.xxl),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Sparpotenzial',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          const Text(
                            'Erkenne deine größten laufenden Kosten und simuliere rechnerische Reduzierungen.',
                          ),
                          const SizedBox(height: AppSpacing.md),
                          FilledButton.icon(
                            key: const Key('open-savings-potential'),
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const SavingsPotentialPage(),
                              ),
                            ),
                            icon: const Icon(Icons.insights_outlined),
                            label: const Text('Sparpotenzial ansehen'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _RecurringCostCard extends StatelessWidget {
  const _RecurringCostCard({required this.entry, required this.period});
  final TotalCostEntry entry;
  final CostPeriod period;

  @override
  Widget build(BuildContext context) => Card(
    key: Key('total-entry-${entry.id}'),
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(entry.label, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${entry.source} · '
            '${entry.includeInTotal ? 'Aktiv' : 'Nicht berücksichtigt'}',
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            '${formatCurrency(entry.costFor(period))} / '
            '${switch (period) {
              CostPeriod.day => 'Tag',
              CostPeriod.week => 'Woche',
              CostPeriod.month => 'Monat',
              CostPeriod.year => 'Jahr',
            }}',
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ],
      ),
    ),
  );
}

class _OneTimeCostCard extends StatelessWidget {
  const _OneTimeCostCard({required this.entry, required this.formattedDate});
  final TotalCostEntry entry;
  final String? formattedDate;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(entry.label, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${entry.source} · Einmalig'
            '${formattedDate == null ? '' : ' · $formattedDate'}',
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            formatCurrency(entry.oneTimeAmount ?? 0),
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ],
      ),
    ),
  );
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({
    required this.label,
    required this.amount,
    this.emphasized = true,
    super.key,
  });
  final String label;
  final double amount;
  final bool emphasized;

  @override
  Widget build(BuildContext context) => Card(
    color: emphasized
        ? Theme.of(context).colorScheme.primaryContainer
        : Theme.of(context).colorScheme.surfaceContainerHighest,
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.sm,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleMedium),
          Text(
            formatCurrency(amount),
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    ),
  );
}
