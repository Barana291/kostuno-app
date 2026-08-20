import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:kostencheck/core/theme/app_spacing.dart';
import 'package:kostencheck/core/theme/app_theme_controller.dart';
import 'package:kostencheck/features/kostuno_plus/advanced_analysis_page.dart';
import 'package:kostencheck/features/kostuno_plus/backup_service.dart';
import 'package:kostencheck/features/kostuno_plus/export_service.dart';
import 'package:kostencheck/features/kostuno_plus/feature_access.dart';
import 'package:kostencheck/features/kostuno_plus/local_file_service.dart';
import 'package:kostencheck/features/total_costs/total_costs_controller.dart';
import 'package:package_info_plus/package_info_plus.dart';

enum _PlusAction { backup, restore, csv, pdf }

class KostunoPlusPage extends StatefulWidget {
  KostunoPlusPage({
    FeatureAccess? featureAccess,
    KostunoBackupService? backupService,
    KostunoFileService? fileService,
    this.packageInfoLoader,
    super.key,
  }) : featureAccess = featureAccess ?? FeatureAccess.developmentPreview(),
       backupService = backupService ?? KostunoBackupService(),
       fileService = fileService ?? SystemKostunoFileService();

  final FeatureAccess featureAccess;
  final KostunoBackupService backupService;
  final KostunoFileService fileService;
  final Future<PackageInfo> Function()? packageInfoLoader;

  @override
  State<KostunoPlusPage> createState() => _KostunoPlusPageState();
}

class _KostunoPlusPageState extends State<KostunoPlusPage> {
  _PlusAction? _busyAction;

  Future<String> _appVersion() async {
    final info =
        await (widget.packageInfoLoader?.call() ?? PackageInfo.fromPlatform());
    return '${info.version}+${info.buildNumber}';
  }

