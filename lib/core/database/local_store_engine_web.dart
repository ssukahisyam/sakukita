import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'local_store_engine.dart';

class WebLocalStoreEngine implements LocalStoreEngine {
  SharedPreferences? _prefs;

  @override
  String get engineLabel => 'Indexed Local Store (Offline-First)';

  @override
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  @override
  Future<List<Map<String, dynamic>>> getAllRows(String table) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final raw = prefs.getString('sakukita_tbl_$table');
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
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final raw = prefs.getString('sakukita_tbl_$table');
    final map = raw != null && raw.isNotEmpty
        ? Map<String, dynamic>.from(jsonDecode(raw) as Map)
        : <String, dynamic>{};
    map[id] = data;
    await prefs.setString('sakukita_tbl_$table', jsonEncode(map));
  }

  @override
  Future<void> deleteRow(String table, String id) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final raw = prefs.getString('sakukita_tbl_$table');
    if (raw == null || raw.isEmpty) return;
    final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    map.remove(id);
    await prefs.setString('sakukita_tbl_$table', jsonEncode(map));
  }

  @override
  Future<void> clearTable(String table) async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.remove('sakukita_tbl_$table');
  }
}

LocalStoreEngine createPlatformStoreEngine() => WebLocalStoreEngine();
