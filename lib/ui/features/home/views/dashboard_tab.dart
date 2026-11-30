import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../github_sync/views/github_settings_view.dart';
import '../../logbook/view_models/logbook_view_model.dart';
import '../../logbook/views/daily_logbook_form_sheet.dart';
import '../../maintenance/views/maintenance_form_sheet.dart';
import '../../networks/views/network_form_sheet.dart';
import '../../projects/views/project_form_sheet.dart';

/// Overview dashboard showing Maganghub GitHub sync card, stats, and quick actions.
class DashboardTab extends StatelessWidget {
  const DashboardTab({
    super.key,
    required this.viewModel,
    required this.onNavigateTab,
  });

  final LogbookViewModel viewModel;
  final ValueChanged<int> onNavigateTab;

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd/MM/yy');

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final settings = viewModel.githubSettings;
        final pending = viewModel.pendingSyncCount;
        final isEmptyAll =
            viewModel.dailyLogs.isEmpty &&
            viewModel.networks.isEmpty &&
            viewModel.projects.isEmpty &&
            viewModel.maintenanceLogs.isEmpty;

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            _GithubSyncSummaryCard(
              isConfigured: settings.isConfigured,
              repoLabel: settings.isConfigured
                  ? '${settings.owner}/${settings.repo} • ${settings.txtFilePath}'
                  : 'Repository GitHub belum dikonfigurasi',
              pendingCount: pending,
              isSyncing: viewModel.isSyncing,
              lastSyncedAt: settings.lastSyncedAt,
              onPushPressed: settings.isConfigured
                  ? () => viewModel.pushToGithub()
                  : () => _openGithubSettings(context),
              onConfigurePressed: () => _openGithubSettings(context),
            ),
            if (viewModel.errorMessage != null) ...[
              const SizedBox(height: 10),
              Card(
                color: const Color(0xFFFCE8E6),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    viewModel.errorMessage!,
                    style: const TextStyle(
                      color: Color(0xFFC5221F),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
            if (viewModel.statusMessage != null) ...[
              const SizedBox(height: 10),
              Card(
                color: const Color(0xFFE6F4EA),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    viewModel.statusMessage!,
                    style: const TextStyle(
                      color: Color(0xFF137333),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.menu_book,
                    label: 'Logbook Harian',
                    value: '${viewModel.dailyLogs.length}',
                    onTap: () => onNavigateTab(1),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    icon: Icons.router,
                    label: 'Wi-Fi / AP',
                    value: '${viewModel.networks.length}',
                    onTap: () => onNavigateTab(2),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatCard(
                    icon: Icons.assignment_turned_in,
                    label: 'Project Tuntas',
                    value:
                        '${viewModel.completedProjectsCount}/${viewModel.projects.length}',
                    onTap: () => onNavigateTab(3),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Catat Cepat',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.menu_book, size: 18),
                  label: const Text('Logbook Harian'),
                  onPressed: () =>
                      DailyLogbookFormSheet.show(context, viewModel: viewModel),
                ),
                ActionChip(
                  avatar: const Icon(Icons.router, size: 18),
                  label: const Text('Wi-Fi / AP'),
                  onPressed: () =>
                      NetworkFormSheet.show(context, viewModel: viewModel),
                ),
                ActionChip(
                  avatar: const Icon(Icons.folder_special, size: 18),
                  label: const Text('Project'),
                  onPressed: () =>
                      ProjectFormSheet.show(context, viewModel: viewModel),
                ),
                ActionChip(
                  avatar: const Icon(Icons.handyman, size: 18),
                  label: const Text('Perawatan'),
                  onPressed: () =>
                      MaintenanceFormSheet.show(context, viewModel: viewModel),
                ),
              ],
            ),
            if (isEmptyAll) ...[
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Logbook Masih Kosong',
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Catat logbook harian untuk langsung di-append ke Maganghub-logbook.txt di GitHub, simpan SSID & password Wi-Fi/AP Anda secara lokal, atau muat data contoh terlebih dahulu.',
                      ),
                      const SizedBox(height: 12),
                      FilledButton.tonalIcon(
                        onPressed: viewModel.seedSampleData,
                        icon: const Icon(Icons.auto_awesome),
                        label: const Text('Muat Data Contoh'),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (viewModel.dailyLogs.isNotEmpty) ...[
              const SizedBox(height: 18),
              Text(
                'Logbook Harian Terbaru',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ...viewModel.dailyLogs.take(3).map(
                (entry) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(Icons.event_note),
                    title: Text(dateFmt.format(entry.date)),
                    subtitle: Text(
                      entry.activities.isNotEmpty
                          ? entry.activities.first
                          : entry.learning,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => onNavigateTab(1),
                  ),
                ),
              ),
            ],
            if (viewModel.upcomingMaintenanceLogs.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                'Jadwal Perawatan Berikutnya',
                style: Theme.of(
                  context,
                ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              ...viewModel.upcomingMaintenanceLogs.take(3).map(
                (log) => Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(Icons.event_repeat),
                    title: Text(log.title),
                    subtitle: Text(
                      log.siteName.isEmpty ? log.type.label : log.siteName,
                    ),
                    trailing: Text(
                      DateFormat('dd MMM yyyy').format(log.nextDueDate!),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    onTap: () => onNavigateTab(1),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }

  void _openGithubSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => GithubSettingsView(viewModel: viewModel),
      ),
    );
  }
}

class _GithubSyncSummaryCard extends StatelessWidget {
  const _GithubSyncSummaryCard({
    required this.isConfigured,
    required this.repoLabel,
    required this.pendingCount,
    required this.isSyncing,
    required this.lastSyncedAt,
    required this.onPushPressed,
    required this.onConfigurePressed,
  });

  final bool isConfigured;
  final String repoLabel;
  final int pendingCount;
  final bool isSyncing;
  final DateTime? lastSyncedAt;
  final VoidCallback onPushPressed;
  final VoidCallback onConfigurePressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dateFmt = DateFormat('dd MMM yyyy, HH:mm');

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colorScheme.primary, colorScheme.primary.withAlpha(215)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.cloud_sync, color: Colors.white),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Push Logbook ke GitHub',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Pengaturan GitHub',
                onPressed: onConfigurePressed,
                icon: const Icon(Icons.settings_outlined, color: Colors.white),
              ),
            ],
          ),
          Text(
            repoLabel,
            style: TextStyle(color: Colors.white.withAlpha(230), fontSize: 13),
          ),
          const SizedBox(height: 6),
          Text(
            '$pendingCount entri logbook harian menunggu push'
            '${lastSyncedAt != null ? ' • Terakhir: ${dateFmt.format(lastSyncedAt!)}' : ''}',
            style: TextStyle(color: Colors.white.withAlpha(210), fontSize: 12),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: colorScheme.primary,
              ),
              onPressed: isSyncing ? null : onPushPressed,
              icon: isSyncing
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      isConfigured
                          ? Icons.cloud_upload_outlined
                          : Icons.link_outlined,
                    ),
              label: Text(
                isSyncing
                    ? 'Sedang Append & Push...'
                    : (isConfigured
                          ? 'Push ke GitHub Sekarang'
                          : 'Hubungkan Repo GitHub (PAT)'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: colorScheme.primary, size: 22),
              const SizedBox(height: 8),
              Text(
                value,
                style: Theme.of(
                  context,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
