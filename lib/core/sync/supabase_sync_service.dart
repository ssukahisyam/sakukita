import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../database/local_store_engine.dart';
import '../models/finance_models.dart';

class SupabaseConfig {
  static const String defaultUrl = 'https://ovrrvbcxxpmqhdanwebb.supabase.co';
  static const String defaultPublishableKey =
      'sb_publishable_w0fZXWzEe4fuZofKuNBlpQ_mNIV-H4y';

  static const String envUrl = String.fromEnvironment('SUPABASE_URL');
  static const String envAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static const String _prefUrlKey = 'sakukita_supabase_url';
  static const String _prefAnonKey = 'sakukita_supabase_anon_key';

  static bool disableForTests = false;
  static bool _initialized = false;
  static String _activeUrl = '';

  static bool get isConnected => !disableForTests && _initialized;
  static String get activeUrl => _activeUrl;

  static Future<bool> tryInitialize() async {
    if (disableForTests) return false;
    if (_initialized) return true;
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = (prefs.getString(_prefUrlKey) ?? '').trim();
    final savedKey = (prefs.getString(_prefAnonKey) ?? '').trim();

    final url = savedUrl.isNotEmpty
        ? savedUrl
        : (envUrl.isNotEmpty ? envUrl : defaultUrl);
    final key = savedKey.isNotEmpty
        ? savedKey
        : (envAnonKey.isNotEmpty ? envAnonKey : defaultPublishableKey);

    if (url.isEmpty || key.isEmpty || !url.startsWith('http')) {
      return false;
    }

    try {
      await Supabase.initialize(url: url, publishableKey: key);
      _initialized = true;
      _activeUrl = url;
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> saveCustomCredentials(String url, String anonKey) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefUrlKey, url.trim());
    await prefs.setString(_prefAnonKey, anonKey.trim());
    return tryInitialize();
  }
}

class SupabaseSyncService {
  final LocalStoreEngine store;
  StreamSubscription<List<ConnectivityResult>>? _connSub;
  RealtimeChannel? _realtimeChannel;
  bool _isSyncing = false;

  SupabaseSyncService(this.store);

  SupabaseClient? get _client =>
      SupabaseConfig.isConnected ? Supabase.instance.client : null;

