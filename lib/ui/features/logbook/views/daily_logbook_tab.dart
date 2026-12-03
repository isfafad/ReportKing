import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../../../domain/models/daily_logbook_entry.dart';
import '../../../core/theme/app_theme.dart';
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
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest.withAlpha(130),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _SegmentPillButton(
                    icon: Icons.menu_book_rounded,
                    label: 'Logbook Harian',
                    selected: _segment == 0,
                    onTap: () => setState(() => _segment = 0),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: _SegmentPillButton(
                    icon: Icons.build_circle_outlined,
                    label: 'Riwayat Perawatan',
                    selected: _segment == 1,
                    onTap: () => setState(() => _segment = 1),
                  ),
                ),
              ],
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

class _SegmentPillButton extends StatelessWidget {
  const _SegmentPillButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        color: selected ? Theme.of(context).cardTheme.color : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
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
            icon: Icons.menu_book_rounded,
            title: 'Belum ada Logbook Harian',
            subtitle:
                'Catat Uraian Aktivitas, Pembelajaran yang Diperoleh, dan Kendala yang Dialami dengan format Maganghub-logbook.txt.',
            actionLabel: 'Buat Logbook Hari Ini',
            onAction: () =>
                DailyLogbookFormSheet.show(context, viewModel: viewModel),
          );
        }

        // Disable Android 12+ StretchingOverscrollIndicator which hitches on fast fling-to-edge,
        // and use smooth BouncingScrollPhysics with minimal per-item delegate overhead.
        return ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            addAutomaticKeepAlives: false,
            addSemanticIndexes: false,
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final entry = entries[index];
              return Padding(
                key: ValueKey(entry.id),
                padding: EdgeInsets.only(
                  bottom: index == entries.length - 1 ? 0 : 12,
                ),
                child: _DailyLogbookCard(
                  entry: entry,
                  onCopyTxt: () => _copy(
                    context,
                    viewModel.formatEntryTxt(entry),
                    'Format .txt disalin',
                  ),
                  onOpenActions: () => _showEntryActionsSheet(context, entry),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _copy(BuildContext context, String text, String msg) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  void _showEntryActionsSheet(BuildContext context, DailyLogbookEntry entry) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Edit'),
              onTap: () {
                Navigator.of(ctx).pop();
                DailyLogbookFormSheet.show(
                  context,
                  viewModel: viewModel,
                  existing: entry,
                );
              },
            ),
            ListTile(
              leading: Icon(
                Icons.delete_outline,
                color: Theme.of(ctx).colorScheme.error,
              ),
              title: Text(
                'Hapus',
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _confirmDelete(context, entry);
              },
            ),
          ],
        ),
      ),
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

/// Ultra-lightweight logbook card with a single State managing all 3 expandable boxes.
class _DailyLogbookCard extends StatefulWidget {
  const _DailyLogbookCard({
    required this.entry,
    required this.onCopyTxt,
    required this.onOpenActions,
  });

  final DailyLogbookEntry entry;
  final VoidCallback onCopyTxt;
  final VoidCallback onOpenActions;

  @override
  State<_DailyLogbookCard> createState() => _DailyLogbookCardState();
}

class _DailyLogbookCardState extends State<_DailyLogbookCard> {
  static final DateFormat _dateFmt = DateFormat('dd/MM/yy');

  // Bitmask for sections 0 (activities), 1 (learning), 2 (obstacles).
  int _animatedMask = 0;
  int _expandedMask = 0;

  bool _isAnimated(int idx) => (_animatedMask & (1 << idx)) != 0;
  bool _isExpanded(int idx) => (_expandedMask & (1 << idx)) != 0;

