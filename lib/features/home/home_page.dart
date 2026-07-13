import 'package:flutter/material.dart';
import 'package:kostencheck/features/electricity_cost/electricity_cost_page.dart';
import 'package:kostencheck/features/fuel_cost/fuel_cost_page.dart';
import 'package:kostencheck/features/history/calculation_history_page.dart';
import 'package:kostencheck/features/settings/settings_page.dart'
    as app_settings;
import 'package:kostencheck/features/subscription_cost/subscription_cost_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('KostenCheck'),
        actions: [
          IconButton(
            tooltip: 'Berechnungsverlauf',
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CalculationHistoryPage(),
                ),
              );
            },
          ),
          IconButton(
            tooltip: 'Einstellungen',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const app_settings.SettingsPage(),
                ),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              'Was möchtest du berechnen?',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'Berechne deine tatsächlichen Alltagskosten '
              'in wenigen Sekunden.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 24),
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: const CircleAvatar(
                  child: Icon(Icons.directions_car_outlined),
                ),
                title: const Text('Fahrtkosten'),
                subtitle: const Text(
                  'Kraftstoffkosten pro Tag, Monat und Jahr',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FuelCostPage(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: const CircleAvatar(child: Icon(Icons.bolt_outlined)),
                title: const Text('Stromkosten'),
                subtitle: const Text('Stromverbrauch und Kosten von Geräten'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ElectricityCostPage(),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: const CircleAvatar(
                  child: Icon(Icons.subscriptions_outlined),
                ),
                title: const Text('Abo-Kosten'),
                subtitle: const Text(
                  'Monatliche und jährliche Abos zusammenrechnen',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const SubscriptionCostPage(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
