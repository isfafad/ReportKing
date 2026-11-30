import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../domain/models/daily_logbook_entry.dart';
import '../../../core/widgets/sync_status_badge.dart';
import '../../maintenance/views/maintenance_tab.dart';
import '../view_models/logbook_view_model.dart';
import 'daily_logbook_form_sheet.dart';

/// Combined Logbook tab switching between Maganghub Daily Logbook and Maintenance History.
class LogbookSectionTab extends StatefulWidget {
  const LogbookSectionTab({super.key, required this.viewModel});

  final LogbookViewModel viewModel;

  @override
  State<LogbookSectionTab> createState() => _LogbookSectionTabState();
}

class _LogbookSectionTabState extends State<LogbookSectionTab> {
  int _segment = 0; // 0 = Harian (Maganghub), 1 = Perawatan

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(
                  value: 0,
                  icon: Icon(Icons.menu_book_outlined),
                  label: Text('Logbook Harian'),
                ),
                ButtonSegment(
                  value: 1,
                  icon: Icon(Icons.build_circle_outlined),
                  label: Text('Riwayat Perawatan'),
                ),
              ],
              selected: {_segment},
              onSelectionChanged: (set) =>
                  setState(() => _segment = set.first),
            ),
          ),
        ),
        Expanded(
          child: _segment == 0
              ? _DailyLogbookList(viewModel: widget.viewModel)
              : MaintenanceTab(viewModel: widget.viewModel),
        ),
      ],
    );
  }
}

class _DailyLogbookList extends StatelessWidget {
  const _DailyLogbookList({required this.viewModel});

  final LogbookViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: viewModel,
      builder: (context, _) {
        final entries = viewModel.dailyLogs;
        if (entries.isEmpty) {
          return EmptyStateView(
            icon: Icons.menu_book_outlined,
            title: 'Belum ada Logbook Harian',
            subtitle:
                'Catat Uraian Aktivitas, Pembelajaran yang Diperoleh, dan Kendala yang Dialami dengan format Maganghub-logbook.txt.',
            actionLabel: 'Buat Logbook Hari Ini',
            onAction: () =>
                DailyLogbookFormSheet.show(context, viewModel: viewModel),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          itemCount: entries.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final entry = entries[index];
            return _DailyLogbookCard(
              entry: entry,
              formattedTxt: viewModel.formatEntryTxt(entry),
              formattedMd: viewModel.formatEntryMarkdown(entry),
              onEdit: () => DailyLogbookFormSheet.show(
                context,
                viewModel: viewModel,
                existing: entry,
              ),
              onDelete: () => _confirmDelete(context, entry),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    DailyLogbookEntry entry,
  ) async {
    final dateFmt = DateFormat('dd/MM/yy');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Entri Logbook?'),
        content: Text(
          'Hapus catatan logbook tanggal ${dateFmt.format(entry.date)}?',
        ),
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
    if (ok == true) {
      await viewModel.deleteDailyLog(entry.id);
    }
  }
}

class _DailyLogbookCard extends StatelessWidget {
  const _DailyLogbookCard({
    required this.entry,
    required this.formattedTxt,
    required this.formattedMd,
    required this.onEdit,
    required this.onDelete,
  });

  final DailyLogbookEntry entry;
  final String formattedTxt;
  final String formattedMd;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final dateStr = DateFormat('dd/MM/yy').format(entry.date);
    final colorScheme = Theme.of(context).colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  dateStr,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.primary,
                  ),
                ),
                const Spacer(),
                SyncStatusBadge(status: entry.syncStatus),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'copy_txt') {
                      _copy(context, formattedTxt, 'Format .txt disalin');
                    } else if (value == 'copy_md') {
                      _copy(context, formattedMd, 'Format .md disalin');
                    } else if (value == 'preview') {
                      _showPreviewDialog(context);
                    } else if (value == 'edit') {
                      onEdit();
                    } else if (value == 'delete') {
                      onDelete();
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: 'preview',
                      child: Text('Preview Format .txt / .md'),
                    ),
                    PopupMenuItem(
                      value: 'copy_txt',
                      child: Text('Salin Format .txt'),
                    ),
                    PopupMenuItem(
                      value: 'copy_md',
                      child: Text('Salin Format .md'),
                    ),
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Hapus')),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Uraian Aktivitas',
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            ...entry.activities.map(
              (act) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text('- $act'),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Pembelajaran yang Diperoleh',
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              entry.learning,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),
            Text(
              'Kendala yang Dialami',
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              entry.obstacles,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _copy(BuildContext context, String text, String msg) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _showPreviewDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Preview Format Maganghub'),
        content: SingleChildScrollView(
          child: SelectableText(
            formattedTxt,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: formattedTxt));
              Navigator.of(ctx).pop();
            },
            child: const Text('Salin .txt'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}
