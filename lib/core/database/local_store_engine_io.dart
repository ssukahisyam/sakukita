import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'local_store_engine.dart';

class _SakukitaDriftDb extends GeneratedDatabase {
  _SakukitaDriftDb(super.e);

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await customStatement('''
            CREATE TABLE IF NOT EXISTS kv_records (
              table_name TEXT NOT NULL,
              record_id TEXT NOT NULL,
              payload_json TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              PRIMARY KEY (table_name, record_id)
            );
          ''');
          await customStatement('''
            CREATE INDEX IF NOT EXISTS idx_kv_records_table
            ON kv_records (table_name);
          ''');
        },
      );
}

class IoLocalStoreEngine implements LocalStoreEngine {
  _SakukitaDriftDb? _driftDb;
  SharedPreferences? _fallbackPrefs;
  bool _usingDrift = false;

  @override
  String get engineLabel =>
      _usingDrift ? 'Drift SQLite (Offline-First)' : 'Local Cache (Offline-First)';

  @override
  Future<void> init() async {
    if (Platform.isAndroid || Platform.isIOS) {
      try {
        final dir = await getApplicationDocumentsDirectory();
        final file = File(p.join(dir.path, 'sakukita_offline.sqlite'));
        final executor = NativeDatabase.createInBackground(file);
        _driftDb = _SakukitaDriftDb(executor);
        await _driftDb!.customSelect('SELECT 1').get();
        _usingDrift = true;
        return;
      } catch (_) {
        _usingDrift = false;
      }
    }
    _fallbackPrefs = await SharedPreferences.getInstance();
  }

  @override
  Future<List<Map<String, dynamic>>> getAllRows(String table) async {
    if (_usingDrift && _driftDb != null) {
      final rows = await _driftDb!.customSelect(
        'SELECT payload_json FROM kv_records WHERE table_name = ?',
        variables: [Variable.withString(table)],
      ).get();
      return rows
          .map((r) =>
              jsonDecode(r.read<String>('payload_json')) as Map<String, dynamic>)
          .toList();
    }

    final raw = _fallbackPrefs?.getString('sakukita_tbl_$table');
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.values
        .map((v) => Map<String, dynamic>.from(v as Map))
        .toList();
  }

  @override
  Future<void> upsertRow(
    String table,
    String id,
    Map<String, dynamic> data,
  ) async {
    if (_usingDrift && _driftDb != null) {
      await _driftDb!.customStatement(
        '''
        INSERT INTO kv_records (table_name, record_id, payload_json, updated_at)
        VALUES (?, ?, ?, ?)
        ON CONFLICT(table_name, record_id) DO UPDATE SET
          payload_json = excluded.payload_json,
          updated_at = excluded.updated_at;
        ''',
        [
          table,
          id,
          jsonEncode(data),
          DateTime.now().toUtc().toIso8601String(),
        ],
      );
      return;
    }

    final prefs = _fallbackPrefs ?? await SharedPreferences.getInstance();
    final raw = prefs.getString('sakukita_tbl_$table');
    final map = raw != null && raw.isNotEmpty
        ? Map<String, dynamic>.from(jsonDecode(raw) as Map)
        : <String, dynamic>{};
    map[id] = data;
    await prefs.setString('sakukita_tbl_$table', jsonEncode(map));
  }

  @override
  Future<void> deleteRow(String table, String id) async {
    if (_usingDrift && _driftDb != null) {
      await _driftDb!.customStatement(
        'DELETE FROM kv_records WHERE table_name = ? AND record_id = ?',
        [table, id],
      );
      return;
    }

    final prefs = _fallbackPrefs ?? await SharedPreferences.getInstance();
    final raw = prefs.getString('sakukita_tbl_$table');
    if (raw == null || raw.isEmpty) return;
    final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    map.remove(id);
    await prefs.setString('sakukita_tbl_$table', jsonEncode(map));
  }

  @override
  Future<void> clearTable(String table) async {
    if (_usingDrift && _driftDb != null) {
      await _driftDb!.customStatement(
        'DELETE FROM kv_records WHERE table_name = ?',
        [table],
      );
      return;
    }

    final prefs = _fallbackPrefs ?? await SharedPreferences.getInstance();
    await prefs.remove('sakukita_tbl_$table');
  }
}

LocalStoreEngine createPlatformStoreEngine() => IoLocalStoreEngine();
