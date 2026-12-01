import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../domain/models/maintenance_log.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/sync_status_badge.dart';
import '../../logbook/view_models/logbook_view_model.dart';
import 'maintenance_detail_view.dart';
import 'maintenance_form_sheet.dart';

/// Displays chronological maintenance logs with color-coded category badges.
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
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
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
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                      itemCount: logs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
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
    final dateFmt = DateFormat('dd MMM yyyy • HH:mm');

    final (Color accent, IconData typeIcon) = switch (log.type) {
      MaintenanceType.preventive => (
        AppTheme.accentEmerald,
        Icons.verified_user_outlined,
      ),
      MaintenanceType.corrective => (
        AppTheme.accentAmber,
        Icons.build_outlined,
      ),
      MaintenanceType.incident => (
        const Color(0xFFDC2626),
        Icons.report_problem_outlined,
      ),
      MaintenanceType.upgrade => (
        AppTheme.primaryIndigo,
        Icons.system_update_alt_rounded,
      ),
    };

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: accent.withAlpha(26),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(typeIcon, color: accent, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          log.title,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          dateFmt.format(log.performedAt),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                log.actionTaken,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(height: 1.4),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  _PillBadge(label: log.type.label, color: accent),
                  _PillBadge(
                    label: log.outcome.label,
                    color: AppTheme.accentCyan,
                  ),
                  if (linkedSsid != null)
                    _PillBadge(
                      label: linkedSsid!,
                      color: AppTheme.accentViolet,
                      icon: Icons.wifi_rounded,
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

class _PillBadge extends StatelessWidget {
  const _PillBadge({required this.label, required this.color, this.icon});

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(24),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
