import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/models/project_entry.dart';
import '../../../core/widgets/saving_overlay.dart';
import '../../logbook/view_models/logbook_view_model.dart';

/// Form screen for creating or editing a [ProjectEntry].
class ProjectFormSheet extends StatefulWidget {
  const ProjectFormSheet({super.key, required this.viewModel, this.existing});

  final LogbookViewModel viewModel;
  final ProjectEntry? existing;

  static Future<void> show(
    BuildContext context, {
    required LogbookViewModel viewModel,
    ProjectEntry? existing,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) =>
            ProjectFormSheet(viewModel: viewModel, existing: existing),
      ),
    );
  }

  @override
  State<ProjectFormSheet> createState() => _ProjectFormSheetState();
}

class _ProjectFormSheetState extends State<ProjectFormSheet> {
  final _formKey = GlobalKey<FormState>();
  static const Uuid _uuid = Uuid();

  late final TextEditingController _titleCtrl;
  late final TextEditingController _clientCtrl;
  late final TextEditingController _categoryCtrl;
  late final TextEditingController _summaryCtrl;
  late final TextEditingController _howItRanCtrl;

  late ProjectStatus _status;
  late DateTime _startDate;
  DateTime? _endDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _titleCtrl = TextEditingController(text: p?.title ?? '');
    _clientCtrl = TextEditingController(text: p?.clientOrSite ?? '');
    _categoryCtrl = TextEditingController(
      text: p?.category ?? 'Infrastruktur Jaringan',
    );
    _summaryCtrl = TextEditingController(text: p?.summary ?? '');
    _howItRanCtrl = TextEditingController(text: p?.howItRanSummary ?? '');
    _status = p?.status ?? ProjectStatus.inProgress;
    _startDate = p?.startDate ?? DateTime.now();
    _endDate = p?.endDate;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _clientCtrl.dispose();
    _categoryCtrl.dispose();
    _summaryCtrl.dispose();
    _howItRanCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final dateFmt = DateFormat('dd MMM yyyy');

    return SavingOverlay(
      isSaving: _isSaving,
      message: 'Menyimpan project...',
      child: Scaffold(
        appBar: AppBar(
          title: Text(isEdit ? 'Edit Project' : 'Tambah Project'),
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
            TextFormField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Project *',
                hintText: 'Contoh: Migrasi Core Switch & VLAN Kantor',
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Nama project wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _clientCtrl,
              decoration: const InputDecoration(
                labelText: 'Klien / Lokasi Site *',
                hintText: 'Contoh: Kantor Pusat Lt. 1-3',
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Klien/Site wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _categoryCtrl,
                    decoration: const InputDecoration(labelText: 'Kategori'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<ProjectStatus>(
                    isExpanded: true,
                    initialValue: _status,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: ProjectStatus.values
                        .map(
                          (s) => DropdownMenuItem(
                            value: s,
                            child: Text(
                              s.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _status = v;
                          if (v == ProjectStatus.completed && _endDate == null) {
                            _endDate = DateTime.now();
                          }
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(isStart: true),
                    icon: const Icon(Icons.event),
                    label: Text('Mulai: ${dateFmt.format(_startDate)}'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickDate(isStart: false),
                    icon: const Icon(Icons.event_available),
                    label: Text(
                      _endDate != null
                          ? 'Selesai: ${dateFmt.format(_endDate!)}'
                          : 'Tanggal Selesai (-)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _summaryCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Ringkasan Tujuan Project',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _howItRanCtrl,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Bagaimana Project Ini Berjalan',
                hintText:
                    'Jelaskan alur eksekusi, downtime, kerja tim, atau dinamika di lapangan...',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart ? _startDate : (_endDate ?? _startDate);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2015),
      lastDate: DateTime(2035),
    );
    if (picked == null) return;
    setState(() {
      if (isStart) {
        _startDate = picked;
      } else {
        _endDate = picked;
      }
    });
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final now = DateTime.now();
      final existing = widget.existing;
      final entry = ProjectEntry(
        id: existing?.id ?? _uuid.v4(),
        title: _titleCtrl.text.trim(),
        clientOrSite: _clientCtrl.text.trim(),
        category: _categoryCtrl.text.trim().isEmpty
            ? 'Umum'
            : _categoryCtrl.text.trim(),
        status: _status,
        startDate: _startDate,
        endDate: _endDate,
        summary: _summaryCtrl.text.trim(),
        howItRanSummary: _howItRanCtrl.text.trim(),
        timelineLogs: existing?.timelineLogs ?? const [],
        accomplishments: existing?.accomplishments ?? const [],
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      await Future.wait([
        widget.viewModel.saveProject(entry),
        Future<void>.delayed(const Duration(milliseconds: 350)),
      ]);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
