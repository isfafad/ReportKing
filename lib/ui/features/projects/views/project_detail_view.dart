import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../domain/models/project_entry.dart';
import '../../../core/widgets/sync_status_badge.dart';
import '../../logbook/view_models/logbook_view_model.dart';
import '../../logbook/views/daily_logbook_form_sheet.dart';
import '../../maintenance/views/maintenance_form_sheet.dart';
import 'project_form_sheet.dart';

/// Detailed project view highlighting how the project ran and what was accomplished.
class ProjectDetailView extends StatelessWidget {
  const ProjectDetailView({
    super.key,
    required this.projectId,
    required this.viewModel,
  });

  final String projectId;
  final LogbookViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd MMM yyyy');

    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final project = viewModel.findProjectById(projectId);
        if (project == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Project')),
            body: const Center(child: Text('Project tidak ditemukan.')),
          );
        }

        final relatedMaint = viewModel.maintenanceForProject(project.id);
        final sortedLogs = [...project.timelineLogs]
          ..sort((a, b) => b.date.compareTo(a.date));

        return Scaffold(
          appBar: AppBar(
            title: const Text('Detail Project'),
            actions: [
              IconButton(
                tooltip: 'Jadikan Logbook Harian',
                icon: const Icon(Icons.post_add_outlined),
                onPressed: () {
                  final doneItems = project.accomplishments
                      .where((a) => a.isDone)
                      .map((a) => a.title)
                      .toList();
                  final activities = doneItems.isNotEmpty
                      ? doneItems
                      : [
                          'Mengerjakan project ${project.title} (${project.clientOrSite}).',
                        ];
                  DailyLogbookFormSheet.show(
                    context,
                    viewModel: viewModel,
                    initialActivities: activities,
                    initialLearning: project.howItRanSummary,
                    preselectedProjectId: project.id,
                  );
                },
              ),
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => ProjectFormSheet.show(
                  context,
                  viewModel: viewModel,
                  existing: project,
                ),
              ),
              IconButton(
                tooltip: 'Hapus',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _confirmDelete(context, project),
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
                          Chip(label: Text(project.status.label)),
                          const Spacer(),
                          SyncStatusBadge(status: project.syncStatus),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        project.title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('${project.clientOrSite} • ${project.category}'),
                      const SizedBox(height: 6),
                      Text(
                        'Mulai: ${dateFmt.format(project.startDate)}'
                        '${project.endDate != null ? ' • Selesai: ${dateFmt.format(project.endDate!)}' : ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (project.summary.isNotEmpty) ...[
                        const Divider(height: 24),
                        Text(project.summary),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Apa yang Saya Tuntaskan (${project.completedAccomplishmentsCount}/${project.accomplishments.length})',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _showAddAccomplishmentDialog(context),
                    icon: const Icon(Icons.add_task),
                    label: const Text('Tambah'),
                  ),
                ],
              ),
              Card(
                child: project.accomplishments.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Belum ada item yang dicatat. Tambahkan hasil/deliverable yang Anda tuntaskan.',
                        ),
                      )
                    : Column(
                        children: project.accomplishments.map((item) {
                          return CheckboxListTile(
                            value: item.isDone,
                            onChanged: (_) => viewModel.toggleAccomplishment(
                              project.id,
                              item.id,
                            ),
                            title: Text(
                              item.title,
                              style: TextStyle(
                                decoration: item.isDone
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            subtitle: item.notes.isNotEmpty
                                ? Text(item.notes)
                                : null,
                          );
                        }).toList(),
                      ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Bagaimana Project Berjalan',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _showAddTimelineDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('Log Progres'),
                  ),
                ],
              ),
              if (project.howItRanSummary.isNotEmpty)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(project.howItRanSummary),
                  ),
                ),
              if (sortedLogs.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Belum ada kronologi pengerjaan tercatat.'),
                  ),
                )
              else
                ...sortedLogs.map(
                  (log) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${dateFmt.format(log.date)} — ${log.title}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          if (log.description.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(log.description),
                          ],
                          if (log.blocker.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Kendala: ${log.blocker}',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ],
                          if (log.resolution.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Solusi: ${log.resolution}',
                              style: const TextStyle(color: Color(0xFF137333)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Riwayat Perawatan Terkait (${relatedMaint.length})',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => MaintenanceFormSheet.show(
                      context,
                      viewModel: viewModel,
                      preselectedProjectId: project.id,
                    ),
                    icon: const Icon(Icons.build_outlined),
                    label: const Text('Catat'),
                  ),
                ],
              ),
              if (relatedMaint.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Belum ada perawatan terkait project ini.'),
                  ),
                )
              else
                ...relatedMaint.map(
                  (m) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.history),
                      title: Text(m.title),
                      subtitle: Text(
                        '${dateFmt.format(m.performedAt)} • ${m.type.label}',
                      ),
                      trailing: Text(m.outcome.label),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showAddAccomplishmentDialog(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    var isDone = true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Tambah Hal yang Dituntaskan'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  labelText: 'Deliverable / Tugas *',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: const InputDecoration(labelText: 'Catatan Hasil'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: isDone,
                onChanged: (v) => setState(() => isDone = v ?? true),
                title: const Text('Sudah tuntas'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Tambah'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && titleCtrl.text.trim().isNotEmpty) {
      await viewModel.addProjectAccomplishment(
        projectId,
        title: titleCtrl.text.trim(),
        notes: notesCtrl.text.trim(),
        isDone: isDone,
      );
    }
    titleCtrl.dispose();
    notesCtrl.dispose();
  }

  Future<void> _showAddTimelineDialog(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final blockerCtrl = TextEditingController();
    final resolutionCtrl = TextEditingController();

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Catat Progres Project'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: 'Judul Fase / Aktivitas *'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: descCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Deskripsi Pengerjaan'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: blockerCtrl,
                decoration: const InputDecoration(labelText: 'Kendala (opsional)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: resolutionCtrl,
                decoration: const InputDecoration(labelText: 'Solusi (opsional)'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );

    if (saved == true && titleCtrl.text.trim().isNotEmpty) {
      await viewModel.addProjectTimelineLog(
        projectId,
        date: DateTime.now(),
        title: titleCtrl.text.trim(),
        description: descCtrl.text.trim(),
        blocker: blockerCtrl.text.trim(),
        resolution: resolutionCtrl.text.trim(),
      );
    }
    titleCtrl.dispose();
    descCtrl.dispose();
    blockerCtrl.dispose();
    resolutionCtrl.dispose();
  }

  Future<void> _confirmDelete(
    BuildContext context,
    ProjectEntry project,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Project?'),
        content: Text('Hapus project "${project.title}"?'),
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
    if (confirmed == true && context.mounted) {
      await viewModel.deleteProject(project.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }
}
