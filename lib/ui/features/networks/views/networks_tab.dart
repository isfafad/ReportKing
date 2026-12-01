import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../domain/models/network_entry.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/sync_status_badge.dart';
import '../../logbook/view_models/logbook_view_model.dart';
import 'network_detail_view.dart';
import 'network_form_sheet.dart';

/// Displays locally saved Wi-Fi / Access Point SSIDs and passwords with sleek pass cards.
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
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Cari nama AP, ruangan, atau SSID...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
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
                      icon: Icons.router_rounded,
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
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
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
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.accentCyan.withAlpha(24),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  network.isAccessPoint ? 'Access Point' : 'Router Wi-Fi',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    color: AppTheme.accentCyan,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                network.ssid,
                style: Theme.of(
                  ctx,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w900),
              ),
              Text(
                network.siteName,
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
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
                'Scan QR ini dari kamera HP untuk langsung terhubung.',
                textAlign: TextAlign.center,
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Selesai'),
                ),
              ),
            ],
          ),
        ),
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
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.accentCyan, AppTheme.primaryIndigo],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.router_rounded,
                      size: 22,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          network.ssid,
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.2,
                              ),
                        ),
                        const SizedBox(height: 2),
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
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: network.isAccessPoint
                          ? AppTheme.accentEmerald.withAlpha(24)
                          : colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      network.isAccessPoint ? 'Access Point' : 'Router',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: network.isAccessPoint
                            ? AppTheme.accentEmerald
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.vpn_key_rounded,
                      size: 16,
                      color: Color(0xFF38BDF8),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        masked,
                        style: const TextStyle(
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          fontSize: 13.5,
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
                          color: Colors.white70,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Salin Password',
                        visualDensity: VisualDensity.compact,
                        onPressed: onCopyPassword,
                        icon: const Icon(
                          Icons.copy_rounded,
                          size: 17,
                          color: Colors.white70,
                        ),
                      ),
                    ],
                    IconButton(
                      tooltip: 'QR Code Wi-Fi',
                      visualDensity: VisualDensity.compact,
                      onPressed: onShowQr,
                      icon: const Icon(
                        Icons.qr_code_2_rounded,
                        size: 20,
                        color: Color(0xFF38BDF8),
                      ),
                    ),
                  ],
                ),
              ),
              if (network.notes.trim().isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 14,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        network.notes.trim(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
