import 'package:flutter/material.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:kostencheck/features/subscription_cost/subscription_storage.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final SubscriptionStorage _subscriptionStorage = SubscriptionStorage();

  final CalculationHistoryStorage _historyStorage = CalculationHistoryStorage();

  bool _isDeleting = false;

  Future<void> _deleteAllData() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Alle Daten löschen?'),
          content: const Text(
            'Alle gespeicherten Abos und Berechnungen werden '
            'dauerhaft von diesem Gerät gelöscht.',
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
              child: const Text('Daten löschen'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true) {
      return;
    }

    setState(() {
      _isDeleting = true;
    });

    try {
      await Future.wait([
        _subscriptionStorage.clear(),
        _historyStorage.clear(),
      ]);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Alle gespeicherten Daten wurden gelöscht.'),
        ),
      );
    } catch (_) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Die gespeicherten Daten konnten nicht gelöscht werden.',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isDeleting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Einstellungen')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text('Daten', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            const Card(
              child: ListTile(
                leading: CircleAvatar(
                  child: Icon(Icons.phone_android_outlined),
                ),
                title: Text('Lokale Speicherung'),
                subtitle: Text(
                  'Abos und Berechnungen werden nur auf diesem '
                  'Gerät gespeichert.',
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                enabled: !_isDeleting,
                leading: const CircleAvatar(
                  child: Icon(Icons.delete_forever_outlined),
                ),
                title: const Text('Alle Daten löschen'),
                subtitle: const Text(
                  'Abos und Berechnungsverlauf zurücksetzen',
                ),
                trailing: _isDeleting
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.chevron_right),
                onTap: _isDeleting ? null : _deleteAllData,
              ),
            ),
            const SizedBox(height: 28),
            Text('Über die App', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 12),
            const Card(
              child: ListTile(
                leading: CircleAvatar(child: Icon(Icons.info_outline)),
                title: Text('KostenCheck'),
                subtitle: Text('Berechne und verwalte deine Alltagskosten.'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
