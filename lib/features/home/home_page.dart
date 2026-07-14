import 'package:flutter/material.dart';
import 'package:kostencheck/core/theme/app_spacing.dart';
import 'package:kostencheck/core/theme/calculator_colors.dart';
import 'package:kostencheck/core/widgets/app_icon_badge.dart';
import 'package:kostencheck/core/widgets/app_page_header.dart';
import 'package:kostencheck/features/electricity_cost/electricity_cost_page.dart';
import 'package:kostencheck/features/fuel_cost/fuel_cost_page.dart';
import 'package:kostencheck/features/heating_cost/heating_cost_page.dart';
import 'package:kostencheck/features/subscription_cost/subscription_cost_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final brightness = Theme.of(context).brightness;
    final fuelColors = CalculatorColors.fuel(brightness);
    final electricityColors = CalculatorColors.electricity(brightness);
    final heatingColors = CalculatorColors.heating(brightness);
    final subscriptionColors = CalculatorColors.subscription(brightness);
    return Scaffold(
      appBar: AppBar(title: const Text('KostenCheck')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.section,
          ),
          children: [
            const AppPageHeader(
              title: 'Kosten einfach verstehen',
              description:
                  'Wähle einen Rechner und erhalte einen klaren Überblick.',
            ),
            const SizedBox(height: AppSpacing.xxl),
            _CalculatorCard(
              key: const Key('calculator-card-fuel'),
              icon: Icons.directions_car_outlined,
              badgeKey: const Key('calculator-badge-fuel'),
              title: 'Fahrtkosten',
              description: 'Kraftstoffkosten für deine regelmäßigen Fahrten',
              backgroundColor: fuelColors.background,
              foregroundColor: fuelColors.foreground,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const FuelCostPage()),
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            _CalculatorCard(
              key: const Key('calculator-card-electricity'),
              icon: Icons.bolt_outlined,
              badgeKey: const Key('calculator-badge-electricity'),
              title: 'Stromkosten',
              description: 'Verbrauch und Kosten einzelner Geräte',
              backgroundColor: electricityColors.background,
              foregroundColor: electricityColors.foreground,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const ElectricityCostPage(),
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            _CalculatorCard(
              key: const Key('calculator-card-heating'),
              icon: Icons.thermostat_outlined,
              badgeKey: const Key('calculator-badge-heating'),
              title: 'Heizkosten',
              description: 'Verbrauch, Grundpreis und Kosten pro Wohnfläche',
              backgroundColor: heatingColors.background,
              foregroundColor: heatingColors.foreground,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const HeatingCostPage(),
                  ),
                );
              },
            ),
            const SizedBox(height: AppSpacing.md),
            _CalculatorCard(
              key: const Key('calculator-card-subscription'),
              icon: Icons.subscriptions_outlined,
              badgeKey: const Key('calculator-badge-subscription'),
              title: 'Abo-Kosten',
              description: 'Laufende Abonnements und Gesamtkosten',
              backgroundColor: subscriptionColors.background,
              foregroundColor: subscriptionColors.foreground,
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const SubscriptionCostPage(),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _CalculatorCard extends StatelessWidget {
  const _CalculatorCard({
    required this.icon,
    required this.badgeKey,
    required this.title,
    required this.description,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final Key badgeKey;
  final String title;
  final String description;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            children: [
              AppIconBadge(
                key: badgeKey,
                icon: icon,
                backgroundColor: backgroundColor,
                foregroundColor: foregroundColor,
              ),
              const SizedBox(width: AppSpacing.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 18,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
