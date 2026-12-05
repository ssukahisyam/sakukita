import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../database/local_store_engine.dart';
import '../models/finance_models.dart';
import '../sync/supabase_sync_service.dart';
import '../theme/pastel_palette.dart';

const _uuid = Uuid();

class TransactionFilter {
  final String query;
  final String? walletId;
  final String? categoryId;
  final String? memberUserId;

  const TransactionFilter({
    this.query = '',
    this.walletId,
    this.categoryId,
    this.memberUserId,
  });

  bool get hasActiveFilter =>
      query.trim().isNotEmpty ||
      walletId != null ||
      categoryId != null ||
      memberUserId != null;

  TransactionFilter copyWith({
    String? query,
    String? walletId,
    bool clearWallet = false,
    String? categoryId,
    bool clearCategory = false,
    String? memberUserId,
    bool clearMember = false,
  }) {
    return TransactionFilter(
      query: query ?? this.query,
      walletId: clearWallet ? null : (walletId ?? this.walletId),
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      memberUserId: clearMember ? null : (memberUserId ?? this.memberUserId),
    );
  }
}

class MemberSummary {
  final UserProfile profile;
  final String badgeHex;
  final int totalBalance;
  final int monthlyIncome;
  final int monthlyExpense;

  const MemberSummary({
    required this.profile,
    required this.badgeHex,
    required this.totalBalance,
    required this.monthlyIncome,
    required this.monthlyExpense,
  });
}

class CategoryStatItem {
  final CategoryModel category;
  final int amount;
  final double percentage;

  const CategoryStatItem({
    required this.category,
    required this.amount,
    required this.percentage,
  });
}

class AppState {
  final bool initialized;
  final ThemeMode themeMode;
  final ScopeMode scopeMode;
  final DateTime selectedMonth;
  final TransactionFilter filter;
  final String storageLabel;
  final bool isCloudConnected;
  final int pendingSyncCount;

  final UserProfile? currentUser;
  final List<UserProfile> profiles;
  final List<FamilyGroup> familyGroups;
  final List<FamilyMember> familyMembers;
  final List<WalletModel> wallets;
  final List<CategoryModel> categories;
  final List<DebtModel> debts;
  final List<TransactionModel> transactions;

  const AppState({
    this.initialized = false,
    this.themeMode = ThemeMode.light,
    this.scopeMode = ScopeMode.personal,
    required this.selectedMonth,
    this.filter = const TransactionFilter(),
    this.storageLabel = 'Offline-First',
    this.isCloudConnected = false,
    this.pendingSyncCount = 0,
    this.currentUser,
    this.profiles = const [],
    this.familyGroups = const [],
    this.familyMembers = const [],
    this.wallets = const [],
    this.categories = const [],
    this.debts = const [],
    this.transactions = const [],
  });

  AppState copyWith({
    bool? initialized,
    ThemeMode? themeMode,
    ScopeMode? scopeMode,
    DateTime? selectedMonth,
    TransactionFilter? filter,
    String? storageLabel,
    bool? isCloudConnected,
    int? pendingSyncCount,
    UserProfile? currentUser,
    bool clearCurrentUser = false,
    List<UserProfile>? profiles,
    List<FamilyGroup>? familyGroups,
    List<FamilyMember>? familyMembers,
    List<WalletModel>? wallets,
    List<CategoryModel>? categories,
    List<DebtModel>? debts,
    List<TransactionModel>? transactions,
  }) {
    return AppState(
      initialized: initialized ?? this.initialized,
      themeMode: themeMode ?? this.themeMode,
      scopeMode: scopeMode ?? this.scopeMode,
      selectedMonth: selectedMonth ?? this.selectedMonth,
      filter: filter ?? this.filter,
      storageLabel: storageLabel ?? this.storageLabel,
      isCloudConnected: isCloudConnected ?? this.isCloudConnected,
      pendingSyncCount: pendingSyncCount ?? this.pendingSyncCount,
      currentUser: clearCurrentUser ? null : (currentUser ?? this.currentUser),
      profiles: profiles ?? this.profiles,
      familyGroups: familyGroups ?? this.familyGroups,
      familyMembers: familyMembers ?? this.familyMembers,
      wallets: wallets ?? this.wallets,
      categories: categories ?? this.categories,
      debts: debts ?? this.debts,
      transactions: transactions ?? this.transactions,
    );
  }

  /// Grup keluarga aktif milik pengguna saat ini (jika sudah terhubung).
  FamilyGroup? get activeFamilyGroup {
    final uid = currentUser?.id;
    if (uid == null) return null;
    final membership =
        familyMembers.where((m) => m.userId == uid).firstOrNull;
    if (membership == null) return null;
    return familyGroups.where((g) => g.id == membership.groupId).firstOrNull;
  }

  /// Daftar ID pemilik akun yang masuk dalam cakupan aktif:
  /// - Pribadi: hanya `currentUser.id`
  /// - Gabungan: 100% seluruh anggota di grup pasangan/keluarga yang sama
  Set<String> get visibleOwnerIds {
    final uid = currentUser?.id;
    if (uid == null) return {};
    if (scopeMode == ScopeMode.personal) return {uid};
    final group = activeFamilyGroup;
    if (group == null) return {uid};
    final memberIds = familyMembers
        .where((m) => m.groupId == group.id)
        .map((m) => m.userId)
        .toSet();
    memberIds.add(uid);
    return memberIds;
  }