  void startAutoSync(Future<void> Function() onRemoteChanged) {
    _connSub?.cancel();
    _connSub = Connectivity().onConnectivityChanged.listen((results) async {
      final hasNet = results.any((r) => r != ConnectivityResult.none);
      if (hasNet && SupabaseConfig.isConnected) {
        await syncAll();
        await onRemoteChanged();
      }
    });

    final client = _client;
    if (client != null && client.auth.currentUser != null) {
      _realtimeChannel?.unsubscribe();
      _realtimeChannel = client
          .channel('sakukita-family-sync')
          .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            callback: (_) async {
              await pullFamilyData();
              await onRemoteChanged();
            },
          )
          .subscribe();
    }
  }

  void dispose() {
    _connSub?.cancel();
    _realtimeChannel?.unsubscribe();
  }

  Future<bool> syncAll() async {
    final client = _client;
    if (client == null || client.auth.currentUser == null || _isSyncing) {
      return false;
    }
    _isSyncing = true;
    try {
      await pushPendingLocalChanges();
      await pullFamilyData();
      return true;
    } catch (_) {
      return false;
    } finally {
      _isSyncing = false;
    }
  }

  Future<void> pushPendingLocalChanges() async {
    final client = _client;
    final uid = client?.auth.currentUser?.id;
    if (client == null || uid == null) return;

    // 1. Profiles (own profile only)
    final profiles = (await store.getAllRows('profiles'))
        .map(UserProfile.fromJson)
        .where((p) => p.id == uid && p.syncStatus != 'synced');
    for (final p in profiles) {
      await client.from('profiles').upsert(p.toSupabaseMap());
      await store.upsertRow(
        'profiles',
        p.id,
        p.copyWith(syncStatus: 'synced').toJson(),
      );
    }

    // 2. Family Groups & Members
    final groups = (await store.getAllRows('family_groups'))
        .map(FamilyGroup.fromJson)
        .where((g) => g.syncStatus != 'synced');
    for (final g in groups) {
      await client.from('family_groups').upsert(g.toSupabaseMap());
      await store.upsertRow(
        'family_groups',
        g.id,
        g.copyWith(syncStatus: 'synced').toJson(),
      );
    }

    final members = (await store.getAllRows('family_members'))
        .map(FamilyMember.fromJson)
        .where((m) => m.userId == uid && m.syncStatus != 'synced');
    for (final m in members) {
      final key = '${m.groupId}_${m.userId}';
      if (m.syncStatus == 'pending_delete') {
        await client
            .from('family_members')
            .delete()
            .eq('group_id', m.groupId)
            .eq('user_id', uid);
        await store.deleteRow('family_members', key);
      } else {
        await client.from('family_members').upsert(m.toSupabaseMap());
        await store.upsertRow(
          'family_members',
          key,
          FamilyMember(
            groupId: m.groupId,
            userId: m.userId,
            badgeColor: m.badgeColor,
            joinedAt: m.joinedAt,
            syncStatus: 'synced',
          ).toJson(),
        );
      }
    }

    // 3. Own Wallets, Categories, Debts, Transactions (RLS enforces user_id == uid)
    final wallets = (await store.getAllRows('wallets'))
        .map(WalletModel.fromJson)
        .where((w) => w.userId == uid && w.syncStatus != 'synced');
    for (final w in wallets) {
      await client.from('wallets').upsert(w.toSupabaseMap());
      await store.upsertRow(
        'wallets',
        w.id,
        w.copyWith(syncStatus: 'synced').toJson(),
      );
    }

    final categories = (await store.getAllRows('categories'))
        .map(CategoryModel.fromJson)
        .where((c) => c.userId == uid && c.syncStatus != 'synced');
    for (final c in categories) {
      await client.from('categories').upsert(c.toSupabaseMap());
      await store.upsertRow(
        'categories',
        c.id,
        c.copyWith(syncStatus: 'synced').toJson(),
      );
    }

    final debts = (await store.getAllRows('debts'))
        .map(DebtModel.fromJson)
        .where((d) => d.userId == uid && d.syncStatus != 'synced');
    for (final d in debts) {
      await client.from('debts').upsert(d.toSupabaseMap());
      await store.upsertRow(
        'debts',
        d.id,
        d.copyWith(syncStatus: 'synced').toJson(),
      );
    }

    final txs = (await store.getAllRows('transactions'))
        .map(TransactionModel.fromJson)
        .where((t) => t.userId == uid && t.syncStatus != 'synced');
    for (final t in txs) {
      await client.from('transactions').upsert(t.toSupabaseMap());
      await store.upsertRow(
        'transactions',
        t.id,
        t.copyWith(syncStatus: 'synced').toJson(),
      );
    }
  }

  Future<void> pullFamilyData() async {
    final client = _client;
    if (client == null || client.auth.currentUser == null) return;

    final remoteProfiles = await client.from('profiles').select();
    for (final row in remoteProfiles) {
      final p = UserProfile.fromJson(row);
      await store.upsertRow('profiles', p.id, p.toJson());
    }

    final remoteMembers = await client.from('family_members').select();
    final groupIds = <String>{};
    for (final row in remoteMembers) {
      final m = FamilyMember.fromJson(row);
      groupIds.add(m.groupId);
      await store.upsertRow(
        'family_members',
        '${m.groupId}_${m.userId}',
        m.toJson(),
      );
    }

    if (groupIds.isNotEmpty) {
      final remoteGroups = await client
          .from('family_groups')
          .select()
          .inFilter('id', groupIds.toList());
      for (final row in remoteGroups) {
        final g = FamilyGroup.fromJson(row);
        await store.upsertRow('family_groups', g.id, g.toJson());
      }
    }

    final remoteWallets = await client.from('wallets').select();
    for (final row in remoteWallets) {
      final w = WalletModel.fromJson(row);
      await store.upsertRow('wallets', w.id, w.toJson());
    }

    final remoteCats = await client.from('categories').select();
    for (final row in remoteCats) {
      final c = CategoryModel.fromJson(row);
      await store.upsertRow('categories', c.id, c.toJson());
    }

    final remoteDebts = await client.from('debts').select();
    for (final row in remoteDebts) {
      final d = DebtModel.fromJson(row);
      await store.upsertRow('debts', d.id, d.toJson());
    }

    final remoteTxs = await client.from('transactions').select();
    for (final row in remoteTxs) {
      final t = TransactionModel.fromJson(row);
      await store.upsertRow('transactions', t.id, t.toJson());
    }
  }
}
