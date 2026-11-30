import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../domain/models/network_entry.dart';
import '../../logbook/view_models/logbook_view_model.dart';
import '../../maintenance/views/maintenance_form_sheet.dart';
import 'network_form_sheet.dart';

/// Detailed view of a local Wi-Fi / Access Point record with QR sharing.
class NetworkDetailView extends StatefulWidget {
  const NetworkDetailView({
    super.key,
    required this.networkId,
    required this.viewModel,
  });

  final String networkId;
  final LogbookViewModel viewModel;

  @override
  State<NetworkDetailView> createState() => _NetworkDetailViewState();
}

class _NetworkDetailViewState extends State<NetworkDetailView> {
  bool _showWifiPassword = false;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final network = widget.viewModel.findNetworkById(widget.networkId);
        if (network == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Detail Wi-Fi / AP')),
            body: const Center(child: Text('Data Wi-Fi tidak ditemukan.')),
          );
        }

        final relatedLogs = widget.viewModel.maintenanceForNetwork(network.id);

        return Scaffold(
          appBar: AppBar(
            title: Text(network.ssid),
            actions: [
              IconButton(
                tooltip: 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => NetworkFormSheet.show(
                  context,
                  viewModel: widget.viewModel,
                  existing: network,
                ),
              ),
              IconButton(
                tooltip: 'Hapus',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _confirmDelete(context, network),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              network.siteName,
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          Chip(
                            label: Text(
                              network.isAccessPoint
                                  ? 'Access Point'
                                  : 'Router',
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      _CopyableRow(
                        label: 'SSID',
                        value: network.ssid,
                        onCopy: () =>
                            _copy(context, network.ssid, 'SSID disalin'),
                      ),
                      const SizedBox(height: 8),
                      _SecretRow(
                        label: 'Password Wi-Fi',
                        value: network.password,
                        revealed: _showWifiPassword,
                        onToggle: () => setState(
                          () => _showWifiPassword = !_showWifiPassword,
                        ),
                        onCopy: () => _copy(
                          context,
                          network.password,
                          'Password Wi-Fi disalin',
                        ),
                      ),
                      const SizedBox(height: 8),
                      _InfoRow('Keamanan', network.securityType.label),
                      const _InfoRow(
                        'Penyimpanan',
                        'Lokal di perangkat (tidak di-push ke GitHub)',
                      ),
                      if (network.notes.trim().isNotEmpty)
                        _InfoRow('Catatan', network.notes),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        'QR Code Koneksi Wi-Fi',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: 180,
                        height: 180,
                        child: QrImageView(
                          data: network.toWifiQrPayload(),
                          version: QrVersions.auto,
                          backgroundColor: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Riwayat Perawatan Terkait (${relatedLogs.length})',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => MaintenanceFormSheet.show(
                      context,
                      viewModel: widget.viewModel,
                      preselectedNetworkId: network.id,
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('Catat'),
                  ),
                ],
              ),
              if (relatedLogs.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Belum ada riwayat perawatan untuk AP/Wi-Fi ini.',
                    ),
                  ),
                )
              else
                ...relatedLogs.map(
                  (log) => Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.build_circle_outlined),
                      title: Text(log.title),
                      subtitle: Text(
                        '${DateFormat('dd MMM yyyy').format(log.performedAt)} • ${log.type.label}',
                      ),
                      trailing: Text(log.outcome.label),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _copy(BuildContext context, String text, String message) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _confirmDelete(
    BuildContext context,
    NetworkEntry network,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Wi-Fi / AP?'),
        content: Text('Hapus data SSID "${network.ssid}"?'),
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
    if (confirmed == true && context.mounted) {
      await widget.viewModel.deleteNetwork(network.id);
      if (context.mounted) Navigator.of(context).pop();
    }
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final display = value.trim().isEmpty ? '-' : value.trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              display,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}

class _CopyableRow extends StatelessWidget {
  const _CopyableRow({
    required this.label,
    required this.value,
    required this.onCopy,
  });

  final String label;
  final String value;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 115,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          onPressed: onCopy,
          icon: const Icon(Icons.copy_outlined, size: 18),
        ),
      ],
    );
  }
}

class _SecretRow extends StatelessWidget {
  const _SecretRow({
    required this.label,
    required this.value,
    required this.revealed,
    required this.onToggle,
    required this.onCopy,
  });

  final String label;
  final String value;
  final bool revealed;
  final VoidCallback onToggle;
  final VoidCallback onCopy;

  @override
  Widget build(BuildContext context) {
    final shown = value.isEmpty
        ? '-'
        : (revealed ? value : '•' * value.length.clamp(8, 16));
    return Row(
      children: [
        SizedBox(
          width: 115,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            shown,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (value.isNotEmpty) ...[
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onToggle,
            icon: Icon(
              revealed
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 18,
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onCopy,
            icon: const Icon(Icons.copy_outlined, size: 18),
          ),
        ],
      ],
    );
  }
}
