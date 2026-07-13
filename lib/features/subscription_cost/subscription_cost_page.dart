import 'package:flutter/material.dart';
import 'package:kostencheck/features/subscription_cost/subscription_cost_calculator.dart';
import 'package:kostencheck/features/subscription_cost/subscription_item.dart';
import 'package:kostencheck/features/subscription_cost/subscription_storage.dart';

class SubscriptionCostPage extends StatefulWidget {
  const SubscriptionCostPage({super.key});

  @override
  State<SubscriptionCostPage> createState() => _SubscriptionCostPageState();
}

class _SubscriptionCostPageState extends State<SubscriptionCostPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _amountController = TextEditingController();

  final List<SubscriptionItem> _subscriptions = [];
  final SubscriptionStorage _storage = SubscriptionStorage();

  BillingCycle _selectedCycle = BillingCycle.monthly;

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSubscriptions();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadSubscriptions() async {
    try {
      final savedSubscriptions = await _storage.load();

      if (!mounted) {
        return;
      }

      setState(() {
        _subscriptions
          ..clear()
          ..addAll(savedSubscriptions);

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
          content: Text('Die gespeicherten Abos konnten nicht geladen werden.'),
        ),
      );
    }
  }

  Future<void> _saveSubscriptions() async {
    try {
      await _storage.save(_subscriptions);
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Die Abos konnten nicht gespeichert werden.'),
        ),
      );
    }
  }

  double? _parseNumber(String value) {
    return double.tryParse(value.trim().replaceAll(',', '.'));
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Bitte einen Namen eingeben.';
    }

    return null;
  }

  String? _validateAmount(String? value) {
    final amount = _parseNumber(value ?? '');

    if (amount == null || amount <= 0) {
      return 'Bitte einen gültigen Preis eingeben.';
    }

    return null;
  }

  Future<void> _addSubscription() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final subscription = SubscriptionItem(
      name: _nameController.text.trim(),
      amount: _parseNumber(_amountController.text)!,
      billingCycle: _selectedCycle,
    );

    setState(() {
      _subscriptions.add(subscription);
      _selectedCycle = BillingCycle.monthly;
    });

    _nameController.clear();
    _amountController.clear();

    FocusScope.of(context).unfocus();

    await _saveSubscriptions();
  }

  Future<void> _removeSubscription(int index) async {
    setState(() {
      _subscriptions.removeAt(index);
    });

    await _saveSubscriptions();
  }

  String _formatCurrency(double value) {
    return '${value.toStringAsFixed(2).replaceAll('.', ',')} €';
  }

  String _billingCycleLabel(BillingCycle cycle) {
    return switch (cycle) {
      BillingCycle.monthly => 'monatlich',
      BillingCycle.yearly => 'jährlich',
    };
  }

  @override
  Widget build(BuildContext context) {
    final result = calculateSubscriptionCosts(_subscriptions);

    return Scaffold(
      appBar: AppBar(title: const Text('Abo-Kosten')),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    'Behalte deine Abos im Blick',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Füge deine laufenden Abonnements hinzu und sieh, '
                    'was sie dich pro Monat und Jahr kosten.',
                  ),
                  const SizedBox(height: 24),
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _nameController,
                          validator: _validateName,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Name des Abos',
                            hintText: 'Netflix',
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _amountController,
                          validator: _validateAmount,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'Preis',
                            suffixText: '€',
                            hintText: '13,99',
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Abrechnung',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<BillingCycle>(
                          segments: const [
                            ButtonSegment<BillingCycle>(
                              value: BillingCycle.monthly,
                              label: Text('Monatlich'),
                              icon: Icon(Icons.calendar_view_month_outlined),
                            ),
                            ButtonSegment<BillingCycle>(
                              value: BillingCycle.yearly,
                              label: Text('Jährlich'),
                              icon: Icon(Icons.calendar_today_outlined),
                            ),
                          ],
                          selected: {_selectedCycle},
                          onSelectionChanged: (selection) {
                            setState(() {
                              _selectedCycle = selection.first;
                            });
                          },
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: _addSubscription,
                          icon: const Icon(Icons.add),
                          label: const Padding(
                            padding: EdgeInsets.symmetric(vertical: 14),
                            child: Text('Abo hinzufügen'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Deine Abos',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  if (_subscriptions.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'Noch keine Abonnements hinzugefügt.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    )
                  else
                    for (var index = 0; index < _subscriptions.length; index++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _SubscriptionCard(
                          subscription: _subscriptions[index],
                          formattedAmount: _formatCurrency(
                            _subscriptions[index].amount,
                          ),
                          billingCycleLabel: _billingCycleLabel(
                            _subscriptions[index].billingCycle,
                          ),
                          monthlyEquivalent: _formatCurrency(
                            _subscriptions[index].monthlyCost,
                          ),
                          onDelete: () {
                            _removeSubscription(index);
                          },
                        ),
                      ),
                  if (_subscriptions.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    _TotalCard(
                      monthlyCost: _formatCurrency(result.monthlyCost),
                      yearlyCost: _formatCurrency(result.yearlyCost),
                      fiveYearCost: _formatCurrency(result.fiveYearCost),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _SubscriptionCard extends StatelessWidget {
  const _SubscriptionCard({
    required this.subscription,
    required this.formattedAmount,
    required this.billingCycleLabel,
    required this.monthlyEquivalent,
    required this.onDelete,
  });

  final SubscriptionItem subscription;
  final String formattedAmount;
  final String billingCycleLabel;
  final String monthlyEquivalent;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isYearly = subscription.billingCycle == BillingCycle.yearly;

    return Card(
      child: ListTile(
        contentPadding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        leading: const CircleAvatar(child: Icon(Icons.subscriptions_outlined)),
        title: Text(subscription.name),
        subtitle: Text(
          isYearly
              ? '$formattedAmount jährlich · '
                    '$monthlyEquivalent pro Monat'
              : '$formattedAmount $billingCycleLabel',
        ),
        trailing: IconButton(
          tooltip: 'Abo entfernen',
          onPressed: onDelete,
          icon: const Icon(Icons.delete_outline),
        ),
      ),
    );
  }
}

class _TotalCard extends StatelessWidget {
  const _TotalCard({
    required this.monthlyCost,
    required this.yearlyCost,
    required this.fiveYearCost,
  });

  final String monthlyCost;
  final String yearlyCost;
  final String fiveYearCost;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Gesamtkosten', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            _ResultRow(
              label: 'Pro Monat',
              value: monthlyCost,
              emphasized: true,
            ),
            _ResultRow(label: 'Pro Jahr', value: yearlyCost, emphasized: true),
            const Divider(height: 32),
            _ResultRow(label: 'In fünf Jahren', value: fiveYearCost),
          ],
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final style = emphasized
        ? Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
        : Theme.of(context).textTheme.bodyLarge;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