  Future<void> _run(_PlusAction action, Future<String?> Function() work) async {
    if (_busyAction != null) return;
    setState(() => _busyAction = action);
    try {
      final message = await work();
      if (mounted && message != null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    } on KostunoBackupException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${error.message} Deine bestehenden Daten wurden nicht verändert.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Die Aktion konnte nicht abgeschlossen werden.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<String?> _createBackup() async {
    final encoded = await widget.backupService.createBackup(
      appVersion: await _appVersion(),
    );
    final saved = await widget.fileService.save(
      fileName: datedFileName('kostuno-backup', 'json'),
      bytes: Uint8List.fromList(utf8.encode(encoded)),
      mimeType: 'application/json',
      allowedExtensions: const ['json'],
    );
    return saved ? 'Backup wurde gespeichert.' : null;
  }

  Future<String?> _restoreBackup() async {
    final bytes = await widget.fileService.pickBackup();
    if (bytes == null) return null;
    late final String encoded;
    try {
      encoded = utf8.decode(bytes);
    } on FormatException {
      throw const KostunoBackupException('Backup konnte nicht gelesen werden.');
    }
    final data = widget.backupService.decodeAndValidate(encoded);
    if (!mounted) return null;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Backup wiederherstellen?'),
        content: const Text(
          'Dabei werden deine aktuell gespeicherten Kostuno-Daten durch die Daten aus diesem Backup ersetzt. '
          'Dieser Vorgang kann nicht automatisch rückgängig gemacht werden.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Wiederherstellen'),
          ),
        ],
      ),
    );
    if (confirmed != true) return null;
    await widget.backupService.restore(data);
    if (!mounted) return null;
    await AppThemeScope.of(context).setThemeMode(data.themeMode);
    if (!mounted) return null;
    await TotalCostsScope.of(context).refresh();
    return 'Backup wiederhergestellt.';
  }

  Future<String?> _exportCsv({required bool share}) async {
    final bytes = const KostunoCsvExporter().create(
      TotalCostsScope.of(context).totals,
    );
    final name = datedFileName('kostuno-kosten', 'csv');
    if (share) {
      await widget.fileService.share(
        fileName: name,
        bytes: bytes,
        mimeType: 'text/csv',
      );
      return null;
    }
    final saved = await widget.fileService.save(
      fileName: name,
      bytes: bytes,
      mimeType: 'text/csv',
      allowedExtensions: const ['csv'],
    );
    return saved ? 'CSV-Datei wurde gespeichert.' : null;
  }

  Future<String?> _exportPdf({required bool share}) async {
    final bytes = await const KostunoPdfExporter().create(
      TotalCostsScope.of(context).totals,
    );
    final name = datedFileName('kostuno-kosten', 'pdf');
    if (share) {
      await widget.fileService.share(
        fileName: name,
        bytes: bytes,
        mimeType: 'application/pdf',
      );
      return null;
    }
    final saved = await widget.fileService.save(
      fileName: name,
      bytes: bytes,
      mimeType: 'application/pdf',
      allowedExtensions: const ['pdf'],
    );
    return saved ? 'PDF-Datei wurde gespeichert.' : null;
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.featureAccess.previewEnabled;
    return Scaffold(
      appBar: AppBar(title: const Text('Kostuno+')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.md,
            AppSpacing.xl,
            AppSpacing.section,
          ),
          children: [
            Card(
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Kostuno+',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Bald verfügbar',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Text(
                      'Mit Kostuno+ erhältst du künftig zusätzliche Funktionen für Sicherung, Export und detailliertere Auswertungen.',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const Text(
                      'Kostuno+ kann derzeit noch nicht gekauft werden.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const _FeaturePreview(),
            if (enabled) ...[
              const SizedBox(height: AppSpacing.xxl),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Interne Entwicklungsvorschau',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      const Text(
                        'Diese Werkzeuge sind nur in Entwicklungs-Builds zugänglich und stellen keine Kauf-Freischaltung dar.',
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              _ActionCard(
                title: 'Backup & Wiederherstellung',
                description:
                    'Sichere oder ersetze deine lokalen Kostuno-Daten bewusst per JSON-Datei.',
                icon: Icons.settings_backup_restore,
                busy:
                    _busyAction == _PlusAction.backup ||
                    _busyAction == _PlusAction.restore,
                primaryLabel: 'Backup erstellen',
                onPrimary: () => _run(_PlusAction.backup, _createBackup),
                secondaryLabel: 'Backup wiederherstellen',
                onSecondary: () => _run(_PlusAction.restore, _restoreBackup),
              ),
              const SizedBox(height: AppSpacing.md),
              _ActionCard(
                title: 'CSV-Export',
                description:
                    'Exportiere alle gespeicherten Kosten tabellenfreundlich mit deutschem Zahlenformat.',
                icon: Icons.table_view_outlined,
                busy: _busyAction == _PlusAction.csv,
                primaryLabel: 'CSV speichern',
                onPrimary: () =>
                    _run(_PlusAction.csv, () => _exportCsv(share: false)),
                secondaryLabel: 'CSV teilen',
                onSecondary: () =>
                    _run(_PlusAction.csv, () => _exportCsv(share: true)),
              ),
              const SizedBox(height: AppSpacing.md),
              _ActionCard(
                title: 'PDF-Kostenübersicht',
                description:
                    'Erzeuge einen druckbaren Bericht mit laufenden und einmaligen Kosten.',
                icon: Icons.picture_as_pdf_outlined,
                busy: _busyAction == _PlusAction.pdf,
                primaryLabel: 'PDF speichern',
                onPrimary: () =>
                    _run(_PlusAction.pdf, () => _exportPdf(share: false)),
                secondaryLabel: 'PDF teilen',
                onSecondary: () =>
                    _run(_PlusAction.pdf, () => _exportPdf(share: true)),
              ),
              const SizedBox(height: AppSpacing.md),
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(AppSpacing.lg),
                  leading: const Icon(Icons.analytics_outlined),
                  title: const Text('Erweiterte Kostenanalysen'),
                  subtitle: const Text(
                    'Kostenstruktur, Top-Kosten und Detailanalyse nach Kostenart',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AdvancedAnalysisPage(),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeaturePreview extends StatelessWidget {
  const _FeaturePreview();

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Geplante Funktionen',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: AppSpacing.md),
          const _FeatureRow(
            icon: Icons.settings_backup_restore,
            label: 'Backup & Wiederherstellung',
          ),
          const _FeatureRow(
            icon: Icons.ios_share_outlined,
            label: 'PDF- und CSV-Export',
          ),
          const _FeatureRow(
            icon: Icons.analytics_outlined,
            label: 'Erweiterte Kostenanalysen',
          ),
          const _FeatureRow(
            icon: Icons.auto_awesome_outlined,
            label: 'Weitere Komfortfunktionen',
          ),
        ],
      ),
    ),
  );
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({required this.icon, required this.label});
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
    child: Row(
      children: [
        Icon(icon, semanticLabel: label),
        const SizedBox(width: AppSpacing.md),
        Expanded(child: Text(label)),
      ],
    ),
  );
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.title,
    required this.description,
    required this.icon,
    required this.busy,
    required this.primaryLabel,
    required this.onPrimary,
    required this.secondaryLabel,
    required this.onSecondary,
  });
  final String title;
  final String description;
  final IconData icon;
  final bool busy;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String secondaryLabel;
  final VoidCallback onSecondary;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(description),
          const SizedBox(height: AppSpacing.lg),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              OutlinedButton(
                onPressed: busy ? null : onSecondary,
                child: Text(secondaryLabel),
              ),
              FilledButton(
                onPressed: busy ? null : onPrimary,
                child: busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(primaryLabel),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
