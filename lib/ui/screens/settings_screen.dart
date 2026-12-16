import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../providers/app_state_provider.dart';
import 'categories_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _exportJsonBackup(
    BuildContext context,
    AppStateProvider state,
  ) async {
    try {
      final jsonContent = await state.buildJsonBackupString();
      final bytes = utf8.encode(jsonContent);
      final stamp = DateTime.now().toIso8601String().split('T').first;
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Save PaisaTrack JSON Backup',
        fileName: 'paisatrack_backup_$stamp.json',
        bytes: bytes,
      );

      final localCopy = await state.createLocalJsonBackup();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedPath != null
                ? 'Backup saved to selected location.'
                : 'Backup saved locally: ${localCopy.path}',
          ),
          action: SnackBarAction(
            label: 'Share',
            onPressed: () => SharePlus.instance.share(
              ShareParams(files: [XFile(localCopy.path)]),
            ),
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Backup failed: $e')),
      );
    }
  }

  Future<void> _restoreJsonBackup(
    BuildContext context,
    AppStateProvider state,
  ) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: const ['json'],
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;

      final picked = result.files.first;
      String rawJson;
      if (picked.bytes != null) {
        rawJson = utf8.decode(picked.bytes!);
      } else if (picked.path != null) {
        rawJson = await File(picked.path!).readAsString();
      } else {
        throw const FormatException('Could not read selected file.');
      }

      if (!context.mounted) return;
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Restore Backup?'),
          content: const Text(
            'Restoring this JSON backup will replace all current transactions, budgets, categories, savings goals, and reports on this device.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Restore'),
            ),
          ],
        ),
      );
      if (confirm != true || !context.mounted) return;

      await state.restoreFromJsonString(rawJson);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Backup restored successfully.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.expense,
          content: Text('Restore failed: $e'),
        ),
      );
    }
  }

  Future<void> _exportCsv(
    BuildContext context,
    AppStateProvider state,
  ) async {
    try {
      final csvFile = await state.exportTransactionsCsv();
      final bytes = await csvFile.readAsBytes();
      final stamp = DateTime.now().toIso8601String().split('T').first;
      final savedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Export Transactions CSV',
        fileName: 'paisatrack_transactions_$stamp.csv',
        bytes: bytes,
      );

      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            savedPath != null
                ? 'CSV exported to selected location.'
                : 'CSV exported locally: ${csvFile.path}',
          ),
          action: SnackBarAction(
            label: 'Share',
            onPressed: () => SharePlus.instance.share(
              ShareParams(files: [XFile(csvFile.path)]),
            ),
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('CSV export failed: $e')),
      );
    }
  }

  Future<void> _confirmWipeAllData(
    BuildContext context,
    AppStateProvider state,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete All Data?'),
        content: const Text(
          'WARNING: This permanently deletes all transactions, custom categories, budgets, savings targets, and monthly reports from your local SQLite database. This action cannot be undone unless you have a JSON backup.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expense),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;

    await state.resetAllData();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('All local data has been deleted.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<AppStateProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings & Data Safety')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 40),
        children: [
          Text(
            'Appearance & Preferences',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Theme',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment(
                              value: ThemeMode.system,
                              label: Text('System'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.light,
                              label: Text('Light'),
                            ),
                            ButtonSegment(
                              value: ThemeMode.dark,
                              label: Text('Dark'),
                            ),
                          ],
                          selected: {state.themeMode},
                          onSelectionChanged: (s) => state.setThemeMode(s.first),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(),
                ListTile(
                  title: const Text('Currency Symbol'),
                  subtitle: Text('Currently using ${state.currencySymbol}'),
                  trailing: DropdownButton<String>(
                    value: state.currencySymbol,
                    underline: const SizedBox.shrink(),
                    items: AppConstants.currencyOptions
                        .map(
                          (c) => DropdownMenuItem(value: c, child: Text(c)),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) state.setCurrencySymbol(val);
                    },
                  ),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.category_rounded),
                  title: const Text('Manage Categories'),
                  subtitle: const Text('View defaults & add custom categories'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const CategoriesScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Text(
            'Manual Backup & Export (Offline)',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.save_alt_rounded),
                  title: const Text('Create JSON Backup'),
                  subtitle: const Text(
                    'Save full database backup locally on your phone',
                  ),
                  onTap: () => _exportJsonBackup(context, state),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.restore_page_rounded),
                  title: const Text('Restore from JSON Backup'),
                  subtitle: const Text('Import a previously saved .json file'),
                  onTap: () => _restoreJsonBackup(context, state),
                ),
                const Divider(),
                ListTile(
                  leading: const Icon(Icons.table_view_rounded),
                  title: const Text('Export Transactions to CSV'),
                  subtitle: const Text('Spreadsheet-ready local CSV file'),
                  onTap: () => _exportCsv(context, state),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          Text(
            'Local Storage & Privacy',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.lock_outline_rounded,
                        color: AppColors.income,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '100% On-Device Storage',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'PaisaTrack works completely offline with zero cloud servers, tracking, or internet permission. All transactions, budgets, savings goals, and reports are stored exclusively in this phone\'s private SQLite database.\n\nImportant: Uninstalling PaisaTrack or clearing app storage in Android Settings will delete the local database. Create manual JSON backups regularly.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      height: 1.45,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: const Icon(
                Icons.delete_forever_rounded,
                color: AppColors.expense,
              ),
              title: const Text(
                'Delete All Application Data',
                style: TextStyle(
                  color: AppColors.expense,
                  fontWeight: FontWeight.w600,
                ),
              ),
              subtitle: const Text(
                'Permanently erase all local records on this device',
              ),
              onTap: () => _confirmWipeAllData(context, state),
            ),
          ),
        ],
      ),
    );
  }
}
