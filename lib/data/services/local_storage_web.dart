import 'dart:convert';

import 'package:web/web.dart' as web;

import '../../domain/models/logbook_bundle.dart';
import 'local_storage_service.dart';

/// Creates the browser localStorage-backed store for Flutter Web.
LogbookLocalStore createPlatformLocalStore() => WebLogbookLocalStore();

/// Browser localStorage persistence for Web preview/usage.
class WebLogbookLocalStore implements LogbookLocalStore {
  WebLogbookLocalStore({this.storageKey = 'report_king_logbook_v1'});

  final String storageKey;

  @override
  Future<LogbookBundle> load() async {
    final raw = web.window.localStorage.getItem(storageKey);
    if (raw == null || raw.trim().isEmpty) {
      return const LogbookBundle();
    }
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return LogbookBundle.fromJson(decoded);
  }

  @override
  Future<void> save(LogbookBundle bundle) async {
    final encoded = jsonEncode(bundle.toJson());
    web.window.localStorage.setItem(storageKey, encoded);
  }
}
