import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import '../theme/app_theme.dart';
import '../widgets/app_scaffold.dart';

class PrivacyPolicyScreen extends HookWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AppScaffold(
      titleText: 'Privacy Policy',
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.m),
        children: [
          // Header Highlight Card
          Container(
            padding: const EdgeInsets.all(AppSpacing.l),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primaryContainer,
                  theme.colorScheme.surfaceContainerHigh,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.all(
                color: theme.colorScheme.primary.withAlpha(40),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.verified_user_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Your Privacy is Absolute',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Last updated: August 2026',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.m),
                Text(
                  'DayFlow is designed from the ground up to respect your personal privacy. We do not collect, track, store, or sell any of your personal data or routine schedules.',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.l),

          // Section 1: Offline Architecture
          _buildPolicySection(
            context,
            icon: Icons.storage_rounded,
            title: '1. 100% Offline-First Storage',
            content:
                'All tasks, categories, productivity statistics, and preferences you create in DayFlow are stored strictly on your local device using an encrypted local SQLite database. We do not operate external cloud servers or databases.',
          ),
          const SizedBox(height: AppSpacing.m),

          // Section 2: No Data Collection
          _buildPolicySection(
            context,
            icon: Icons.block_rounded,
            title: '2. Zero Data Collection & Tracking',
            content:
                '• No user account or registration required.\n'
                '• No advertising identifiers or tracking SDKs.\n'
                '• No analytics, telemetry, or diagnostic tracking.\n'
                '• No background location or biometric access.',
          ),
          const SizedBox(height: AppSpacing.m),

          // Section 3: Data Export & Import
          _buildPolicySection(
            context,
            icon: Icons.sync_alt_rounded,
            title: '3. Data Backup & Export Control',
            content:
                'You maintain complete ownership of your data. You can export your tasks and categories at any time as a JSON file via the Settings page. This file is generated locally and shared only through apps or destinations you explicitly choose.',
          ),
          const SizedBox(height: AppSpacing.m),

          // Section 4: Network Permissions
          _buildPolicySection(
            context,
            icon: Icons.wifi_rounded,
            title: '4. Network Usage',
            content:
                'DayFlow does not transmit your data over the internet. Any internet access is strictly limited to downloading font assets on first launch (via Google Fonts). No identifiers or personal information are sent.',
          ),
          const SizedBox(height: AppSpacing.m),

          // Section 5: Data Deletion
          _buildPolicySection(
            context,
            icon: Icons.delete_outline_rounded,
            title: '5. Data Deletion & Retention',
            content:
                'You can delete individual tasks or categories at any time within the app. Uninstalling DayFlow or clearing the app storage in your Android system settings instantly and permanently deletes all stored data from your device.',
          ),
          const SizedBox(height: AppSpacing.m),

          // Section 6: Contact & Questions
          _buildPolicySection(
            context,
            icon: Icons.mail_outline_rounded,
            title: '6. Contact Us',
            content:
                'If you have any questions or feedback regarding this Privacy Policy or DayFlow, please reach out through our official Google Play Store contact or repository page.',
          ),
          const SizedBox(height: AppSpacing.xl),
        ],
      ),
    );
  }

  Widget _buildPolicySection(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String content,
  }) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.card),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.m),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: theme.colorScheme.primary, size: 20),
                const SizedBox(width: AppSpacing.s),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s),
            Text(
              content,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
