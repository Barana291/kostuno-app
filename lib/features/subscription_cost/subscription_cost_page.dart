import 'package:flutter/material.dart';
import 'package:kostencheck/core/formatters/number_formatters.dart';
import 'package:kostencheck/core/formatters/input_parsers.dart';
import 'package:kostencheck/core/theme/app_spacing.dart';
import 'package:kostencheck/core/widgets/app_empty_state.dart';
import 'package:kostencheck/core/widgets/app_icon_badge.dart';
import 'package:kostencheck/core/widgets/app_page_header.dart';
import 'package:kostencheck/core/widgets/app_number_field.dart';
import 'package:kostencheck/core/widgets/app_section_card.dart';
import 'package:kostencheck/features/subscription_cost/subscription_item.dart';
import 'package:kostencheck/features/subscription_cost/subscription_storage.dart';
import 'package:kostencheck/features/total_costs/total_costs_controller.dart';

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
    return parseLocalizedDouble(value);
  }

  String? _validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Bitte einen Namen eingeben.';
    }

    return null;
  }

  String? _validateAmount(String? value) {
    final amount = _parseNumber(value ?? '');

    if (amount == null || !amount.isFinite || amount <= 0) {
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
      includeInTotal: true,
    );

    setState(() {
      _subscriptions.add(subscription);
      _selectedCycle = BillingCycle.monthly;
    });

    _nameController.clear();
    _amountController.clear();

    FocusScope.of(context).unfocus();

    await _saveSubscriptions();
    if (mounted) await TotalCostsScope.maybeOf(context)?.refresh();
  }

  Future<void> _confirmRemoveSubscription(int index) async {
    final subscription = _subscriptions[index];
    final shouldRemove = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${subscription.name} wirklich löschen?'),
        content: const Text(
          'Das Abonnement wird dauerhaft von diesem Gerät gelöscht.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Löschen'),
          ),
        ],
      ),
    );

    if (shouldRemove != true || !mounted) {
      return;
    }

    setState(() {
      _subscriptions.removeAt(index);
    });

    await _saveSubscriptions();
    if (mounted) await TotalCostsScope.maybeOf(context)?.refresh();
  }

  Future<void> _editSubscription(int index) async {
    final subscription = _subscriptions[index];

    final editedSubscription = await showDialog<SubscriptionItem>(
      context: context,
      builder: (context) => _EditSubscriptionDialog(
        subscription: subscription,
        validateName: _validateName,
        validateAmount: _validateAmount,
        parseNumber: _parseNumber,
      ),
    );

    if (editedSubscription == null || !mounted) {
      return;
    }

    setState(() {
      _subscriptions[index] = editedSubscription;
    });

    await _saveSubscriptions();
    if (mounted) await TotalCostsScope.maybeOf(context)?.refresh();
  }

  String _billingCycleLabel(BillingCycle cycle) {
    return switch (cycle) {
      BillingCycle.monthly => 'monatlich',
      BillingCycle.yearly => 'jährlich',
    };
  }

  @override
  Widget build(BuildContext context) {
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
                        'Erfasse und verwalte deine laufenden Abonnements.',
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
                              suffixIcon: AppInputUnit('€'),
                              suffixIconConstraints: BoxConstraints(
                                minWidth: 0,
                                minHeight: 0,
                              ),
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
                          key: Key('subscription-card-$index'),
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
                            _confirmRemoveSubscription(index);
                          },
                          onTap: () {
                            _editSubscription(index);
                          },
                          onIncludedChanged: (value) async {
                            final totalsController = TotalCostsScope.maybeOf(
                              context,
                            );
                            setState(() {
                              _subscriptions[index] = _subscriptions[index]
                                  .copyWith(includeInTotal: value);
                            });
                            await _saveSubscriptions();
                            if (mounted) {
                              await totalsController?.refresh();
                            }
                          },
                        ),
                      ),
                ],
              ),
      ),
    );
  }
}

class _EditSubscriptionDialog extends StatefulWidget {
  const _EditSubscriptionDialog({
    required this.subscription,
    required this.validateName,
    required this.validateAmount,
    required this.parseNumber,
  });

  final SubscriptionItem subscription;
  final FormFieldValidator<String> validateName;
  final FormFieldValidator<String> validateAmount;
  final double? Function(String) parseNumber;

  @override
  State<_EditSubscriptionDialog> createState() =>
      _EditSubscriptionDialogState();
}

class _EditSubscriptionDialogState extends State<_EditSubscriptionDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late BillingCycle _billingCycle;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.subscription.name);
    _amountController = TextEditingController(
      text: widget.subscription.amount.toString().replaceAll('.', ','),
    );
    _billingCycle = widget.subscription.billingCycle;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    Navigator.of(context).pop(
      SubscriptionItem(
        name: _nameController.text.trim(),
        amount: widget.parseNumber(_amountController.text)!,
        billingCycle: _billingCycle,
        includeInTotal: widget.subscription.includeInTotal,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Abo bearbeiten'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('edit-subscription-name'),
                controller: _nameController,
                validator: widget.validateName,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                key: const Key('edit-subscription-amount'),
                controller: _amountController,
                validator: widget.validateAmount,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Preis',
                  suffixIcon: AppInputUnit('€'),
                  suffixIconConstraints: BoxConstraints(
                    minWidth: 0,
                    minHeight: 0,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Abrechnung', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: AppSpacing.sm),
              SegmentedButton<BillingCycle>(
                expandedInsets: EdgeInsets.zero,
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: BillingCycle.monthly,
                    label: Text('Monatlich'),
                  ),
                  ButtonSegment(
                    value: BillingCycle.yearly,
                    label: Text('Jährlich'),
                  ),
                ],
                selected: {_billingCycle},
                onSelectionChanged: (selection) {
                  setState(() {
                    _billingCycle = selection.single;
                  });
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Abbrechen'),
        ),
        FilledButton(onPressed: _save, child: const Text('Speichern')),
      ],
    );
  }
}

class _SubscriptionCard extends StatelessWidget {
  const _SubscriptionCard({
    super.key,
    required this.subscription,
    required this.formattedAmount,
    required this.billingCycleLabel,
    required this.monthlyEquivalent,
    required this.onDelete,
    required this.onTap,
    required this.onIncludedChanged,
  });

  final SubscriptionItem subscription;
  final String formattedAmount;
  final String billingCycleLabel;
  final String monthlyEquivalent;
  final VoidCallback onDelete;
  final VoidCallback onTap;
  final ValueChanged<bool> onIncludedChanged;

  @override
  Widget build(BuildContext context) {
    final isYearly = subscription.billingCycle == BillingCycle.yearly;

    return Card(
      child: Column(
        children: [
          ListTile(
            onTap: onTap,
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
          const Divider(height: 1),
          SwitchListTile(
            key: Key('include-subscription-${subscription.name}'),
            title: const Text('In Gesamtkosten berücksichtigen'),
            value: subscription.includeInTotal,
            onChanged: onIncludedChanged,
          ),
        ],
      ),
    );
  }
}
