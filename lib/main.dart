import 'package:flutter/material.dart';

import 'data/repositories/logbook_repository.dart';
import 'data/services/github_api_service.dart';
import 'data/services/local_storage_service.dart';
import 'data/services/secure_storage_service.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/home/views/home_shell_view.dart';
import 'ui/features/logbook/view_models/logbook_view_model.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final repository = LogbookRepository(
    localStore: createDefaultLocalStore(),
    secretStore: FlutterSecureSecretStore(),
    githubApiService: GithubApiService(),
  );
  final viewModel = LogbookViewModel(repository: repository)..initialize();
  runApp(MaintDeckApp(viewModel: viewModel));
}

/// Root Flutter application widget for MaintDeck with Light/Dark mode support.
class MaintDeckApp extends StatefulWidget {
  const MaintDeckApp({super.key, required this.viewModel});

  final LogbookViewModel viewModel;

  @override
  State<MaintDeckApp> createState() => _MaintDeckAppState();
}

class _MaintDeckAppState extends State<MaintDeckApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.light
          ? ThemeMode.dark
          : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MaintDeck',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: _themeMode,
      home: HomeShellView(
        viewModel: widget.viewModel,
        isDarkMode: _themeMode == ThemeMode.dark,
        onToggleTheme: _toggleTheme,
      ),
    );
  }
}
