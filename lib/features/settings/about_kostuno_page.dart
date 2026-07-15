import 'package:flutter/material.dart';
import 'package:kostencheck/core/theme/app_spacing.dart';
import 'package:kostencheck/core/widgets/app_icon_badge.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

abstract final class KostunoLinks {
  static final Uri support = Uri(scheme: 'mailto', path: 'support@kostuno.de');
  static final Uri website = Uri.parse('https://kostuno.de');
  static final Uri privacy = Uri.parse('https://kostuno.de/datenschutz/');
  static final Uri imprint = Uri.parse('https://kostuno.de/impressum/');
}

class AboutKostunoPage extends StatefulWidget {
  const AboutKostunoPage({this.packageInfoLoader, this.uriLauncher, super.key});

  final Future<PackageInfo> Function()? packageInfoLoader;
  final Future<bool> Function(Uri)? uriLauncher;

  @override
  State<AboutKostunoPage> createState() => _AboutKostunoPageState();
}

class _AboutKostunoPageState extends State<AboutKostunoPage> {
  late final Future<PackageInfo> _packageInfo;

  @override
  void initState() {
    super.initState();
    _packageInfo = (widget.packageInfoLoader ?? PackageInfo.fromPlatform)();
  }

  Future<void> _openExternal(Uri uri, {required String failureMessage}) async {
    try {
      final launcher = widget.uriLauncher;
      final launched = launcher == null
          ? await launchUrl(uri, mode: LaunchMode.externalApplication)
          : await launcher(uri);
      if (launched || !mounted) {
        return;
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(failureMessage)));
  }

  Future<void> _contactSupport() => _openExternal(
    KostunoLinks.support,
    failureMessage: 'E-Mail-App konnte nicht geöffnet werden.',
  );

  Future<void> _openWebPage(Uri uri) => _openExternal(
    uri,
    failureMessage: 'Die Webseite konnte nicht geöffnet werden.',
  );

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Über Kostuno')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.section,
          ),
          children: [
            _AboutHeader(packageInfo: _packageInfo),
            const SizedBox(height: AppSpacing.section),
            const _SectionTitle(title: 'Kontakt'),
            const SizedBox(height: AppSpacing.sm),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const AppIconBadge(icon: Icons.mail_outline),
              title: const Text('Support kontaktieren'),
              subtitle: const Text('support@kostuno.de'),
              trailing: const Icon(Icons.open_in_new),
              onTap: _contactSupport,
            ),
            const SizedBox(height: AppSpacing.section),
            const _SectionTitle(title: 'Online'),
            const SizedBox(height: AppSpacing.sm),
            _ExternalLinkTile(
              icon: Icons.language_outlined,
              title: 'Website',
              onTap: () => _openWebPage(KostunoLinks.website),
            ),
            const SizedBox(height: AppSpacing.section),
            const _SectionTitle(title: 'Rechtliches'),
            const SizedBox(height: AppSpacing.sm),
            _ExternalLinkTile(
              icon: Icons.privacy_tip_outlined,
              title: 'Datenschutzerklärung',
              onTap: () => _openWebPage(KostunoLinks.privacy),
            ),
            _ExternalLinkTile(
              icon: Icons.gavel_outlined,
              title: 'Impressum',
              onTap: () => _openWebPage(KostunoLinks.imprint),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.balance_outlined),
              title: const Text('Open-Source-Lizenzen'),
              trailing: const Icon(Icons.chevron_right),
              onTap: _showLicenses,
            ),
            const SizedBox(height: AppSpacing.section),
            const _SectionTitle(title: 'Daten & Hinweise'),
            const SizedBox(height: AppSpacing.sm),
            const _InformationTile(
              icon: Icons.storage_outlined,
              title: 'Datenspeicherung',
              paragraphs: [
                'Berechnungen, Abonnements und Einstellungen werden lokal '
                    'auf diesem GerÃ¤t gespeichert. Kostuno benÃ¶tigt kein '
                    'Benutzerkonto und verwendet aktuell keine Werbung oder '
                    'Analyse-Dienste.',
                'Kostuno speichert diese Daten nicht automatisch in einer '
                    'Cloud. Bei einer Deinstallation kÃ¶nnen lokal gespeicherte '
                    'Daten verloren gehen.',
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            const _InformationTile(
              icon: Icons.calculate_outlined,
              title: 'Hinweis zu Berechnungen',
              paragraphs: [
                'Die Ergebnisse sind unverbindliche NÃ¤herungswerte auf '
                    'Grundlage deiner Eingaben. TatsÃ¤chliche Kosten kÃ¶nnen '
                    'durch Tarife, Abrechnungsmodelle, Steuern, Rundungen und '
                    'individuelle Bedingungen abweichen.',
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutHeader extends StatelessWidget {
  const _AboutHeader({required this.packageInfo});

  final Future<PackageInfo> packageInfo;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Kostuno', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Kostuno hilft dir, Fahrt-, Strom-, Heiz- und Abokosten einfach '
          'zu berechnen und zu verwalten.',
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        FutureBuilder<PackageInfo>(
          future: packageInfo,
          builder: (context, snapshot) {
            final info = snapshot.data;
            return Text(
              info == null
                  ? 'Version wird geladen'
                  : 'Version ${info.version} (Build ${info.buildNumber})',
              style: Theme.of(context).textTheme.bodyMedium,
            );
          },
        ),
      ],
    );
  }
}

class _ExternalLinkTile extends StatelessWidget {
  const _ExternalLinkTile({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(title),
      trailing: const Icon(Icons.open_in_new),
      onTap: onTap,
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

class _InformationTile extends StatelessWidget {
  const _InformationTile({
    required this.icon,
    required this.title,
    required this.paragraphs,
  });

  final IconData icon;
  final String title;
  final List<String> paragraphs;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final textColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.xs),
          child: Icon(icon),
        ),
        const SizedBox(width: AppSpacing.lg),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.titleMedium),
              for (final paragraph in paragraphs) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(
                  paragraph,
                  style: textTheme.bodyMedium?.copyWith(
                    color: textColor,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
