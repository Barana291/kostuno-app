import 'package:flutter/material.dart';
import 'package:kostencheck/core/theme/app_spacing.dart';
import 'package:kostencheck/core/theme/app_theme_controller.dart';
import 'package:kostencheck/core/widgets/app_icon_badge.dart';
import 'package:kostencheck/core/widgets/app_page_header.dart';
import 'package:kostencheck/features/history/calculation_history_storage.dart';
import 'package:kostencheck/features/subscription_cost/subscription_storage.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({this.packageInfoLoader, this.uriLauncher, super.key});

  final Future<PackageInfo> Function()? packageInfoLoader;
  final Future<bool> Function(Uri)? uriLauncher;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  static final Uri _supportUri = Uri(
    scheme: 'mailto',
    path: 'support@kostuno.de',
  );
  static final Uri _websiteUri = Uri.parse('https://kostuno.de');
  static final Uri _privacyUri = Uri.parse('https://kostuno.de/datenschutz');
  static final Uri _imprintUri = Uri.parse('https://kostuno.de/impressum');

  bool _isDeleting = false;
  late final Future<PackageInfo> _packageInfo;

  @override
  void initState() {
    super.initState();
    _packageInfo = (widget.packageInfoLoader ?? PackageInfo.fromPlatform)();
  }

  Future<bool> _launchExternally(Uri uri) {
    final customLauncher = widget.uriLauncher;
    if (customLauncher != null) {
      return customLauncher(uri);
    }
    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openUri(Uri uri) async {
    try {
      final launched = await _launchExternally(uri);
      if (launched || !mounted) {
        return;
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Der Link konnte nicht geöffnet werden.')),
    );
  }

  Future<void> _showLicenses() async {
    PackageInfo? packageInfo;
    try {
      packageInfo = await _packageInfo;
    } catch (_) {
      packageInfo = null;
    }
    if (!mounted) {
      return;
    }
    showLicensePage(
      context: context,
      applicationName: 'Kostuno',
      applicationVersion: packageInfo == null
          ? null
          : '${packageInfo.version} (Build ${packageInfo.buildNumber})',
    );
  }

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
            const _SectionTitle(title: 'Über Kostuno'),
            const SizedBox(height: AppSpacing.md),
            Card(
              child: Column(
                children: [
                  const ListTile(
                    contentPadding: EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.lg,
                      AppSpacing.sm,
                    ),
                    leading: AppIconBadge(icon: Icons.info_outline),
                    title: Text('Kostuno'),
                    subtitle: Text(
                      'Kostuno hilft dir, Fahrt-, Strom-, Heiz- und '
                      'Abokosten einfach zu berechnen und zu verwalten.',
                    ),
                  ),
                  FutureBuilder<PackageInfo>(
                    future: _packageInfo,
                    builder: (context, snapshot) {
                      final info = snapshot.data;
                      final version = info == null
                          ? 'Version wird geladen'
                          : 'Version ${info.version} (Build ${info.buildNumber})';
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                        ),
                        leading: const Icon(Icons.tag_outlined),
                        title: Text(version),
                      );
                    },
                  ),
                  const ListTile(
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    leading: Icon(Icons.alternate_email),
                    title: Text('Support'),
                    subtitle: Text('support@kostuno.de'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    leading: const Icon(Icons.mail_outline),
                    title: const Text('Support kontaktieren'),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => _openUri(_supportUri),
                  ),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    leading: const Icon(Icons.language_outlined),
                    title: const Text('Website'),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => _openUri(_websiteUri),
                  ),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text('Datenschutzerklärung'),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => _openUri(_privacyUri),
                  ),
                  ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                    ),
                    leading: const Icon(Icons.gavel_outlined),
                    title: const Text('Impressum'),
                    trailing: const Icon(Icons.open_in_new),
                    onTap: () => _openUri(_imprintUri),
                  ),
                  ListTile(
                    contentPadding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      0,
                      AppSpacing.lg,
                      AppSpacing.sm,
                    ),
                    leading: const Icon(Icons.balance_outlined),
                    title: const Text('Open-Source-Lizenzen'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _showLicenses,
                  ),
                ],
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
