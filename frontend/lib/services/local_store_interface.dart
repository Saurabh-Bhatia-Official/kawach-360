/// Abstract contract for persistent on-device storage used by Kawach 360.
abstract class LocalDatabaseStore {
  Future<String?> readRaw();
  Future<void> writeRaw(String jsonContent);
}

/// Simple in-memory store for tests and unsupported environments.
class InMemoryLocalDatabaseStore implements LocalDatabaseStore {
  String? _data;

  @override
  Future<String?> readRaw() async => _data;

  @override
  Future<void> writeRaw(String jsonContent) async {
    _data = jsonContent;
  }
}