  void _toggleSection(int idx) {
    final bit = 1 << idx;
    if ((_animatedMask & bit) == 0) {
      setState(() => _animatedMask |= bit);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _expandedMask |= bit);
      });
      return;
    }
    setState(() => _expandedMask ^= bit);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bodyStyle = theme.textTheme.bodySmall?.copyWith(height: 1.4);
    final labelBaseStyle = theme.textTheme.labelMedium;
    final entry = widget.entry;
    final dateStr = _dateFmt.format(entry.date);

    final activitiesPreview = entry.activities.isEmpty
        ? '-'
        : entry.activities.take(3).map((a) => '• $a').join('\n');

    final blueAccent = isDark
        ? const Color(0xFF60A5FA)
        : const Color(0xFF1D4ED8);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0))
              .withAlpha(200),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppTheme.primaryIndigo,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.calendar_today_rounded,
                          size: 13,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          dateStr,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 12.5,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const Spacer(),
                SyncStatusBadge(status: entry.syncStatus),
                const SizedBox(width: 6),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onCopyTxt,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      Icons.copy_rounded,
                      size: 18,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onOpenActions,
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      Icons.more_vert_rounded,
                      size: 20,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildSectionBox(
              index: 0,
              icon: Icons.checklist_rounded,
              title: 'Uraian Aktivitas',
              accentColor: blueAccent,
              bgColor: isDark
                  ? const Color(0xFF1E3A8A).withAlpha(75)
                  : const Color(0xFFEFF6FF),
              borderColor: const Color(0xFF3B82F6).withAlpha(65),
              labelBaseStyle: labelBaseStyle,
              bodyStyle: bodyStyle,
              collapsedText: activitiesPreview,
              expandedBuilder: () => Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: entry.activities
                    .map(
                      (act) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              margin: const EdgeInsets.only(top: 6, right: 8),
                              width: 5,
                              height: 5,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: blueAccent,
                              ),
                            ),
                            Expanded(child: Text(act, style: bodyStyle)),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
            const SizedBox(height: 8),
            _buildSectionBox(
              index: 1,
              icon: Icons.lightbulb_outline_rounded,
              title: 'Pembelajaran yang Diperoleh',
              accentColor: AppTheme.accentEmerald,
              bgColor: isDark
                  ? const Color(0xFF064E3B).withAlpha(80)
                  : const Color(0xFFECFDF5),
              borderColor: AppTheme.accentEmerald.withAlpha(60),
              labelBaseStyle: labelBaseStyle,
              bodyStyle: bodyStyle,
              collapsedText: entry.learning,
              expandedBuilder: () => Text(entry.learning, style: bodyStyle),
            ),
            const SizedBox(height: 8),
            _buildSectionBox(
              index: 2,
              icon: Icons.warning_amber_rounded,
              title: 'Kendala yang Dialami',
              accentColor: AppTheme.accentAmber,
              bgColor: isDark
                  ? const Color(0xFF78350F).withAlpha(75)
                  : const Color(0xFFFFFBEB),
              borderColor: AppTheme.accentAmber.withAlpha(65),
              labelBaseStyle: labelBaseStyle,
              bodyStyle: bodyStyle,
              collapsedText: entry.obstacles,
              expandedBuilder: () => Text(entry.obstacles, style: bodyStyle),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionBox({
    required int index,
    required IconData icon,
    required String title,
    required Color accentColor,
    required Color bgColor,
    required Color borderColor,
    required TextStyle? labelBaseStyle,
    required TextStyle? bodyStyle,
    required String collapsedText,
    required Widget Function() expandedBuilder,
  }) {
    final animated = _isAnimated(index);
    final expanded = _isExpanded(index);
    final previewWidget = Text(
      collapsedText,
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
      style: bodyStyle,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: accentColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    style: labelBaseStyle?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            if (animated)
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 200),
                firstCurve: Curves.easeOut,
                secondCurve: Curves.easeOut,
                sizeCurve: Curves.easeOutCubic,
                crossFadeState: expanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                firstChild: previewWidget,
                secondChild: expandedBuilder(),
              )
            else
              previewWidget,
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerRight,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _toggleSection(index),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        expanded ? 'Tutup detail' : 'Lihat detail',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: accentColor,
                        ),
                      ),
                      const SizedBox(width: 2),
                      if (animated)
                        AnimatedRotation(
                          turns: expanded ? 0.5 : 0.0,
                          duration: const Duration(milliseconds: 200),
                          curve: Curves.easeOutCubic,
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: accentColor,
                          ),
                        )
                      else
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: accentColor,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