  UserProfile? profileById(String userId) =>
      profiles.where((p) => p.id == userId).firstOrNull;

  String memberName(String userId) {
    if (userId == currentUser?.id) {
      return currentUser?.displayName ?? 'Saya';
    }
    return profileById(userId)?.displayName ?? 'Anggota';
  }

  String memberBadgeHex(String userId) {
    final group = activeFamilyGroup;
    if (group != null) {
      final m = familyMembers
          .where((fm) => fm.groupId == group.id && fm.userId == userId)
          .firstOrNull;
      if (m != null) return m.badgeColor;
    }
    return profileById(userId)?.avatarPastelHex ?? '#FFDCC8';
  }

  bool isOwnRecord(String ownerUserId) => ownerUserId == currentUser?.id;

  /// Saldo aktual sebuah dompet (saldo awal + masuk - keluar +/- transfer +/- utang).
  int walletCurrentBalance(String walletId) {
    final wallet =
        wallets.where((w) => w.id == walletId && !w.isDeleted).firstOrNull;
    if (wallet == null) return 0;

    int bal = wallet.initialBalance;
    for (final tx in transactions) {
      if (tx.isDeleted) continue;
      if (tx.txType == TxType.income && tx.walletId == walletId) {
        bal += tx.amount;
      } else if (tx.txType == TxType.expense && tx.walletId == walletId) {
        bal -= tx.amount;
      } else if (tx.txType == TxType.transfer) {
        if (tx.walletId == walletId) bal -= tx.amount;
        if (tx.toWalletId == walletId) bal += tx.amount;
      } else if (tx.txType == TxType.debtAdjustment && tx.walletId == walletId) {
        // positif = dana masuk dompet (pinjam uang / terima pelunasan piutang)
        // negatif = dana keluar dompet (beri pinjaman / bayar cicilan utang)
        bal += tx.amount;
      }
    }
    return bal;
  }

  List<WalletModel> get activeScopeWallets {
    final ids = visibleOwnerIds;
    return wallets
        .where((w) => !w.isDeleted && ids.contains(w.userId))
        .toList();
  }

  List<WalletModel> get ownWallets {
    final uid = currentUser?.id;
    if (uid == null) return [];
    return wallets.where((w) => !w.isDeleted && w.userId == uid).toList();
  }

  List<CategoryModel> get availableCategories {
    final ids = visibleOwnerIds;
    return categories
        .where((c) => !c.isDeleted && ids.contains(c.userId))
        .toList();
  }

  List<CategoryModel> ownCategoriesByKind(String kind) {
    final uid = currentUser?.id;
    if (uid == null) return [];
    return categories
        .where((c) => !c.isDeleted && c.userId == uid && c.kind == kind)
        .toList();
  }

  CategoryModel? categoryById(String? id) {
    if (id == null) return null;
    return categories.where((c) => c.id == id).firstOrNull;
  }

  WalletModel? walletById(String? id) {
    if (id == null) return null;
    return wallets.where((w) => w.id == id).firstOrNull;
  }

  int get activeTotalBalance => activeScopeWallets.fold(
        0,
        (sum, w) => sum + walletCurrentBalance(w.id),
      );

  bool _isInSelectedMonth(DateTime d) =>
      d.year == selectedMonth.year && d.month == selectedMonth.month;

  List<TransactionModel> get monthlyScopeTransactions {
    final ids = visibleOwnerIds;
    final list = transactions.where((t) {
      if (t.isDeleted) return false;
      if (!ids.contains(t.userId)) return false;
      return _isInSelectedMonth(t.txDate);
    }).toList();
    list.sort((a, b) => b.txDate.compareTo(a.txDate));
    return list;
  }

