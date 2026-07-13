import 'package:flutter/material.dart';
import 'package:kostencheck/core/formatters/number_formatters.dart'
    as number_formatters;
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

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Eintrag wurde gelöscht.')));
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
    };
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
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _items.isEmpty
            ? const _EmptyHistory()
            : ListView.separated(
                padding: const EdgeInsets.all(20),
                itemCount: _items.length,
                separatorBuilder: (_, _) {
                  return const SizedBox(height: 12);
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
                  );
                },
              ),
      ),
    );
  }
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.history_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'Noch keine Berechnungen',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Deine gespeicherten Fahrt- und Stromkosten '
              'erscheinen später hier.',
              textAlign: TextAlign.center,
            ),
          ],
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
  });

  final CalculationHistoryItem item;
  final IconData icon;
  final String formattedDate;
  final String monthlyCost;
  final String yearlyCost;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(child: Icon(icon)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        formattedDate,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Eintrag löschen',
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(item.summary),
            const Divider(height: 28),
            _HistoryResultRow(label: 'Pro Monat', value: monthlyCost),
            _HistoryResultRow(label: 'Pro Jahr', value: yearlyCost),
          ],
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
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
