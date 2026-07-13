import 'package:flutter/material.dart';
import 'package:kostencheck/core/theme/app_spacing.dart';

class CostSummaryItem {
  const CostSummaryItem({required this.label, required this.value});

  final String label;
  final String value;
}

class CostSummaryCard extends StatelessWidget {
  const CostSummaryCard({
    required this.title,
    required this.primaryItems,
    super.key,
    this.secondaryItems = const [],
  });

  final String title;
  final List<CostSummaryItem> primaryItems;
  final List<CostSummaryItem> secondaryItems;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      color: colors.primaryContainer.withValues(alpha: 0.5),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.lg),
            for (final item in primaryItems)
              _SummaryRow(item: item, isPrimary: true),
            if (secondaryItems.isNotEmpty) ...[
              const Divider(height: AppSpacing.section),
              for (final item in secondaryItems)
                _SummaryRow(item: item, isPrimary: false),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.item, required this.isPrimary});

  final CostSummaryItem item;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final labelStyle = isPrimary
        ? theme.textTheme.titleMedium
        : theme.textTheme.bodyLarge;
    final valueStyle = isPrimary
        ? theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w800,
          )
        : theme.textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(item.label, style: labelStyle)),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              item.value,
              style: valueStyle,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