  List<TransactionModel> get filteredMonthlyTransactions {
    final q = filter.query.trim().toLowerCase();
    return monthlyScopeTransactions.where((t) {
      if (filter.walletId != null &&
          t.walletId != filter.walletId &&
          t.toWalletId != filter.walletId) {
        return false;
      }
      if (filter.categoryId != null && t.categoryId != filter.categoryId) {
        return false;
      }
      if (filter.memberUserId != null && t.userId != filter.memberUserId) {
        return false;
      }
      if (q.isNotEmpty) {
        final catName = (categoryById(t.categoryId)?.name ?? '').toLowerCase();
        final wName = (walletById(t.walletId)?.name ?? '').toLowerCase();
        final mName = memberName(t.userId).toLowerCase();
        final noteLower = t.note.toLowerCase();
        if (!noteLower.contains(q) &&
            !catName.contains(q) &&
            !wName.contains(q) &&
            !mName.contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  int get monthlyIncome => monthlyScopeTransactions
      .where((t) => t.txType == TxType.income)
      .fold(0, (sum, t) => sum + t.amount);

  int get monthlyExpense => monthlyScopeTransactions
      .where((t) => t.txType == TxType.expense)
      .fold(0, (sum, t) => sum + t.amount);

  int get activeMonthlyBudget {
    if (scopeMode == ScopeMode.combined && activeFamilyGroup != null) {
      return activeFamilyGroup!.monthlyGroupBudget;
    }
    return currentUser?.monthlyPersonalBudget ?? 3500000;
  }

  List<DebtModel> get activeScopeDebts {
    final ids = visibleOwnerIds;
    final list =
        debts.where((d) => !d.isDeleted && ids.contains(d.userId)).toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  }

  List<MemberSummary> get familyMemberSummaries {
    final ids = visibleOwnerIds.toList();
    return ids.map((uid) {
      final prof = profileById(uid) ??
          UserProfile(
            id: uid,
            displayName: memberName(uid),
            email: '',
            avatarPastelHex: '#FFDCC8',
            monthlyPersonalBudget: 3500000,
            updatedAt: DateTime.now(),
          );
      final userWallets =
          wallets.where((w) => !w.isDeleted && w.userId == uid);
      final bal = userWallets.fold(
        0,
        (s, w) => s + walletCurrentBalance(w.id),
      );
      final userMonthTxs = transactions.where(
        (t) => !t.isDeleted && t.userId == uid && _isInSelectedMonth(t.txDate),
      );
      final inc = userMonthTxs
          .where((t) => t.txType == TxType.income)
          .fold(0, (s, t) => s + t.amount);
      final exp = userMonthTxs
          .where((t) => t.txType == TxType.expense)
          .fold(0, (s, t) => s + t.amount);

      return MemberSummary(
        profile: prof,
        badgeHex: memberBadgeHex(uid),
        totalBalance: bal,
        monthlyIncome: inc,
        monthlyExpense: exp,
      );
    }).toList();
  }

  List<CategoryStatItem> categoryStats(TxType kind) {
    final targetTxs =
        monthlyScopeTransactions.where((t) => t.txType == kind).toList();
    final total = targetTxs.fold<int>(0, (s, t) => s + t.amount);
    if (total <= 0) return [];

    final grouped = <String, int>{};
    final catLookup = <String, CategoryModel>{};

    for (final tx in targetTxs) {
      final cat = categoryById(tx.categoryId) ??
          CategoryModel(
            id: 'other',
            userId: tx.userId,
            name: 'Lainnya',
            kind: kind == TxType.income ? 'income' : 'expense',
            iconKey: 'shapes',
            colorHex: '#FFE8EA',
            updatedAt: DateTime.now(),
          );
      // Gabungkan kategori dengan nama yang sama antar anggota keluarga
      final groupKey = cat.name.trim().toLowerCase();
      grouped[groupKey] = (grouped[groupKey] ?? 0) + tx.amount;
      catLookup.putIfAbsent(groupKey, () => cat);
    }

    final items = grouped.entries.map((e) {
      final cat = catLookup[e.key]!;
      return CategoryStatItem(
        category: cat,
        amount: e.value,
        percentage: (e.value / total) * 100,
      );
    }).toList();

    items.sort((a, b) => b.amount.compareTo(a.amount));
    return items;
  }
}

class AppController extends StateNotifier<AppState> {
  final LocalStoreEngine _store;
  late final SupabaseSyncService _syncService;

  static const _prefThemeKey = 'sakukita_theme_mode';
  static const _prefCurrentUserIdKey = 'sakukita_current_user_id';

  AppController(this._store)
      : super(
          AppState(
            selectedMonth:
                DateTime(DateTime.now().year, DateTime.now().month, 1),
          ),
        ) {
    _syncService = SupabaseSyncService(_store);
  }

  Future<void> initialize() async {
    await _store.init();
    final cloudReady = await SupabaseConfig.tryInitialize();
    final prefs = await SharedPreferences.getInstance();

    final savedTheme = prefs.getString(_prefThemeKey);
    final themeMode = savedTheme == 'dark'
        ? ThemeMode.dark
        : savedTheme == 'system'
            ? ThemeMode.system
            : ThemeMode.light;

    await _reloadFromStore(
      themeMode: themeMode,
      cloudReady: cloudReady,
      savedUserId: prefs.getString(_prefCurrentUserIdKey),
    );

    if (cloudReady) {
      _syncService.startAutoSync(() => _reloadFromStore());
      if (Supabase.instance.client.auth.currentUser != null) {
        await triggerSync();
      }
    }
  }

  Future<void> _reloadFromStore({
    ThemeMode? themeMode,
    bool? cloudReady,
    String? savedUserId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final profiles = (await _store.getAllRows('profiles'))
        .map(UserProfile.fromJson)
        .toList();
    final groups = (await _store.getAllRows('family_groups'))
        .map(FamilyGroup.fromJson)
        .toList();
    final members = (await _store.getAllRows('family_members'))
        .map(FamilyMember.fromJson)
        .where((m) => m.syncStatus != 'pending_delete')
        .toList();
    final wallets = (await _store.getAllRows('wallets'))
        .map(WalletModel.fromJson)
        .toList();
    final categories = (await _store.getAllRows('categories'))
        .map(CategoryModel.fromJson)
        .toList();
    final debts =
        (await _store.getAllRows('debts')).map(DebtModel.fromJson).toList();
    final transactions = (await _store.getAllRows('transactions'))
        .map(TransactionModel.fromJson)
        .toList();

    String? targetUid = savedUserId ?? prefs.getString(_prefCurrentUserIdKey);
    if (SupabaseConfig.isConnected) {
      final sbUser = Supabase.instance.client.auth.currentUser;
      if (sbUser != null) targetUid = sbUser.id;
    }

    final activeUser = targetUid != null
        ? profiles.where((p) => p.id == targetUid).firstOrNull
        : null;

    final pendingCount = [
      ...wallets.where((w) => w.syncStatus != 'synced'),
      ...categories.where((c) => c.syncStatus != 'synced'),
      ...debts.where((d) => d.syncStatus != 'synced'),
      ...transactions.where((t) => t.syncStatus != 'synced'),
    ].length;

    state = state.copyWith(
      initialized: true,
      themeMode: themeMode ?? state.themeMode,
      storageLabel: _store.engineLabel,
      isCloudConnected: cloudReady ?? SupabaseConfig.isConnected,
      pendingSyncCount: pendingCount,
      currentUser: activeUser,
      clearCurrentUser: activeUser == null,
      profiles: profiles,
      familyGroups: groups,
      familyMembers: members,
      wallets: wallets,
      categories: categories,
      debts: debts,
      transactions: transactions,
    );
  }

  void _assertOwner(String recordOwnerId) {
    if (state.currentUser?.id != recordOwnerId) {
      throw StateError(
        'Hanya pemilik asli catatan yang dapat mengubah atau menghapus item ini.',
      );
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    final str = mode == ThemeMode.dark
        ? 'dark'
        : mode == ThemeMode.system
            ? 'system'
            : 'light';
    await prefs.setString(_prefThemeKey, str);
    state = state.copyWith(themeMode: mode);
  }

  void toggleQuickTheme() {
    final next =
        state.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    setThemeMode(next);
  }

  void setScopeMode(ScopeMode mode) {
    state = state.copyWith(
      scopeMode: mode,
      filter: state.filter.copyWith(clearMember: true),
    );
  }

  void changeMonth(int deltaMonths) {
    final next = DateTime(
      state.selectedMonth.year,
      state.selectedMonth.month + deltaMonths,
      1,
    );
    state = state.copyWith(selectedMonth: next);
  }

  void updateFilter(TransactionFilter nextFilter) {
    state = state.copyWith(filter: nextFilter);
  }

  void resetFilter() {
    state = state.copyWith(filter: const TransactionFilter());
  }

  // =========================================================================
  // AUTHENTICATION (Supabase Cloud + Offline-First Local Onboarding)
  // =========================================================================
  Future<void> signInOrRegister({
    required String email,
    required String password,
    required String displayName,
    required bool isRegister,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanName = displayName.trim().isEmpty
        ? cleanEmail.split('@').first
        : displayName.trim();

    String userId;

    if (SupabaseConfig.isConnected) {
      final auth = Supabase.instance.client.auth;
      if (isRegister) {
        final res = await auth.signUp(
          email: cleanEmail,
          password: password,
          data: {'display_name': cleanName},
        );
        userId = res.user?.id ?? _uuid.v4();
      } else {
        final res = await auth.signInWithPassword(
          email: cleanEmail,
          password: password,
        );
        userId = res.user!.id;
      }
    } else {
      // Mode Offline-First Lokal (tetap membuat akun profil unik per email)
      final existing = state.profiles
          .where((p) => p.email.toLowerCase() == cleanEmail)
          .firstOrNull;
      userId = existing?.id ?? _uuid.v4();
    }

    await _ensureUserInitialized(
      userId: userId,
      email: cleanEmail,
      displayName: cleanName,
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefCurrentUserIdKey, userId);

    await _reloadFromStore(savedUserId: userId);
    if (SupabaseConfig.isConnected) {
      _syncService.startAutoSync(() => _reloadFromStore());
      await triggerSync();
    }
  }

  Future<void> signInWithGoogle() async {
    if (!SupabaseConfig.isConnected) {
      throw StateError(
        'Hubungkan URL & Anon Key Supabase terlebih dahulu untuk Login Google OAuth.',
      );
    }
    await Supabase.instance.client.auth.signInWithOAuth(OAuthProvider.google);
  }

  Future<void> switchLocalAccount(String userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefCurrentUserIdKey, userId);
    await _reloadFromStore(savedUserId: userId);
  }

  Future<void> signOut() async {
    if (SupabaseConfig.isConnected) {
      try {
        await Supabase.instance.client.auth.signOut();
      } catch (_) {}
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefCurrentUserIdKey);
    state = state.copyWith(
      clearCurrentUser: true,
      scopeMode: ScopeMode.personal,
      filter: const TransactionFilter(),
    );
  }

  Future<void> _ensureUserInitialized({
    required String userId,
    required String email,
    required String displayName,
    String? badgeHexOverride,
  }) async {
    final now = DateTime.now();
    final existingProfile =
        (await _store.getAllRows('profiles')).map(UserProfile.fromJson).where((p) => p.id == userId).firstOrNull;

    if (existingProfile == null) {
      final colorIdx =
          (await _store.getAllRows('profiles')).length %
              PastelPalette.memberHexKeys.length;
      final profile = UserProfile(
        id: userId,
        displayName: displayName,
        email: email,
        avatarPastelHex:
            badgeHexOverride ?? PastelPalette.memberHexKeys[colorIdx],
        monthlyPersonalBudget: 3500000,
        updatedAt: now,
        syncStatus: 'pending_upsert',
      );
      await _store.upsertRow('profiles', profile.id, profile.toJson());
    }

    // Buat 1 Dompet Default ("Tunai") jika belum punya dompet
    final userWallets = (await _store.getAllRows('wallets'))
        .map(WalletModel.fromJson)
        .where((w) => w.userId == userId && !w.isDeleted)
        .toList();

    if (userWallets.isEmpty) {
      final defaultWallet = WalletModel(
        id: _uuid.v4(),
        userId: userId,
        name: 'Tunai',
        walletType: 'Tunai',
        initialBalance: 0,
        colorHex: '#A8E6CF',
        iconKey: 'banknote',
        isDefault: true,
        updatedAt: now,
        syncStatus: 'pending_upsert',
      );
      await _store.upsertRow('wallets', defaultWallet.id, defaultWallet.toJson());
    }

    // Buat Kategori Bawaan Berikon Vektor Lucide jika belum ada
    final userCats = (await _store.getAllRows('categories'))
        .map(CategoryModel.fromJson)
        .where((c) => c.userId == userId && !c.isDeleted)
        .toList();

    if (userCats.isEmpty) {
      final defaults = <(String, String, String, String)>[
        ('Makan & Minum', 'expense', 'utensils', '#FFE8EA'),
        ('Belanja Harian', 'expense', 'shoppingBag', '#FFDCC8'),
        ('Transportasi', 'expense', 'car', '#D0EBFF'),
        ('Tagihan & Listrik', 'expense', 'zap', '#FFF3D6'),
        ('Hiburan', 'expense', 'film', '#E9D8FD'),
        ('Kesehatan', 'expense', 'heartPulse', '#FFE8EA'),
        ('Gaji Utama', 'income', 'briefcase', '#A8E6CF'),
        ('Bonus & Usaha', 'income', 'handCoins', '#DCF5D6'),
        ('Hadiah', 'income', 'gift', '#E4DFFC'),
      ];
      for (final item in defaults) {
        final cat = CategoryModel(
          id: _uuid.v4(),
          userId: userId,
          name: item.$1,
          kind: item.$2,
          iconKey: item.$3,
          colorHex: item.$4,
          updatedAt: now,
          syncStatus: 'pending_upsert',
        );
        await _store.upsertRow('categories', cat.id, cat.toJson());
      }
    }
  }

  // =========================================================================
  // TRANSACTIONS (Pemasukan, Pengeluaran, Transfer — Input 3 Detik)
  // =========================================================================
  Future<void> addTransaction({
    required TxType txType,
    required int amount,
    required String walletId,
    String? toWalletId,
    String? categoryId,
    String note = '',
    DateTime? txDate,
  }) async {
    final user = state.currentUser;
    if (user == null || amount <= 0) return;

    final now = DateTime.now();
    final tx = TransactionModel(
      id: _uuid.v4(),
      userId: user.id,
      walletId: walletId,
      toWalletId: txType == TxType.transfer ? toWalletId : null,
      categoryId: txType == TxType.transfer ? null : categoryId,
      txType: txType,
      amount: amount,
      note: note.trim(),
      txDate: txDate ?? now,
      updatedAt: now,
      syncStatus: 'pending_upsert',
    );
    await _store.upsertRow('transactions', tx.id, tx.toJson());
    await _reloadFromStore();
    await triggerSync();
  }

  Future<void> updateTransaction(TransactionModel updated) async {
    _assertOwner(updated.userId);
    final row = updated.copyWith(
      updatedAt: DateTime.now(),
      syncStatus: 'pending_upsert',
    );
    await _store.upsertRow('transactions', row.id, row.toJson());
    await _reloadFromStore();
    await triggerSync();
  }

  Future<void> deleteTransaction(TransactionModel tx) async {
    _assertOwner(tx.userId);
    final deleted = tx.copyWith(
      isDeleted: true,
      updatedAt: DateTime.now(),
      syncStatus: 'pending_upsert',
    );
    await _store.upsertRow('transactions', deleted.id, deleted.toJson());
    await _reloadFromStore();
    await triggerSync();
  }

  // =========================================================================
  // WALLETS (Multi-Dompet Simpel)
  // =========================================================================
  Future<void> saveWallet({
    String? existingId,
    required String name,
    required String walletType,
    required int initialBalance,
    required String colorHex,
    required String iconKey,
    bool makeDefault = false,
  }) async {
    final user = state.currentUser;
    if (user == null) return;
    final now = DateTime.now();

    if (makeDefault) {
      for (final w in state.ownWallets.where((w) => w.isDefault)) {
        final unset = w.copyWith(
          isDefault: false,
          updatedAt: now,
          syncStatus: 'pending_upsert',
        );
        await _store.upsertRow('wallets', unset.id, unset.toJson());
      }
    }

    if (existingId != null) {
      final existing = state.walletById(existingId);
      if (existing == null) return;
      _assertOwner(existing.userId);
      final updated = existing.copyWith(
        name: name.trim(),
        walletType: walletType,
        initialBalance: initialBalance,
        colorHex: colorHex,
        iconKey: iconKey,
        isDefault: makeDefault ? true : existing.isDefault,
        updatedAt: now,
        syncStatus: 'pending_upsert',
      );
      await _store.upsertRow('wallets', updated.id, updated.toJson());
    } else {
      final wallet = WalletModel(
        id: _uuid.v4(),
        userId: user.id,
        name: name.trim(),
        walletType: walletType,
        initialBalance: initialBalance,
        colorHex: colorHex,
        iconKey: iconKey,
        isDefault: makeDefault || state.ownWallets.isEmpty,
        updatedAt: now,
        syncStatus: 'pending_upsert',
      );
      await _store.upsertRow('wallets', wallet.id, wallet.toJson());
    }

    await _reloadFromStore();
    await triggerSync();
  }

  Future<void> deleteWallet(WalletModel wallet) async {
    _assertOwner(wallet.userId);
    if (state.ownWallets.length <= 1) {
      throw StateError('Minimal harus ada 1 dompet aktif.');
    }
    final deleted = wallet.copyWith(
      isDeleted: true,
      updatedAt: DateTime.now(),
      syncStatus: 'pending_upsert',
    );
    await _store.upsertRow('wallets', deleted.id, deleted.toJson());
    await _reloadFromStore();
    await triggerSync();
  }

  // =========================================================================
  // CUSTOM CATEGORIES (Ikon Vektor + Warna Pastel)
  // =========================================================================
  Future<CategoryModel?> saveCategory({
    String? existingId,
    required String name,
    required String kind,
    required String iconKey,
    required String colorHex,
  }) async {
    final user = state.currentUser;
    if (user == null) return null;
    final now = DateTime.now();

    CategoryModel result;
    if (existingId != null) {
      final existing = state.categoryById(existingId);
      if (existing == null) return null;
      _assertOwner(existing.userId);
      result = existing.copyWith(
        name: name.trim(),
        kind: kind,
        iconKey: iconKey,
        colorHex: colorHex,
        updatedAt: now,
        syncStatus: 'pending_upsert',
      );
    } else {
      result = CategoryModel(
        id: _uuid.v4(),
        userId: user.id,
        name: name.trim(),
        kind: kind,
        iconKey: iconKey,
        colorHex: colorHex,
        updatedAt: now,
        syncStatus: 'pending_upsert',
      );
    }

    await _store.upsertRow('categories', result.id, result.toJson());
    await _reloadFromStore();
    await triggerSync();
    return result;
  }

  Future<void> deleteCategory(CategoryModel cat) async {
    _assertOwner(cat.userId);
    final deleted = cat.copyWith(
      isDeleted: true,
      updatedAt: DateTime.now(),
      syncStatus: 'pending_upsert',
    );
    await _store.upsertRow('categories', deleted.id, deleted.toJson());
    await _reloadFromStore();
    await triggerSync();
  }

  // =========================================================================
  // DEBTS & RECEIVABLES (Utang & Piutang + Opsional Sesuaikan Saldo Dompet)
  // =========================================================================
  Future<void> addDebt({
    required DebtKind kind,
    required String personName,
    required int totalAmount,
    required bool adjustWallet,
    String? walletId,
    String note = '',
    DateTime? dueDate,
  }) async {
    final user = state.currentUser;
    if (user == null || totalAmount <= 0) return;
    final now = DateTime.now();
    final debtId = _uuid.v4();

    final debt = DebtModel(
      id: debtId,
      userId: user.id,
      kind: kind,
      personName: personName.trim(),
      note: note.trim(),
      totalAmount: totalAmount,
      paidAmount: 0,
      adjustWallet: adjustWallet,
      walletId: adjustWallet ? walletId : null,
      dueDate: dueDate,
      status: 'open',
      createdAt: now,
      updatedAt: now,
      syncStatus: 'pending_upsert',
    );
    await _store.upsertRow('debts', debt.id, debt.toJson());

    // Jika saklar "Sesuaikan saldo dompet" aktif:
    // - Utang (kita meminjam uang) -> saldo dompet bertambah (+totalAmount)
    // - Piutang (kita meminjamkan uang) -> saldo dompet berkurang (-totalAmount)
    if (adjustWallet && walletId != null) {
      final signedDelta =
          kind == DebtKind.debt ? totalAmount : -totalAmount;
      final adjTx = TransactionModel(
        id: _uuid.v4(),
        userId: user.id,
        walletId: walletId,
        txType: TxType.debtAdjustment,
        amount: signedDelta,
        note: kind == DebtKind.debt
            ? 'Pinjaman dari ${personName.trim()}'
            : 'Piutang ke ${personName.trim()}',
        txDate: now,
        relatedDebtId: debtId,
        updatedAt: now,
        syncStatus: 'pending_upsert',
      );
      await _store.upsertRow('transactions', adjTx.id, adjTx.toJson());
    }

    await _reloadFromStore();
    await triggerSync();
  }

  Future<void> recordDebtPayment({
    required DebtModel debt,
    required int paymentAmount,
    String? walletId,
  }) async {
    _assertOwner(debt.userId);
    if (paymentAmount <= 0) return;

    final now = DateTime.now();
    final cappedPay = min(paymentAmount, debt.remainingAmount);
    final nextPaid = debt.paidAmount + cappedPay;
    final updatedDebt = debt.copyWith(
      paidAmount: nextPaid,
      status: nextPaid >= debt.totalAmount ? 'paid' : 'open',
      updatedAt: now,
      syncStatus: 'pending_upsert',
    );
    await _store.upsertRow('debts', updatedDebt.id, updatedDebt.toJson());

    final targetWallet = walletId ?? debt.walletId;
    if (debt.adjustWallet && targetWallet != null && cappedPay > 0) {
      // Pelunasan Utang -> uang keluar (-cappedPay)
      // Pelunasan Piutang -> uang masuk kembali (+cappedPay)
      final signedDelta =
          debt.kind == DebtKind.debt ? -cappedPay : cappedPay;
      final adjTx = TransactionModel(
        id: _uuid.v4(),
        userId: debt.userId,
        walletId: targetWallet,
        txType: TxType.debtAdjustment,
        amount: signedDelta,
        note: debt.kind == DebtKind.debt
            ? 'Bayar utang: ${debt.personName}'
            : 'Terima piutang: ${debt.personName}',
        txDate: now,
        relatedDebtId: debt.id,
        updatedAt: now,
        syncStatus: 'pending_upsert',
      );
      await _store.upsertRow('transactions', adjTx.id, adjTx.toJson());
    }

    await _reloadFromStore();
    await triggerSync();
  }

  Future<void> deleteDebt(DebtModel debt) async {
    _assertOwner(debt.userId);
    final deleted = debt.copyWith(
      isDeleted: true,
      updatedAt: DateTime.now(),
      syncStatus: 'pending_upsert',
    );
    await _store.upsertRow('debts', deleted.id, deleted.toJson());
    await _reloadFromStore();
    await triggerSync();
  }

  // =========================================================================
  // BUDGETS & FAMILY GROUP (Kode Undangan 6-Digit / QR)
  // =========================================================================
  Future<void> updateBudget({
    required int amount,
    required bool forGroup,
  }) async {
    final user = state.currentUser;
    if (user == null || amount <= 0) return;
    final now = DateTime.now();

    if (forGroup && state.activeFamilyGroup != null) {
      final grp = state.activeFamilyGroup!.copyWith(
        monthlyGroupBudget: amount,
        updatedAt: now,
        syncStatus: 'pending_upsert',
      );
      await _store.upsertRow('family_groups', grp.id, grp.toJson());
    } else {
      final updatedUser = user.copyWith(
        monthlyPersonalBudget: amount,
        updatedAt: now,
        syncStatus: 'pending_upsert',
      );
      await _store.upsertRow('profiles', updatedUser.id, updatedUser.toJson());
    }

    await _reloadFromStore();
    await triggerSync();
  }

  String _generateInviteCode6() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    return List.generate(6, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  Future<FamilyGroup?> createFamilyGroup(String groupName) async {
    final user = state.currentUser;
    if (user == null) return null;
    final now = DateTime.now();

    final group = FamilyGroup(
      id: _uuid.v4(),
      name: groupName.trim().isEmpty ? 'Keluarga Kita' : groupName.trim(),
      inviteCode6: _generateInviteCode6(),
      createdBy: user.id,
      monthlyGroupBudget: 7500000,
      updatedAt: now,
      syncStatus: 'pending_upsert',
    );
    final member = FamilyMember(
      groupId: group.id,
      userId: user.id,
      badgeColor: PastelPalette.memberHexKeys.first,
      joinedAt: now,
      syncStatus: 'pending_upsert',
    );

    await _store.upsertRow('family_groups', group.id, group.toJson());
    await _store.upsertRow(
      'family_members',
      '${group.id}_${user.id}',
      member.toJson(),
    );

    await _reloadFromStore();
    state = state.copyWith(scopeMode: ScopeMode.combined);
    await triggerSync();
    return group;
  }

  Future<void> joinFamilyGroupByCode(String rawCode) async {
    final user = state.currentUser;
    if (user == null) return;
    final code = rawCode.trim().toUpperCase().replaceAll('-', '');

    FamilyGroup? targetGroup = state.familyGroups
        .where((g) => g.inviteCode6.toUpperCase() == code)
        .firstOrNull;

    if (targetGroup == null && SupabaseConfig.isConnected) {
      final rows = await Supabase.instance.client
          .from('family_groups')
          .select()
          .eq('invite_code_6', code);
      if (rows.isNotEmpty) {
        targetGroup = FamilyGroup.fromJson(rows.first);
        await _store.upsertRow(
          'family_groups',
          targetGroup.id,
          targetGroup.toJson(),
        );
      }
    }

    if (targetGroup == null) {
      throw StateError('Kode undangan "$code" tidak ditemukan.');
    }

    final existingMembers = state.familyMembers
        .where((m) => m.groupId == targetGroup!.id)
        .length;
    final color = PastelPalette
        .memberHexKeys[existingMembers % PastelPalette.memberHexKeys.length];

    final member = FamilyMember(
      groupId: targetGroup.id,
      userId: user.id,
      badgeColor: color,
      joinedAt: DateTime.now(),
      syncStatus: 'pending_upsert',
    );
    await _store.upsertRow(
      'family_members',
      '${targetGroup.id}_${user.id}',
      member.toJson(),
    );

    await _reloadFromStore();
    state = state.copyWith(scopeMode: ScopeMode.combined);
    await triggerSync();
  }

  Future<void> leaveFamilyGroup() async {
    final user = state.currentUser;
    final group = state.activeFamilyGroup;
    if (user == null || group == null) return;

    final key = '${group.id}_${user.id}';
    if (SupabaseConfig.isConnected) {
      final pendingDel = FamilyMember(
        groupId: group.id,
        userId: user.id,
        badgeColor: '#FFDCC8',
        joinedAt: DateTime.now(),
        syncStatus: 'pending_delete',
      );
      await _store.upsertRow('family_members', key, pendingDel.toJson());
    } else {
      await _store.deleteRow('family_members', key);
    }

    state = state.copyWith(scopeMode: ScopeMode.personal);
    await _reloadFromStore();
    await triggerSync();
  }

  /// Menambahkan akun pasangan contoh di perangkat lokal untuk mencoba fitur
  /// [Pribadi | Gabungan] & kunci Hanya-Lihat secara instan walau sedang offline.
  Future<void> addDemoPartnerMember(String partnerName) async {
    final user = state.currentUser;
    if (user == null) return;

    FamilyGroup group =
        state.activeFamilyGroup ?? (await createFamilyGroup('Keluarga Kita'))!;

    final partnerId = _uuid.v4();
    final cleanPartner =
        partnerName.trim().isEmpty ? 'Pasangan' : partnerName.trim();

    await _ensureUserInitialized(
      userId: partnerId,
      email: '${cleanPartner.toLowerCase().replaceAll(' ', '')}@keluarga.id',
      displayName: cleanPartner,
      badgeHexOverride: '#D0EBFF',
    );

    final member = FamilyMember(
      groupId: group.id,
      userId: partnerId,
      badgeColor: '#D0EBFF',
      joinedAt: DateTime.now(),
      syncStatus: 'synced',
    );
    await _store.upsertRow(
      'family_members',
      '${group.id}_$partnerId',
      member.toJson(),
    );

    final partnerWallets = (await _store.getAllRows('wallets'))
        .map(WalletModel.fromJson)
        .where((w) => w.userId == partnerId)
        .toList();
    final partnerCats = (await _store.getAllRows('categories'))
        .map(CategoryModel.fromJson)
        .where((c) => c.userId == partnerId)
        .toList();

    if (partnerWallets.isNotEmpty && partnerCats.isNotEmpty) {
      final pw = partnerWallets.first.copyWith(
        name: 'Mandiri $cleanPartner',
        walletType: 'Bank',
        initialBalance: 1200000,
      );
      await _store.upsertRow('wallets', pw.id, pw.toJson());

      final incCat = partnerCats.where((c) => c.kind == 'income').firstOrNull;
      final expCat = partnerCats.where((c) => c.kind == 'expense').firstOrNull;
      final now = DateTime.now();

      if (incCat != null) {
        final t1 = TransactionModel(
          id: _uuid.v4(),
          userId: partnerId,
          walletId: pw.id,
          categoryId: incCat.id,
          txType: TxType.income,
          amount: 4500000,
          note: 'Gaji Bulanan $cleanPartner',
          txDate: now.subtract(const Duration(hours: 5)),
          updatedAt: now,
        );
        await _store.upsertRow('transactions', t1.id, t1.toJson());
      }
      if (expCat != null) {
        final t2 = TransactionModel(
          id: _uuid.v4(),
          userId: partnerId,
          walletId: pw.id,
          categoryId: expCat.id,
          txType: TxType.expense,
          amount: 165000,
          note: 'Belanja Dapur & Buah',
          txDate: now.subtract(const Duration(hours: 1)),
          updatedAt: now,
        );
        await _store.upsertRow('transactions', t2.id, t2.toJson());
      }
    }

    await _reloadFromStore();
    state = state.copyWith(scopeMode: ScopeMode.combined);
  }

  Future<bool> configureSupabase({
    required String url,
    required String anonKey,
  }) async {
    final ok = await SupabaseConfig.saveCustomCredentials(url, anonKey);
    await _reloadFromStore(cloudReady: ok);
    if (ok) {
      _syncService.startAutoSync(() => _reloadFromStore());
      await triggerSync();
    }
    return ok;
  }

  Future<void> triggerSync() async {
    if (!SupabaseConfig.isConnected) return;
    final ok = await _syncService.syncAll();
    if (ok) {
      await _reloadFromStore();
    }
  }

  @override
  void dispose() {
    _syncService.dispose();
    super.dispose();
  }
}

final localStoreEngineProvider = Provider<LocalStoreEngine>((ref) {
  return LocalStoreEngine.create();
});

final appControllerProvider =
    StateNotifierProvider<AppController, AppState>((ref) {
  final engine = ref.watch(localStoreEngineProvider);
  final controller = AppController(engine);
  controller.initialize();
  return controller;
});
