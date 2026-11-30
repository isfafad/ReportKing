import '../../domain/models/logbook_bundle.dart';
import 'local_storage_io.dart'
    if (dart.library.js_interop) 'local_storage_web.dart'
    as platform_store;

/// Abstraction for persistent local storage of the logbook bundle.
abstract class LogbookLocalStore {
  Future<LogbookBundle> load();
  Future<void> save(LogbookBundle bundle);
}

/// Returns the appropriate [LogbookLocalStore] for the active platform.
LogbookLocalStore createDefaultLocalStore() =>
    platform_store.createPlatformLocalStore();

/// In-memory store useful for unit and widget tests.
class InMemoryLogbookLocalStore implements LogbookLocalStore {
  InMemoryLogbookLocalStore([this._bundle = const LogbookBundle()]);

  LogbookBundle _bundle;

  @override
  Future<LogbookBundle> load() async => _bundle;

  @override
  Future<void> save(LogbookBundle bundle) async {
    _bundle = bundle;
  }
}
