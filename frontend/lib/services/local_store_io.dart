import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'local_store_interface.dart';

/// Persists Kawach 360 data in a durable local JSON database file inside
/// the OS application support directory (Windows/macOS/Linux/Android/iOS).
class FileLocalDatabaseStore implements LocalDatabaseStore {
  static const String _fileName = 'kawach360_local_db.json';

  Future<File> _resolveFile() async {
    final dir = await getApplicationSupportDirectory()
        .timeout(const Duration(seconds: 2));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return File('${dir.path}${Platform.pathSeparator}$_fileName');
  }

  @override
  Future<String?> readRaw() async {
    try {
      final file = await _resolveFile();
      if (!await file.exists()) return null;
      return await file.readAsString();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> writeRaw(String jsonContent) async {
    try {
      final file = await _resolveFile();
      final tempFile = File('${file.path}.tmp');
      await tempFile.writeAsString(jsonContent, flush: true);
      if (await file.exists()) {
        await file.delete();
      }
      await tempFile.rename(file.path);
    } catch (_) {}
  }
}

LocalDatabaseStore createPlatformLocalStore() => FileLocalDatabaseStore();
