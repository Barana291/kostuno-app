import 'package:flutter/material.dart';
import 'package:kostencheck/core/formatters/number_formatters.dart';
import 'package:kostencheck/core/theme/app_spacing.dart';
import 'package:kostencheck/core/widgets/app_empty_state.dart';
import 'package:kostencheck/core/widgets/app_icon_badge.dart';
import 'package:kostencheck/core/widgets/app_page_header.dart';
import 'package:kostencheck/core/widgets/app_section_card.dart';
import 'package:kostencheck/core/widgets/cost_summary_card.dart';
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
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.xl,
                  AppSpacing.md,
                  AppSpacing.xl,
                  AppSpacing.section,
                ),
                children: [
                  const AppPageHeader(
                    title: 'Abos im Blick behalten',
                    description:
                        'Erfasse deine laufenden Abonnements und sieh die '
                        'Gesamtkosten auf einen Blick.',
                  ),
                  const SizedBox(height: AppSpacing.xxl),
                  AppSectionCard(
                    title: 'Abo hinzufügen',
                    icon: Icons.add_card_outlined,
                    child: Form(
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
                              hintText: 'Streamingdienst',
                            ),
                          ),
                          const SizedBox(height: AppSpacing.lg),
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
                          const SizedBox(height: AppSpacing.lg),
                          Text(
                            'Abrechnung',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          SegmentedButton<BillingCycle>(
                            expandedInsets: EdgeInsets.zero,
                            showSelectedIcon: false,
                            segments: const [
                              ButtonSegment<BillingCycle>(
                                value: BillingCycle.monthly,
                                label: Text('Monatlich'),
                              ),
                              ButtonSegment<BillingCycle>(
                                value: BillingCycle.yearly,
                                label: Text('Jährlich'),
                              ),
                            ],
                            selected: {_selectedCycle},
                            onSelectionChanged: (selection) {
                              setState(() {
                                _selectedCycle = selection.first;
                              });
                            },
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          FilledButton.icon(
                            onPressed: _addSubscription,
                            icon: const Icon(Icons.add),
                            label: const Text('Abo hinzufügen'),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_subscriptions.isNotEmpty) ...[
                    const SizedBox(height: AppSpacing.xxl),
                    CostSummaryCard(
                      title: 'Gesamtkosten',
                      primaryItems: [
                        CostSummaryItem(
                          label: 'Pro Monat',
                          value: formatCurrency(result.monthlyCost),
                        ),
                        CostSummaryItem(
                          label: 'Pro Jahr',
                          value: formatCurrency(result.yearlyCost),
                        ),
                      ],
                      secondaryItems: [
                        CostSummaryItem(
                          label: 'In fünf Jahren',
                          value: formatCurrency(result.fiveYearCost),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacing.section),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Deine Abos',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ),
                      if (_subscriptions.isNotEmpty)
                        Text(
                          '${_subscriptions.length}',
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                color: Theme.of(
                                  context,
                                ).colorScheme.onSurfaceVariant,
                              ),
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (_subscriptions.isEmpty)
                    const AppEmptyState(
                      icon: Icons.subscriptions_outlined,
                      title: 'Noch keine Abos',
                      description:
                          'Hinzugefügte Abonnements erscheinen an dieser Stelle.',
                    )
                  else
                    for (var index = 0; index < _subscriptions.length; index++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.md),
                        child: _SubscriptionCard(
                          subscription: _subscriptions[index],
                          formattedAmount: formatCurrency(
                            _subscriptions[index].amount,
                          ),
                          billingCycleLabel: _billingCycleLabel(
                            _subscriptions[index].billingCycle,
                          ),
                          monthlyEquivalent: formatCurrency(
                            _subscriptions[index].monthlyCost,
                          ),
                          onDelete: () {
                            _removeSubscription(index);
                          },
                        ),
                      ),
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
        contentPadding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.sm,
          AppSpacing.sm,
        ),
        leading: const AppIconBadge(icon: Icons.subscriptions_outlined),
        title: Text(
          subscription.name,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Text(
          isYearly
              ? '$formattedAmount jährlich · '
                    '$monthlyEquivalent pro Monat'
              : '$formattedAmount $billingCycleLabel',
        ),
        trailing: IconButton(
          tooltip: 'Abo entfernen',
          onPressed: onDelete,
          color: Theme.of(context).colorScheme.error,
          icon: const Icon(Icons.delete_outline_rounded),
        ),
      ),
    );
  }
}
