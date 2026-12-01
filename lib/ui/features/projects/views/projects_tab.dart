import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../domain/models/project_entry.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/sync_status_badge.dart';
import '../../logbook/view_models/logbook_view_model.dart';
import 'project_detail_view.dart';
import 'project_form_sheet.dart';

/// Displays documented projects with visual completion progress bars.
class ProjectsTab extends StatefulWidget {
  const ProjectsTab({super.key, required this.viewModel});

  final LogbookViewModel viewModel;

  @override
  State<ProjectsTab> createState() => _ProjectsTabState();
}

class _ProjectsTabState extends State<ProjectsTab> {
  ProjectStatus? _selectedFilter;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final projects = widget.viewModel.projects.where((p) {
          if (_selectedFilter == null) return true;
          return p.status == _selectedFilter;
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
                    selected: _selectedFilter == null,
                    onSelected: (_) => setState(() => _selectedFilter = null),
                  ),
                  const SizedBox(width: 8),
                  ...ProjectStatus.values.map(
                    (status) => Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: FilterChip(
                        label: Text(status.label),
                        selected: _selectedFilter == status,
                        onSelected: (_) =>
                            setState(() => _selectedFilter = status),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: projects.isEmpty
                  ? EmptyStateView(
                      icon: Icons.assignment_turned_in_outlined,
                      title: 'Belum ada project',
                      subtitle:
                          'Catat project yang sedang berjalan maupun yang sudah tuntas, lengkap dengan kronologi pengerjaan dan daftar hasil yang dituntaskan.',
                      actionLabel: 'Tambah Project',
                      onAction: () => ProjectFormSheet.show(
                        context,
                        viewModel: widget.viewModel,
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                      itemCount: projects.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final project = projects[index];
                        return _ProjectCard(
                          project: project,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => ProjectDetailView(
                                projectId: project.id,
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

class _ProjectCard extends StatelessWidget {
  const _ProjectCard({required this.project, required this.onTap});

  final ProjectEntry project;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dateFmt = DateFormat('dd MMM yyyy');
    final totalDone = project.completedAccomplishmentsCount;
    final totalItems = project.accomplishments.length;
    final double progress = totalItems == 0
        ? (project.status == ProjectStatus.completed ? 1.0 : 0.0)
        : totalDone / totalItems;

    final Color statusColor = switch (project.status) {
      ProjectStatus.completed => AppTheme.accentEmerald,
      ProjectStatus.inProgress => AppTheme.primaryIndigo,
      ProjectStatus.planned => const Color(0xFF64748B),
      ProjectStatus.onHold => AppTheme.accentAmber,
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withAlpha(24),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      project.status.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: statusColor,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 13,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    dateFmt.format(project.startDate),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                project.title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${project.clientOrSite} • ${project.category}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (project.summary.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  project.summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(height: 1.4),
                ),
              ],
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 7,
                  backgroundColor: statusColor.withAlpha(28),
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.task_alt_rounded,
                    size: 15,
                    color: statusColor,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    '$totalDone/$totalItems dituntaskan',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: statusColor,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    Icons.timeline_rounded,
                    size: 15,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${project.timelineLogs.length} log progres',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.onSurfaceVariant,
                    ),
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
