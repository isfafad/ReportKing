import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/models/maintenance_log.dart';
import '../../../core/widgets/saving_overlay.dart';
import '../../logbook/view_models/logbook_view_model.dart';

/// Form to record or edit a [MaintenanceLog].
class MaintenanceFormSheet extends StatefulWidget {
  const MaintenanceFormSheet({
    super.key,
    required this.viewModel,
    this.existing,
    this.preselectedNetworkId,
    this.preselectedProjectId,
  });

  final LogbookViewModel viewModel;
  final MaintenanceLog? existing;
  final String? preselectedNetworkId;
  final String? preselectedProjectId;

  static Future<void> show(
    BuildContext context, {
    required LogbookViewModel viewModel,
    MaintenanceLog? existing,
    String? preselectedNetworkId,
    String? preselectedProjectId,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => MaintenanceFormSheet(
          viewModel: viewModel,
          existing: existing,
          preselectedNetworkId: preselectedNetworkId,
          preselectedProjectId: preselectedProjectId,
        ),
      ),
    );
  }

  @override
  State<MaintenanceFormSheet> createState() => _MaintenanceFormSheetState();
}

class _MaintenanceFormSheetState extends State<MaintenanceFormSheet> {
  final _formKey = GlobalKey<FormState>();
  static const Uuid _uuid = Uuid();

  late final TextEditingController _titleCtrl;
  late final TextEditingController _siteCtrl;
  late final TextEditingController _issueCtrl;
  late final TextEditingController _actionCtrl;
  late final TextEditingController _partsCtrl;
  late final TextEditingController _notesCtrl;

  late MaintenanceType _type;
  late MaintenanceOutcome _outcome;
  late DateTime _performedAt;
  DateTime? _nextDueDate;
  String? _networkId;
  String? _projectId;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _siteCtrl = TextEditingController(text: e?.siteName ?? '');
    _issueCtrl = TextEditingController(text: e?.issueFound ?? '');
    _actionCtrl = TextEditingController(text: e?.actionTaken ?? '');
    _partsCtrl = TextEditingController(text: e?.partsReplaced ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _type = e?.type ?? MaintenanceType.preventive;
    _outcome = e?.outcome ?? MaintenanceOutcome.resolved;
    _performedAt = e?.performedAt ?? DateTime.now();
    _nextDueDate = e?.nextDueDate;
    _networkId = e?.networkId ?? widget.preselectedNetworkId;
    _projectId = e?.projectId ?? widget.preselectedProjectId;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _siteCtrl.dispose();
    _issueCtrl.dispose();
    _actionCtrl.dispose();
    _partsCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    final dateFmt = DateFormat('dd MMM yyyy');
    final networks = widget.viewModel.networks;
    final projects = widget.viewModel.projects;

    return SavingOverlay(
      isSaving: _isSaving,
      message: 'Menyimpan riwayat perawatan...',
      child: Scaffold(
        appBar: AppBar(
          title: Text(isEdit ? 'Edit Log Perawatan' : 'Catat Perawatan'),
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
                labelText: 'Judul Perawatan *',
                hintText: 'Contoh: Pembersihan Rak & Update Firmware AP',
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Judul wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<MaintenanceType>(
                    isExpanded: true,
                    initialValue: _type,
                    decoration: const InputDecoration(labelText: 'Jenis'),
                    items: MaintenanceType.values
                        .map(
                          (e) => DropdownMenuItem(
                            value: e,
                            child: Text(
                              e.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _type = v);
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<MaintenanceOutcome>(
                    isExpanded: true,
                    initialValue: _outcome,
                    decoration: const InputDecoration(labelText: 'Hasil'),
                    items: MaintenanceOutcome.values
                        .map(
                          (e) => DropdownMenuItem(
                            value: e,
                            child: Text(
                              e.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => _outcome = v);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _siteCtrl,
              decoration: const InputDecoration(
                labelText: 'Site / Lokasi',
                hintText: 'Contoh: Kantor Pusat Lt. 2',
              ),
            ),
            const SizedBox(height: 12),
            if (networks.isNotEmpty) ...[
              DropdownButtonFormField<String?>(
                isExpanded: true,
                initialValue: networks.any((n) => n.id == _networkId)
                    ? _networkId
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Hubungkan ke Jaringan (Opsional)',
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
                onChanged: (v) {
                  setState(() {
                    _networkId = v;
                    if (v != null && _siteCtrl.text.trim().isEmpty) {
                      final matched = widget.viewModel.findNetworkById(v);
                      if (matched != null) {
                        _siteCtrl.text = matched.siteName;
                      }
                    }
                  });
                },
              ),
              const SizedBox(height: 12),
            ],
            if (projects.isNotEmpty) ...[
              DropdownButtonFormField<String?>(
                isExpanded: true,
                initialValue: projects.any((p) => p.id == _projectId)
                    ? _projectId
                    : null,
                decoration: const InputDecoration(
                  labelText: 'Hubungkan ke Project (Opsional)',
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
              const SizedBox(height: 12),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickPerformedDate,
                    icon: const Icon(Icons.event),
                    label: Text('Tanggal: ${dateFmt.format(_performedAt)}'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickNextDueDate,
                    icon: const Icon(Icons.event_repeat),
                    label: Text(
                      _nextDueDate != null
                          ? 'Berikutnya: ${dateFmt.format(_nextDueDate!)}'
                          : 'Jadwal Berikutnya (-)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _issueCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Temuan / Masalah Awal *',
                alignLabelWithHint: true,
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Temuan/kondisi awal wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _actionCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Tindakan yang Dilakukan *',
                alignLabelWithHint: true,
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Tindakan yang dilakukan wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _partsCtrl,
              decoration: const InputDecoration(
                labelText: 'Komponen / Perangkat Diganti atau Diubah',
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan Tambahan',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Future<void> _pickPerformedDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _performedAt,
      firstDate: DateTime(2015),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        _performedAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _performedAt.hour,
          _performedAt.minute,
        );
      });
    }
  }

  Future<void> _pickNextDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDueDate ?? DateTime.now().add(const Duration(days: 90)),
      firstDate: DateTime(2015),
      lastDate: DateTime(2035),
    );
    if (picked != null) setState(() => _nextDueDate = picked);
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final now = DateTime.now();
      final existing = widget.existing;
      final entry = MaintenanceLog(
        id: existing?.id ?? _uuid.v4(),
        title: _titleCtrl.text.trim(),
        type: _type,
        networkId: _networkId,
        projectId: _projectId,
        siteName: _siteCtrl.text.trim(),
        performedAt: _performedAt,
        issueFound: _issueCtrl.text.trim(),
        actionTaken: _actionCtrl.text.trim(),
        partsReplaced: _partsCtrl.text.trim(),
        outcome: _outcome,
        nextDueDate: _nextDueDate,
        notes: _notesCtrl.text.trim(),
        createdAt: existing?.createdAt ?? now,
        updatedAt: now,
      );
      await Future.wait([
        widget.viewModel.saveMaintenanceLog(entry),
        Future<void>.delayed(const Duration(milliseconds: 350)),
      ]);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
