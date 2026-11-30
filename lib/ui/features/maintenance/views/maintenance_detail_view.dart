import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../domain/models/maintenance_log.dart';
import '../../../core/widgets/sync_status_badge.dart';
import '../../logbook/view_models/logbook_view_model.dart';
import '../../logbook/views/daily_logbook_form_sheet.dart';
import 'maintenance_form_sheet.dart';

/// Detail screen for a single [MaintenanceLog].
class MaintenanceDetailView extends StatelessWidget {
  const MaintenanceDetailView({
    super.key,
    required this.logId,
    required this.viewModel,
  });

  final String logId;
  final LogbookViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final dateTimeFmt = DateFormat('dd MMM yyyy, HH:mm');
    final dateFmt = DateFormat('dd MMM yyyy');

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        MaintenanceLog? log;
        for (final item in viewModel.maintenanceLogs) {
          if (item.id == logId) {
            log = item;
            break;
          }
        }

        if (log == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Perawatan')),
            body: const Center(child: Text('Data perawatan tidak ditemukan.')),
          );
        }

        final currentLog = log;
        final net = viewModel.findNetworkById(currentLog.networkId);
        final proj = viewModel.findProjectById(currentLog.projectId);

        return Scaffold(
          appBar: AppBar(
            title: const Text('Log Perawatan'),
            actions: [
              IconButton(
                tooltip: 'Jadikan Logbook Harian',
                icon: const Icon(Icons.post_add_outlined),
                onPressed: () => DailyLogbookFormSheet.show(
                  context,
                  viewModel: viewModel,
                  initialDate: currentLog.performedAt,
                  initialActivities: [
                    '${currentLog.title}: ${currentLog.actionTaken}',
                  ],
                  initialObstacles: currentLog.issueFound,
                  preselectedNetworkId: currentLog.networkId,
                  preselectedProjectId: currentLog.projectId,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => MaintenanceFormSheet.show(
                  context,
                  viewModel: viewModel,
                  existing: currentLog,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Hapus Log Perawatan?'),
                      content: Text('Hapus "${currentLog.title}"?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(ctx).pop(false),
                          child: const Text('Batal'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.of(ctx).pop(true),
                          child: const Text('Hapus'),
                        ),
                      ],
                    ),
                  );
                  if (ok == true && context.mounted) {
                    await viewModel.deleteMaintenanceLog(currentLog.id);
                    if (context.mounted) Navigator.of(context).pop();
                  }
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Chip(label: Text(currentLog.type.label)),
                          const Spacer(),
                          SyncStatusBadge(status: currentLog.syncStatus),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        currentLog.title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(dateTimeFmt.format(currentLog.performedAt)),
                      if (currentLog.siteName.isNotEmpty)
                        Text('Site: ${currentLog.siteName}'),
                      if (net != null)
                        Text('Jaringan: ${net.siteName} (${net.ssid})'),
                      if (proj != null) Text('Project: ${proj.title}'),
                      const SizedBox(height: 8),
                      Text(
                        'Hasil: ${currentLog.outcome.label}',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      if (currentLog.nextDueDate != null)
                        Text(
                          'Jadwal perawatan berikutnya: ${dateFmt.format(currentLog.nextDueDate!)}',
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _DetailSectionCard(
                title: 'Temuan / Masalah Awal',
                body: currentLog.issueFound,
              ),
              const SizedBox(height: 10),
              _DetailSectionCard(
                title: 'Tindakan yang Dilakukan',
                body: currentLog.actionTaken,
              ),
              if (currentLog.partsReplaced.isNotEmpty) ...[
                const SizedBox(height: 10),
                _DetailSectionCard(
                  title: 'Komponen / Perangkat Diganti',
                  body: currentLog.partsReplaced,
                ),
              ],
              if (currentLog.notes.isNotEmpty) ...[
                const SizedBox(height: 10),
                _DetailSectionCard(
                  title: 'Catatan Tambahan',
                  body: currentLog.notes,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _DetailSectionCard extends StatelessWidget {
  const _DetailSectionCard({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(body.isEmpty ? '-' : body),
          ],
        ),
      ),
    );
  }
}
