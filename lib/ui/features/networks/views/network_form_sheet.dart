import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/models/network_entry.dart';
import '../../../core/widgets/saving_overlay.dart';
import '../../logbook/view_models/logbook_view_model.dart';

/// Simple modal form to store a Wi-Fi / Access Point SSID and password locally.
class NetworkFormSheet extends StatefulWidget {
  const NetworkFormSheet({
    super.key,
    required this.viewModel,
    this.existing,
  });

  final LogbookViewModel viewModel;
  final NetworkEntry? existing;

  static Future<void> show(
    BuildContext context, {
    required LogbookViewModel viewModel,
    NetworkEntry? existing,
  }) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) =>
            NetworkFormSheet(viewModel: viewModel, existing: existing),
      ),
    );
  }

  @override
  State<NetworkFormSheet> createState() => _NetworkFormSheetState();
}

class _NetworkFormSheetState extends State<NetworkFormSheet> {
  final _formKey = GlobalKey<FormState>();
  static const Uuid _uuid = Uuid();

  late final TextEditingController _siteCtrl;
  late final TextEditingController _ssidCtrl;
  late final TextEditingController _passwordCtrl;
  late final TextEditingController _notesCtrl;

  late bool _isAccessPoint;
  late NetworkSecurityType _securityType;
  bool _obscureWifiPass = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _siteCtrl = TextEditingController(text: e?.siteName ?? '');
    _ssidCtrl = TextEditingController(text: e?.ssid ?? '');
    _passwordCtrl = TextEditingController(text: e?.password ?? '');
    _notesCtrl = TextEditingController(text: e?.notes ?? '');
    _isAccessPoint = e?.isAccessPoint ?? true;
    _securityType = e?.securityType ?? NetworkSecurityType.wpa2;
  }

  @override
  void dispose() {
    _siteCtrl.dispose();
    _ssidCtrl.dispose();
    _passwordCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existing != null;
    return SavingOverlay(
      isSaving: _isSaving,
      message: 'Menyimpan Wi-Fi / AP...',
      child: Scaffold(
        appBar: AppBar(
          title: Text(isEdit ? 'Edit Wi-Fi / AP' : 'Tambah Wi-Fi / AP'),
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
              controller: _siteCtrl,
              decoration: const InputDecoration(
                labelText: 'Nama Perangkat / Lokasi *',
                hintText: 'Contoh: AP Ruang Kerja / Wi-Fi Lantai 2',
              ),
              validator: (v) => v == null || v.trim().isEmpty
                  ? 'Nama/lokasi wajib diisi'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ssidCtrl,
              decoration: const InputDecoration(
                labelText: 'SSID Wi-Fi *',
                hintText: 'Contoh: KANTOR-AP-01',
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'SSID wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordCtrl,
              obscureText: _obscureWifiPass,
              decoration: InputDecoration(
                labelText: 'Password Wi-Fi',
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureWifiPass
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                  onPressed: () =>
                      setState(() => _obscureWifiPass = !_obscureWifiPass),
                ),
              ),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<NetworkSecurityType>(
              isExpanded: true,
              initialValue: _securityType,
              decoration: const InputDecoration(labelText: 'Keamanan Wi-Fi'),
              items: NetworkSecurityType.values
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
                if (v != null) setState(() => _securityType = v);
              },
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _isAccessPoint,
              onChanged: (v) => setState(() => _isAccessPoint = v),
              title: const Text('Dijadikan Access Point (AP)'),
              subtitle: const Text(
                'Tandai jika perangkat di-setting ulang menjadi mode Access Point.',
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Catatan Singkat (Opsional)',
                hintText: 'Contoh: DHCP dimatikan, colok ke port LAN 1',
                alignLabelWithHint: true,
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final now = DateTime.now();
      final existing = widget.existing;
      final entry = (existing ??
              NetworkEntry(
                id: _uuid.v4(),
                siteName: '',
                ssid: '',
                password: '',
                createdAt: now,
                updatedAt: now,
              ))
          .copyWith(
            siteName: _siteCtrl.text.trim(),
            ssid: _ssidCtrl.text.trim(),
            password: _passwordCtrl.text,
            isAccessPoint: _isAccessPoint,
            securityType: _securityType,
            notes: _notesCtrl.text.trim(),
            updatedAt: now,
          );

      await Future.wait([
        widget.viewModel.saveNetwork(entry),
        Future<void>.delayed(const Duration(milliseconds: 350)),
      ]);
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }
}
