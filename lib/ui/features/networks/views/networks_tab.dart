import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../domain/models/network_entry.dart';
import '../../../core/widgets/sync_status_badge.dart';
import '../../logbook/view_models/logbook_view_model.dart';
import 'network_detail_view.dart';
import 'network_form_sheet.dart';

/// Displays locally saved Wi-Fi / Access Point SSIDs and passwords.
class NetworksTab extends StatefulWidget {
  const NetworksTab({super.key, required this.viewModel});

  final LogbookViewModel viewModel;

  @override
  State<NetworksTab> createState() => _NetworksTabState();
}

class _NetworksTabState extends State<NetworksTab> {
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _revealedIds = <String>{};
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final filtered = widget.viewModel.networks.where((net) {
          if (_query.isEmpty) return true;
          final q = _query.toLowerCase();
          return net.siteName.toLowerCase().contains(q) ||
              net.ssid.toLowerCase().contains(q) ||
              net.notes.toLowerCase().contains(q);
        }).toList();

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Cari nama AP, lokasi, atau SSID...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                ),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? EmptyStateView(
                      icon: Icons.router_outlined,
                      title: _query.isEmpty
                          ? 'Belum ada data Wi-Fi / AP'
                          : 'Wi-Fi tidak ditemukan',
                      subtitle: _query.isEmpty
                          ? 'Simpan daftar SSID dan password Wi-Fi yang sudah di-setting ulang menjadi Access Point (tersimpan lokal saja).'
                          : 'Coba kata kunci pencarian yang lain.',
                      actionLabel: _query.isEmpty ? 'Tambah Wi-Fi / AP' : null,
                      onAction: _query.isEmpty
                          ? () => NetworkFormSheet.show(
                              context,
                              viewModel: widget.viewModel,
                            )
                          : null,
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final net = filtered[index];
                        final isRevealed = _revealedIds.contains(net.id);
                        return _NetworkCard(
                          network: net,
                          isPasswordRevealed: isRevealed,
                          onToggleReveal: () {
                            setState(() {
                              if (isRevealed) {
                                _revealedIds.remove(net.id);
                              } else {
                                _revealedIds.add(net.id);
                              }
                            });
                          },
                          onCopyPassword: () => _copyText(
                            context,
                            net.password,
                            'Password SSID "${net.ssid}" disalin',
                          ),
                          onShowQr: () => _showWifiQrDialog(context, net),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => NetworkDetailView(
                                networkId: net.id,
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

  Future<void> _copyText(
    BuildContext context,
    String text,
    String message,
  ) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  void _showWifiQrDialog(BuildContext context, NetworkEntry network) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(network.ssid),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${network.siteName} • ${network.isAccessPoint ? 'Access Point' : 'Router'}',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 210,
              height: 210,
              child: QrImageView(
                data: network.toWifiQrPayload(),
                version: QrVersions.auto,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Scan QR ini dari kamera HP untuk terhubung ke Wi-Fi.',
              textAlign: TextAlign.center,
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }
}

class _NetworkCard extends StatelessWidget {
  const _NetworkCard({
    required this.network,
    required this.isPasswordRevealed,
    required this.onToggleReveal,
    required this.onCopyPassword,
    required this.onShowQr,
    required this.onTap,
  });

  final NetworkEntry network;
  final bool isPasswordRevealed;
  final VoidCallback onToggleReveal;
  final VoidCallback onCopyPassword;
  final VoidCallback onShowQr;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final masked = network.password.isEmpty
        ? '(Open / tanpa password)'
        : (isPasswordRevealed
              ? network.password
              : '•' * network.password.length.clamp(8, 16));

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
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: colorScheme.primaryContainer,
                    child: Icon(
                      Icons.router_outlined,
                      size: 20,
                      color: colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          network.ssid,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          network.siteName,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: network.isAccessPoint
                          ? const Color(0xFFE8F0FE)
                          : colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      network.isAccessPoint ? 'Access Point' : 'Router',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: network.isAccessPoint
                            ? const Color(0xFF1967D2)
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withAlpha(110),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.key_outlined, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        masked,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w600,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (network.password.isNotEmpty) ...[
                      IconButton(
                        tooltip: isPasswordRevealed
                            ? 'Sembunyikan'
                            : 'Tampilkan',
                        visualDensity: VisualDensity.compact,
                        onPressed: onToggleReveal,
                        icon: Icon(
                          isPasswordRevealed
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 18,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Salin Password',
                        visualDensity: VisualDensity.compact,
                        onPressed: onCopyPassword,
                        icon: const Icon(Icons.copy_outlined, size: 18),
                      ),
                    ],
                    IconButton(
                      tooltip: 'QR Code Wi-Fi',
                      visualDensity: VisualDensity.compact,
                      onPressed: onShowQr,
                      icon: const Icon(Icons.qr_code_2, size: 20),
                    ),
                  ],
                ),
              ),
              if (network.notes.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  network.notes.trim(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
