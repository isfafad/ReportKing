import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/models/daily_logbook_entry.dart';
import '../../../core/widgets/saving_overlay.dart';
import '../view_models/logbook_view_model.dart';

/// Modal form to create or edit a Maganghub [DailyLogbookEntry].
class DailyLogbookFormSheet extends StatefulWidget {
  const DailyLogbookFormSheet({
    super.key,
    required this.viewModel,
    this.existing,
    this.initialDate,
    this.initialActivities,
    this.initialLearning,
    this.initialObstacles,
    this.preselectedProjectId,
    this.preselectedNetworkId,
  });

  final LogbookViewModel viewModel;
  final DailyLogbookEntry? existing;
  final DateTime? initialDate;
  final List<String>? initialActivities;
  final String? initialLearning;
  final String? initialObstacles;
  final String? preselectedProjectId;
  final String? preselectedNetworkId;

  static Future<void> show(
    BuildContext context, {
    required LogbookViewModel viewModel,
    DailyLogbookEntry? existing,
    DateTime? initialDate,
    List<String>? initialActivities,
    String? initialLearning,
    String? initialObstacles,
    String? preselectedProjectId,
    String? preselectedNetworkId,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => DailyLogbookFormSheet(
          viewModel: viewModel,
          existing: existing,
          initialDate: initialDate,
          initialActivities: initialActivities,
          initialLearning: initialLearning,
          initialObstacles: initialObstacles,
          preselectedProjectId: preselectedProjectId,
          preselectedNetworkId: preselectedNetworkId,
        ),
      ),
    );
  }

  @override
  State<DailyLogbookFormSheet> createState() => _DailyLogbookFormSheetState();
}

class _DailyLogbookFormSheetState extends State<DailyLogbookFormSheet> {
  final _formKey = GlobalKey<FormState>();
  static const Uuid _uuid = Uuid();

  late DateTime _date;
  late final TextEditingController _activitiesCtrl;
  late final TextEditingController _learningCtrl;
  late final TextEditingController _obstaclesCtrl;
  String? _projectId;
  String? _networkId;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _date = e?.date ?? widget.initialDate ?? DateTime.now();
    final initialLines = e?.activities ?? widget.initialActivities ?? const [];
    _activitiesCtrl = TextEditingController(
      text: initialLines.map((line) => '- $line').join('\n'),
    );
    _learningCtrl = TextEditingController(
      text: e?.learning ?? widget.initialLearning ?? '',
    );
    _obstaclesCtrl = TextEditingController(
      text: e?.obstacles ?? widget.initialObstacles ?? '',
    );
    _projectId = e?.projectId ?? widget.preselectedProjectId;
    _networkId = e?.networkId ?? widget.preselectedNetworkId;
  }

  @override
  void dispose() {
    _activitiesCtrl.dispose();
    _learningCtrl.dispose();
    _obstaclesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final dateFmt = DateFormat('dd/MM/yy (EEEE)');
    final projects = widget.viewModel.projects;
    final networks = widget.viewModel.networks;

    final savingLabel = widget.viewModel.githubSettings.autoPush
        ? 'Menyimpan & push ke GitHub...'
        : 'Menyimpan logbook...';

    return SavingOverlay(
      isSaving: _isSaving,
      message: savingLabel,
      child: Scaffold(
        appBar: AppBar(
          title: Text(isEdit ? 'Edit Logbook Harian' : 'Catat Logbook Harian'),
          actions: [
            FilledButton(
              onPressed: _isSaving ? null : _submit,
              child: const Text('Simpan'),
            ),
            const SizedBox(width: 12),
          ],
        ),
        body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            OutlinedButton.icon(
              onPressed: _pickDate,
              icon: const Icon(Icons.calendar_today_outlined),
              label: Text('Tanggal: ${dateFmt.format(_date)}'),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _activitiesCtrl,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Uraian Aktivitas *',
                hintText:
                    'Tulis satu poin per baris (awalan "- " opsional):\n- Setting ulang 4 WiFi menjadi Access Point\n- Dokumentasi konfigurasi jaringan',
                alignLabelWithHint: true,
              ),
              validator: (v) => _parseActivities(v ?? '').isEmpty
                  ? 'Minimal isi 1 uraian aktivitas'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _learningCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Pembelajaran yang Diperoleh *',
                hintText:
                    'Melalui kegiatan ini, saya memperoleh pemahaman mengenai...',
                alignLabelWithHint: true,
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Pembelajaran yang diperoleh wajib diisi'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _obstaclesCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Kendala yang Dialami *',
                hintText:
                    'Kendala yang dihadapi adalah... (atau tulis "Tidak ada kendala berarti")',
                alignLabelWithHint: true,
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Kendala yang dialami wajib diisi'
                  : null,
            ),
            if (projects.isNotEmpty) ...[
              const SizedBox(height: 14),
              DropdownButtonFormField<String?>(
                isExpanded: true,
                initialValue: projects.any((p) => p.id == _projectId)
                    ? _projectId
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Terkait Project (Opsional)',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text(
                      'Tidak ada',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ...projects.map(
                    (p) => DropdownMenuItem<String?>(
                      value: p.id,
                      child: Text(
                        p.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => _projectId = v),
              ),
            ],
            if (networks.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<String?>(
                isExpanded: true,
                initialValue: networks.any((n) => n.id == _networkId)
                    ? _networkId
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Terkait Wi-Fi / AP (Opsional)',
                ),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text(
                      'Tidak ada',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ...networks.map(
                    (n) => DropdownMenuItem<String?>(
                      value: n.id,
                      child: Text(
                        '${n.siteName} (${n.ssid})',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
                onChanged: (v) => setState(() => _networkId = v),
              ),
            ],
          ],
        ),
      ),
      ),
    );
  }

  List<String> _parseActivities(String raw) {
    return raw
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .map((line) => line.startsWith('- ') ? line.substring(2).trim() : line)
        .where((line) => line.isNotEmpty)
        .toList();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final now = DateTime.now();
      final existing = widget.existing;
      final entry = DailyLogbookEntry(
        id: existing?.id ?? _uuid.v4(),
        date: _date,
        activities: _parseActivities(_activitiesCtrl.text),
        learning: _learningCtrl.text.trim(),
        obstacles: _obstaclesCtrl.text.trim(),
        projectId: _projectId,
        networkId: _networkId,
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      await Future.wait([
        widget.viewModel.saveDailyLog(entry),
        Future<void>.delayed(const Duration(milliseconds: 350)),
      ]);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
