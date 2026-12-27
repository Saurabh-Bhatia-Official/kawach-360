import 'package:web/web.dart' as web;
import 'local_store_interface.dart';

/// Persists Kawach 360 data in the browser's localStorage so contacts,
/// groups, call history, and settings survive page refreshes and restarts.
class WebLocalDatabaseStore implements LocalDatabaseStore {
  static const String _storageKey = 'kawach360_local_db_v1';

  @override
  Future<String?> readRaw() async {
    try {
      return web.window.localStorage.getItem(_storageKey);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeRaw(String jsonContent) async {
    try {
      web.window.localStorage.setItem(_storageKey, jsonContent);
    } catch (_) {}
  }
}

LocalDatabaseStore createPlatformLocalStore() => WebLocalDatabaseStore();
