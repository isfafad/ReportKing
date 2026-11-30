import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../domain/models/maintenance_log.dart';
import '../../../core/widgets/sync_status_badge.dart';
import '../../logbook/view_models/logbook_view_model.dart';
import 'maintenance_detail_view.dart';
import 'maintenance_form_sheet.dart';

/// Displays chronological maintenance logs recorded in the logbook.
class MaintenanceTab extends StatefulWidget {
  const MaintenanceTab({super.key, required this.viewModel});

  final LogbookViewModel viewModel;

  @override
  State<MaintenanceTab> createState() => _MaintenanceTabState();
}

class _MaintenanceTabState extends State<MaintenanceTab> {
  MaintenanceType? _selectedType;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final logs = widget.viewModel.maintenanceLogs.where((log) {
          if (_selectedType == null) return true;
          return log.type == _selectedType;
        }).toList();

        return Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  FilterChip(
                    label: const Text('Semua'),
                    selected: _selectedType == null,
                    onSelected: (_) => setState(() => _selectedType = null),
                  ),
                  const SizedBox(width: 8),
                  ...MaintenanceType.values.map(
                    (type) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(type.label),
                        selected: _selectedType == type,
                        onSelected: (_) =>
                            setState(() => _selectedType = type),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: logs.isEmpty
                  ? EmptyStateView(
                      icon: Icons.build_circle_outlined,
                      title: 'Belum ada riwayat perawatan',
                      subtitle:
                          'Catat setiap perawatan berkala, perbaikan perangkat, penggantian komponen, dan jadwal berikutnya dalam logbook.',
                      actionLabel: 'Catat Perawatan',
                      onAction: () => MaintenanceFormSheet.show(
                        context,
                        viewModel: widget.viewModel,
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: logs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final log = logs[index];
                        final linkedNet = widget.viewModel.findNetworkById(
                          log.networkId,
                        );
                        return _MaintenanceCard(
                          log: log,
                          linkedSsid: linkedNet?.ssid,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => MaintenanceDetailView(
                                logId: log.id,
                                viewModel: widget.viewModel,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _MaintenanceCard extends StatelessWidget {
  const _MaintenanceCard({
    required this.log,
    required this.linkedSsid,
    required this.onTap,
  });

  final MaintenanceLog log;
  final String? linkedSsid;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dateFmt = DateFormat('dd MMM yyyy, HH:mm');

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                dateFmt.format(log.performedAt),
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                log.title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                log.actionTaken,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(log.type.label),
                  ),
                  Chip(
                    visualDensity: VisualDensity.compact,
                    label: Text(log.outcome.label),
                  ),
                  if (linkedSsid != null)
                    Chip(
                      visualDensity: VisualDensity.compact,
                      avatar: const Icon(Icons.wifi, size: 14),
                      label: Text(linkedSsid!),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
