import 'package:flutter/material.dart';
import 'package:kostencheck/core/theme/app_spacing.dart';
import 'package:kostencheck/core/theme/app_theme_controller.dart';
import 'package:kostencheck/core/widgets/app_icon_badge.dart';
import 'package:kostencheck/core/widgets/app_page_header.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:kostencheck/features/kostuno_plus/kostuno_plus_page.dart';
import 'package:kostencheck/features/settings/about_kostuno_page.dart';
import 'package:kostencheck/features/subscription_cost/subscription_storage.dart';
import 'package:package_info_plus/package_info_plus.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({this.packageInfoLoader, this.uriLauncher, super.key});

  final Future<PackageInfo> Function()? packageInfoLoader;
  final Future<bool> Function(Uri)? uriLauncher;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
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
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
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
        SubscriptionStorage().clear(),
        CalculationHistoryStorage().clear(),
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
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.section,
          ),
          children: [
            const AppPageHeader(
              title: 'App und Daten',
              description:
                  'Verwalte die lokal gespeicherten Inhalte von Kostuno.',
            ),
            const SizedBox(height: AppSpacing.section),
            const _SectionTitle(title: 'Darstellung'),
            const SizedBox(height: AppSpacing.md),
            const _ThemeModeSelector(),
            const SizedBox(height: AppSpacing.section),
            const _SectionTitle(title: 'Daten'),
            const SizedBox(height: AppSpacing.md),
            const Card(
              child: ListTile(
                contentPadding: EdgeInsets.all(AppSpacing.lg),
                leading: AppIconBadge(icon: Icons.phone_android_outlined),
                title: Text('Lokale Speicherung'),
                subtitle: Text(
                  'Abos und Berechnungen werden nur auf diesem '
                  'Gerät gespeichert.',
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Card(
              color: Theme.of(
                context,
              ).colorScheme.errorContainer.withValues(alpha: 0.35),
              child: ListTile(
                contentPadding: const EdgeInsets.all(AppSpacing.lg),
                enabled: !_isDeleting,
                leading: AppIconBadge(
                  icon: Icons.delete_forever_outlined,
                  backgroundColor: Theme.of(context).colorScheme.errorContainer,
                  foregroundColor: Theme.of(
                    context,
                  ).colorScheme.onErrorContainer,
                ),
                title: Text(
                  'Alle Daten löschen',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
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
            const SizedBox(height: AppSpacing.section),
            const _SectionTitle(title: 'Kostuno+'),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: ListTile(
                key: const Key('kostuno-plus-entry'),
                contentPadding: const EdgeInsets.all(AppSpacing.lg),
                leading: const AppIconBadge(icon: Icons.add_circle_outline),
                title: const Text('Kostuno+'),
                subtitle: const Text(
                  'Bald verfügbar · Sicherung, Export und detailliertere Auswertungen',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => KostunoPlusPage(
                      packageInfoLoader: widget.packageInfoLoader,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.section),
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(AppSpacing.lg),
                leading: const AppIconBadge(icon: Icons.info_outline),
                title: const Text('Über Kostuno'),
                subtitle: const Text(
                  'App-Informationen, Support und Rechtliches',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => AboutKostunoPage(
                        packageInfoLoader: widget.packageInfoLoader,
                        uriLauncher: widget.uriLauncher,
                      ),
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

class _ThemeModeSelector extends StatelessWidget {
  const _ThemeModeSelector();

  @override
  Widget build(BuildContext context) {
    final controller = AppThemeScope.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: SegmentedButton<ThemeMode>(
          segments: const [
            ButtonSegment(
              value: ThemeMode.system,
              icon: Icon(Icons.settings_brightness_outlined),
              label: Text('Systemstandard'),
            ),
            ButtonSegment(
              value: ThemeMode.light,
              icon: Icon(Icons.light_mode_outlined),
              label: Text('Hell'),
            ),
            ButtonSegment(
              value: ThemeMode.dark,
              icon: Icon(Icons.dark_mode_outlined),
              label: Text('Dunkel'),
            ),
          ],
          selected: {controller.themeMode},
          onSelectionChanged: (selection) {
            controller.setThemeMode(selection.single);
          },
          showSelectedIcon: false,
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: Theme.of(context).textTheme.titleLarge);
  }
}
