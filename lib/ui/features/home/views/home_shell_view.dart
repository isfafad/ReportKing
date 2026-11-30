import 'package:flutter/material.dart';

import '../../github_sync/views/github_settings_view.dart';
import '../../logbook/view_models/logbook_view_model.dart';
import '../../logbook/views/daily_logbook_form_sheet.dart';
import '../../logbook/views/daily_logbook_tab.dart';
import '../../maintenance/views/maintenance_form_sheet.dart';
import '../../networks/views/network_form_sheet.dart';
import '../../networks/views/networks_tab.dart';
import '../../projects/views/project_form_sheet.dart';
import '../../projects/views/projects_tab.dart';
import 'dashboard_tab.dart';

/// Main navigation shell with 4 tabs: Beranda, Logbook, Wi-Fi / AP, Project.
class HomeShellView extends StatefulWidget {
  const HomeShellView({super.key, required this.viewModel});

  final LogbookViewModel viewModel;

  @override
  State<HomeShellView> createState() => _HomeShellViewState();
}

class _HomeShellViewState extends State<HomeShellView> {
  int _currentIndex = 0;

  static const _titles = [
    'ReportKing',
    'Logbook & Perawatan',
    'Wi-Fi / Access Point',
    'Project & Capaian',
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        if (widget.viewModel.isLoading) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final pending = widget.viewModel.pendingSyncCount;

        return Scaffold(
          appBar: AppBar(
            title: Text(_titles[_currentIndex]),
            actions: [
              IconButton(
                tooltip: 'GitHub Sync',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) =>
                        GithubSettingsView(viewModel: widget.viewModel),
                  ),
                ),
                icon: Badge.count(
                  count: pending,
                  isLabelVisible: pending > 0,
                  child: const Icon(Icons.cloud_upload_outlined),
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
          body: IndexedStack(
            index: _currentIndex,
            children: [
              DashboardTab(
                viewModel: widget.viewModel,
                onNavigateTab: (idx) => setState(() => _currentIndex = idx),
              ),
              LogbookSectionTab(viewModel: widget.viewModel),
              NetworksTab(viewModel: widget.viewModel),
              ProjectsTab(viewModel: widget.viewModel),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _handleFabPressed(context),
            icon: const Icon(Icons.add),
            label: Text(_fabLabel()),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (idx) =>
                setState(() => _currentIndex = idx),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.dashboard_outlined),
                selectedIcon: Icon(Icons.dashboard),
                label: 'Beranda',
              ),
              NavigationDestination(
                icon: Icon(Icons.menu_book_outlined),
                selectedIcon: Icon(Icons.menu_book),
                label: 'Logbook',
              ),
              NavigationDestination(
                icon: Icon(Icons.router_outlined),
                selectedIcon: Icon(Icons.router),
                label: 'Wi-Fi / AP',
              ),
              NavigationDestination(
                icon: Icon(Icons.assignment_outlined),
                selectedIcon: Icon(Icons.assignment_turned_in),
                label: 'Project',
              ),
            ],
          ),
        );
      },
    );
  }

  String _fabLabel() {
    return switch (_currentIndex) {
      1 => 'Logbook',
      2 => 'Wi-Fi / AP',
      3 => 'Project',
      _ => 'Catat',
    };
  }

  void _handleFabPressed(BuildContext context) {
    switch (_currentIndex) {
      case 1:
        _showLogbookCreateMenu(context);
      case 2:
        NetworkFormSheet.show(context, viewModel: widget.viewModel);
      case 3:
        ProjectFormSheet.show(context, viewModel: widget.viewModel);
      default:
        _showQuickCreateMenu(context);
    }
  }

  void _showLogbookCreateMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.menu_book),
              title: const Text('Catat Logbook Harian (Maganghub)'),
              onTap: () {
                Navigator.of(ctx).pop();
                DailyLogbookFormSheet.show(
                  context,
                  viewModel: widget.viewModel,
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.build_circle),
              title: const Text('Catat Riwayat Perawatan'),
              onTap: () {
                Navigator.of(ctx).pop();
                MaintenanceFormSheet.show(
                  context,
                  viewModel: widget.viewModel,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showQuickCreateMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.menu_book),
              title: const Text('Catat Logbook Harian (Maganghub)'),
              onTap: () {
                Navigator.of(ctx).pop();
                DailyLogbookFormSheet.show(
                  context,
                  viewModel: widget.viewModel,
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.router),
              title: const Text('Simpan Wi-Fi / Access Point (SSID & Password)'),
              onTap: () {
                Navigator.of(ctx).pop();
                NetworkFormSheet.show(context, viewModel: widget.viewModel);
              },
            ),
            ListTile(
              leading: const Icon(Icons.assignment_turned_in),
              title: const Text('Catat Project & Hal yang Dituntaskan'),
              onTap: () {
                Navigator.of(ctx).pop();
                ProjectFormSheet.show(context, viewModel: widget.viewModel);
              },
            ),
            ListTile(
              leading: const Icon(Icons.build_circle),
              title: const Text('Catat Riwayat Perawatan'),
              onTap: () {
                Navigator.of(ctx).pop();
                MaintenanceFormSheet.show(
                  context,
                  viewModel: widget.viewModel,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
