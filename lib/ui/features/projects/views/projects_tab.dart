import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../domain/models/project_entry.dart';
import '../../../core/widgets/sync_status_badge.dart';
import '../../logbook/view_models/logbook_view_model.dart';
import 'project_detail_view.dart';
import 'project_form_sheet.dart';

/// Displays documented projects, progress summaries, and accomplished deliverables.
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
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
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
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: projects.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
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

    final (Color badgeBg, Color badgeFg) = switch (project.status) {
      ProjectStatus.completed => (
        const Color(0xFFE6F4EA),
        const Color(0xFF137333),
      ),
      ProjectStatus.inProgress => (
        const Color(0xFFE8F0FE),
        const Color(0xFF1967D2),
      ),
      ProjectStatus.planned => (
        const Color(0xFFF1F3F4),
        const Color(0xFF5F6368),
      ),
      ProjectStatus.onHold => (
        const Color(0xFFFEF7E0),
        const Color(0xFFB06000),
      ),
    };

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      project.status.label,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: badgeFg,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    dateFmt.format(project.startDate),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                project.title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                '${project.clientOrSite} • ${project.category}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              if (project.summary.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  project.summary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 16,
                    color: colorScheme.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$totalDone/$totalItems dituntaskan',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Icon(
                    Icons.timeline,
                    size: 16,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${project.timelineLogs.length} log progres',
                    style: TextStyle(
                      fontSize: 12,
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
