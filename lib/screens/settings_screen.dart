import 'dart:convert';
import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../db/app_database.dart';
import '../providers/category_provider.dart';
import '../providers/task_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/app_scaffold.dart';
import 'about_screen.dart';
import 'privacy_policy_screen.dart';

// Global notifier for ThemeMode
final ValueNotifier<ThemeMode> appThemeModeNotifier = ValueNotifier<ThemeMode>(ThemeMode.system);

class SettingsScreen extends HookWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentThemeMode = useState<ThemeMode>(appThemeModeNotifier.value);
    final isProcessing = useState<bool>(false);

    // Sync theme change
    void updateTheme(ThemeMode newMode) async {
      currentThemeMode.value = newMode;
      appThemeModeNotifier.value = newMode;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('theme_mode', newMode.name);
    }

    // Export Data Handler
    Future<void> handleExport() async {
      isProcessing.value = true;
      try {
        final data = await AppDatabase.instance.exportBackupData();
        final jsonString = const JsonEncoder.withIndent('  ').convert(data);

        final tempDir = await getTemporaryDirectory();
        final timestamp = DateTime.now().toIso8601String().replaceAll(':', '-').substring(0, 19);
        final file = File('${tempDir.path}/dayflow_backup_$timestamp.json');
        await file.writeAsString(jsonString);

        if (context.mounted) {
          final xFile = XFile(file.path, mimeType: 'application/json', name: 'dayflow_backup_$timestamp.json');
          await SharePlus.instance.share(
            ShareParams(
              files: [xFile],
              subject: 'DayFlow Backup ($timestamp)',
              text: 'Here is your DayFlow backup file.',
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to export data: $e')),
          );
        }
      } finally {
        isProcessing.value = false;
      }
    }

    // Import Data Handler
    Future<void> handleImport() async {
      isProcessing.value = true;
      try {
        final files = await FilePickerPlatform.instance.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['json'],
        );

        if (files.isEmpty) {
          isProcessing.value = false;
          return;
        }

        final selectedFile = files.first;
        final content = await selectedFile.xFile.readAsString();

        final dynamic decoded = jsonDecode(content);
        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('File does not contain valid DayFlow JSON data');
        }

        final categoriesRaw = decoded['categories'] as List? ?? [];
        final tasksRaw = decoded['tasks'] as List? ?? [];

        if (!context.mounted) return;

        // Show confirmation before merging
        final shouldImport = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Import Backup'),
            content: Text(
              'Found ${categoriesRaw.length} categories and ${tasksRaw.length} tasks in this backup file.\n\n'
              'Do you want to merge these with your current data? Any duplicate records will be skipped safely.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Import & Merge'),
              ),
            ],
          ),
        );

        if (shouldImport == true) {
          final summary = await AppDatabase.instance.importBackupData(decoded);
          if (context.mounted) {
            await context.read<CategoryProvider>().loadCategories();
            if (context.mounted) {
              await context.read<TaskProvider>().loadTasksForSelectedDate();
              if (context.mounted) {
                await context.read<TaskProvider>().loadAllTasks();
              }
            }
            if (context.mounted) {
              showDialog<void>(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Import Completed'),
                  content: Text(
                    'Successfully imported:\n'
                    '• ${summary.categoriesImported} categories (${summary.categoriesSkipped} skipped)\n'
                    '• ${summary.tasksImported} tasks (${summary.tasksSkipped} skipped)',
                  ),
                  actions: [
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: const Text('OK'),
                    ),
                  ],
                ),
              );
            }
          }
        }
      } catch (e) {
        if (context.mounted) {
          showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Import Failed'),
              content: Text(
                'Could not import data from this file.\n\nReason: $e',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        }
      } finally {
        isProcessing.value = false;
      }
    }

    return AppScaffold(
      titleText: 'Settings',
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.m),
        children: [
          // Section: Appearance
          Text(
            'Appearance',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.s),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.m),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.palette_outlined,
                        color: theme.colorScheme.onSurface,
                        size: 20,
                      ),
                      const SizedBox(width: AppSpacing.s),
                      Text(
                        'Theme Mode',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.m),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_rounded, size: 16),
                        label: Text('System'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_rounded, size: 16),
                        label: Text('Light'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_rounded, size: 16),
                        label: Text('Dark'),
                      ),
                    ],
                    selected: {currentThemeMode.value},
                    onSelectionChanged: (set) => updateTheme(set.first),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.l),

          // Section: Data & Backup
          Text(
            'Data & Backup',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.s),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withAlpha(20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.upload_file_rounded,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Export Data',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Save your categories and tasks to a JSON file',
                  ),
                  trailing: isProcessing.value
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.chevron_right_rounded),
                  onTap: isProcessing.value ? null : handleExport,
                ),
                Divider(
                  height: 1,
                  indent: AppSpacing.m,
                  endIndent: AppSpacing.m,
                  color: theme.colorScheme.outlineVariant,
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withAlpha(20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.download_rounded,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Import Data',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text(
                    'Restore categories and tasks from a JSON backup',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: isProcessing.value ? null : handleImport,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.l),

          // Section: About & Privacy
          Text(
            'About & Privacy',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.s),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withAlpha(20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.info_outline_rounded,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'About DayFlow',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('Version, philosophy and features'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    AppTheme.pageRoute(const AboutScreen()),
                  ),
                ),
                Divider(
                  height: 1,
                  indent: AppSpacing.m,
                  endIndent: AppSpacing.m,
                  color: theme.colorScheme.outlineVariant,
                ),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withAlpha(20),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.shield_outlined,
                      color: theme.colorScheme.primary,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'Privacy Policy',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: const Text('100% offline & zero data collection statement'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => Navigator.push(
                    context,
                    AppTheme.pageRoute(const PrivacyPolicyScreen()),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
