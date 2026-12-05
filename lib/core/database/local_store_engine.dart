import 'local_store_engine_stub.dart'
    if (dart.library.io) 'local_store_engine_io.dart'
    if (dart.library.js_interop) 'local_store_engine_web.dart';

/// Antarmuka penyimpanan Offline-First lintas platform:
/// - Android / iOS: Drift SQLite (`NativeDatabase`)
/// - Web / Test Fallback: Persistent JSON table (`SharedPreferences`)
abstract class LocalStoreEngine {
  String get engineLabel;

  Future<void> init();

  Future<List<Map<String, dynamic>>> getAllRows(String table);

  Future<void> upsertRow(String table, String id, Map<String, dynamic> data);

  Future<void> deleteRow(String table, String id);

  Future<void> clearTable(String table);

  static LocalStoreEngine create() => createPlatformStoreEngine();
}
