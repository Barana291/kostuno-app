import 'package:flutter/material.dart';
import 'package:kostencheck/core/formatters/number_formatters.dart'
    as number_formatters;
import 'package:kostencheck/core/theme/app_spacing.dart';
import 'package:kostencheck/core/theme/calculator_colors.dart';
import 'package:kostencheck/core/widgets/app_empty_state.dart';
import 'package:kostencheck/core/widgets/app_icon_badge.dart';
import 'package:kostencheck/features/electricity_cost/electricity_cost_page.dart';
import 'package:kostencheck/features/fuel_cost/fuel_cost_page.dart';
import 'package:kostencheck/features/heating_cost/heating_cost_page.dart';
import 'package:kostencheck/features/history/calculation_history_item.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';

class CalculationHistoryPage extends StatefulWidget {
  const CalculationHistoryPage({super.key});

  @override
  State<CalculationHistoryPage> createState() => _CalculationHistoryPageState();
}

class _CalculationHistoryPageState extends State<CalculationHistoryPage> {
  final CalculationHistoryStorage _storage = CalculationHistoryStorage();

  List<CalculationHistoryItem> _items = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final items = await _storage.load();

      if (!mounted) {
        return;
      }

      setState(() {
        _items = items;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Der Berechnungsverlauf konnte nicht geladen werden.'),
        ),
      );
    }
  }

  Future<void> _removeItem(CalculationHistoryItem item) async {
    try {
      await _storage.remove(item.id);

      if (!mounted) {
        return;
      }

      setState(() {
        _items.removeWhere((historyItem) => historyItem.id == item.id);
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Eintrag gelöscht'),
          action: SnackBarAction(
            label: 'Rückgängig',
            onPressed: () async {
              await _storage.add(item);
              if (!mounted) return;
              setState(() {
                _items.add(item);
                _items.sort(
                  (first, second) =>
                      second.createdAt.compareTo(first.createdAt),
                );
              });
            },
          ),
        ),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Der Eintrag konnte nicht gelöscht werden.'),
        ),
      );
    }
  }

  Future<void> _clearHistory() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Verlauf löschen?'),
          content: const Text(
            'Alle gespeicherten Berechnungen werden dauerhaft gelöscht.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('Abbrechen'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('Löschen'),
            ),
          ],
        );
      },
    );

    if (shouldClear != true) {
      return;
    }

    try {
      await _storage.clear();

      if (!mounted) {
        return;
      }

      setState(() {
        _items.clear();
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Der Verlauf konnte nicht gelöscht werden.'),
        ),
      );
    }
  }

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$day.$month.${date.year} · $hour:$minute Uhr';
  }

  IconData _iconForType(CalculationType type) {
    return switch (type) {
      CalculationType.fuel => Icons.directions_car_outlined,
      CalculationType.electricity => Icons.bolt_outlined,
      CalculationType.heating => Icons.thermostat_outlined,
    };
  }

  void _openItem(CalculationHistoryItem item) {
    final inputs = item.inputs;
    if (inputs == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Für diesen älteren Eintrag sind keine Eingaben verfügbar.',
          ),
        ),
      );
      return;
    }

    final page = switch (inputs) {
      FuelCalculationInputs() => FuelCostPage(
        initialValues: inputs,
        initialLabel: item.label,
      ),
      ElectricityCalculationInputs() => ElectricityCostPage(
        initialValues: inputs,
        initialLabel: item.label,
      ),
      HeatingCalculationInputs() => HeatingCostPage(
        initialValues: inputs,
        initialLabel: item.label,
      ),
    };
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Verlauf'),
        actions: [
          if (_items.isNotEmpty)
            IconButton(
              tooltip: 'Gesamten Verlauf löschen',
              onPressed: _clearHistory,
              color: Theme.of(context).colorScheme.error,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _items.isEmpty
            ? const AppEmptyState(
                icon: Icons.history_outlined,
                title: 'Noch keine Berechnungen',
                description: 'Gespeicherte Berechnungen erscheinen hier.',
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.xl,
                  AppSpacing.section,
                ),
                itemCount: _items.length,
                separatorBuilder: (_, _) {
                  return const SizedBox(height: AppSpacing.md);
                },
                itemBuilder: (context, index) {
                  final item = _items[index];

                  return _HistoryCard(
                    item: item,
                    icon: _iconForType(item.type),
                    formattedDate: _formatDate(item.createdAt),
                    monthlyCost: number_formatters.formatCurrency(
                      item.monthlyCost,
                    ),
                    yearlyCost: number_formatters.formatCurrency(
                      item.yearlyCost,
                    ),
                    onDelete: () {
                      _removeItem(item);
                    },
                    onTap: item.inputs == null ? null : () => _openItem(item),
                  );
                },
              ),
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  const _HistoryCard({
    required this.item,
    required this.icon,
    required this.formattedDate,
    required this.monthlyCost,
    required this.yearlyCost,
    required this.onDelete,
    required this.onTap,
  });

  final CalculationHistoryItem item;
  final IconData icon;
  final String formattedDate;
  final String monthlyCost;
  final String yearlyCost;
  final VoidCallback onDelete;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final badgeColors = switch (item.type) {
      CalculationType.fuel => CalculatorColors.fuel(brightness),
      CalculationType.electricity => CalculatorColors.electricity(brightness),
      CalculationType.heating => CalculatorColors.heating(brightness),
    };

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.lg,
            AppSpacing.sm,
            AppSpacing.lg,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  AppIconBadge(
                    key: Key('history-badge-${item.id}'),
                    icon: icon,
                    backgroundColor: badgeColors.background,
                    foregroundColor: badgeColors.foreground,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.label ?? item.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        if (item.label != null) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            item.title,
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(
                                  color: Theme.of(
                                    context,
                                  ).colorScheme.onSurfaceVariant,
                                ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          formattedDate,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Eintrag löschen',
                    onPressed: onDelete,
                    color: Theme.of(context).colorScheme.error,
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                item.summary,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const Divider(height: AppSpacing.xxl),
              _HistoryResultRow(label: 'Pro Monat', value: monthlyCost),
              _HistoryResultRow(label: 'Pro Jahr', value: yearlyCost),
            ],
          ),
        ),
      ),
    );
  }
}

class _HistoryResultRow extends StatelessWidget {
  const _HistoryResultRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
