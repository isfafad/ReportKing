import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/models/logbook_bundle.dart';
import 'local_storage_service.dart';

/// Creates the native file-backed store for Android, iOS, and Desktop.
LogbookLocalStore createPlatformLocalStore() => JsonFileLogbookLocalStore();

/// Local JSON file persistence in the application documents directory.
class JsonFileLogbookLocalStore implements LogbookLocalStore {
  JsonFileLogbookLocalStore({
    Future<Directory> Function()? directoryProvider,
    this.fileName = 'report_king_logbook.json',
  }) : _directoryProvider =
           directoryProvider ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _directoryProvider;
  final String fileName;

  Future<File> _resolveFile() async {
    final dir = await _directoryProvider();
    return File(p.join(dir.path, fileName));
  }

  @override
  Future<LogbookBundle> load() async {
    final file = await _resolveFile();
    if (!await file.exists()) {
      return const LogbookBundle();
    }
    final raw = await file.readAsString();
    if (raw.trim().isEmpty) {
      return const LogbookBundle();
    }
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return LogbookBundle.fromJson(decoded);
  }

  @override
  Future<void> save(LogbookBundle bundle) async {
    final file = await _resolveFile();
    await file.parent.create(recursive: true);
    final tempFile = File('${file.path}.tmp');
    final encoded = const JsonEncoder.withIndent('  ').convert(bundle.toJson());
    await tempFile.writeAsString(encoded, flush: true);
    await tempFile.rename(file.path);
  }
}
