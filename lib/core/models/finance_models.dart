enum ScopeMode { personal, combined }

enum TxType { expense, income, transfer, debtAdjustment }

extension TxTypeX on TxType {
  String get dbValue {
    switch (this) {
      case TxType.expense:
        return 'expense';
      case TxType.income:
        return 'income';
      case TxType.transfer:
        return 'transfer';
      case TxType.debtAdjustment:
        return 'debt_adjustment';
    }
  }

  static TxType fromDb(String raw) {
    switch (raw) {
      case 'income':
        return TxType.income;
      case 'transfer':
        return TxType.transfer;
      case 'debt_adjustment':
        return TxType.debtAdjustment;
      case 'expense':
      default:
        return TxType.expense;
    }
  }
}

enum DebtKind { debt, receivable }

extension DebtKindX on DebtKind {
  String get dbValue => this == DebtKind.debt ? 'debt' : 'receivable';

  static DebtKind fromDb(String raw) =>
      raw == 'debt' ? DebtKind.debt : DebtKind.receivable;
}

class UserProfile {
  final String id;
  final String displayName;
  final String email;
  final String avatarPastelHex;
  final int monthlyPersonalBudget;
  final DateTime updatedAt;
  final String syncStatus;

  const UserProfile({
    required this.id,
    required this.displayName,
    required this.email,
    required this.avatarPastelHex,
    required this.monthlyPersonalBudget,
    required this.updatedAt,
    this.syncStatus = 'synced',
  });

  UserProfile copyWith({
    String? displayName,
    String? email,
    String? avatarPastelHex,
    int? monthlyPersonalBudget,
    DateTime? updatedAt,
    String? syncStatus,
  }) {
    return UserProfile(
      id: id,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      avatarPastelHex: avatarPastelHex ?? this.avatarPastelHex,
      monthlyPersonalBudget:
          monthlyPersonalBudget ?? this.monthlyPersonalBudget,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'display_name': displayName,
        'email': email,
        'avatar_pastel_hex': avatarPastelHex,
        'monthly_personal_budget': monthlyPersonalBudget,
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'sync_status': syncStatus,
      };

  Map<String, dynamic> toSupabaseMap() => {
        'id': id,
        'display_name': displayName,
        'email': email,
        'avatar_pastel_hex': avatarPastelHex,
        'monthly_personal_budget': monthlyPersonalBudget,
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory UserProfile.fromJson(Map<String, dynamic> map) => UserProfile(
        id: map['id'] as String,
        displayName: (map['display_name'] as String?) ?? 'Pengguna',
        email: (map['email'] as String?) ?? '',
        avatarPastelHex: (map['avatar_pastel_hex'] as String?) ?? '#FFDCC8',
        monthlyPersonalBudget:
            (map['monthly_personal_budget'] as num?)?.toInt() ?? 3500000,
        updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
            DateTime.now(),
        syncStatus: (map['sync_status'] as String?) ?? 'synced',
      );
}

class FamilyGroup {
  final String id;
  final String name;
  final String inviteCode6;
  final String createdBy;
  final int monthlyGroupBudget;
  final DateTime updatedAt;
  final String syncStatus;

  const FamilyGroup({
    required this.id,
    required this.name,
    required this.inviteCode6,
    required this.createdBy,
    required this.monthlyGroupBudget,
    required this.updatedAt,
    this.syncStatus = 'synced',
  });

  FamilyGroup copyWith({
    String? name,
    int? monthlyGroupBudget,
    DateTime? updatedAt,
    String? syncStatus,
  }) {
    return FamilyGroup(
      id: id,
      name: name ?? this.name,
      inviteCode6: inviteCode6,
      createdBy: createdBy,
      monthlyGroupBudget: monthlyGroupBudget ?? this.monthlyGroupBudget,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'invite_code_6': inviteCode6,
        'created_by': createdBy,
        'monthly_group_budget': monthlyGroupBudget,
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'sync_status': syncStatus,
      };

  Map<String, dynamic> toSupabaseMap() => {
        'id': id,
        'name': name,
        'invite_code_6': inviteCode6,
        'created_by': createdBy,
        'monthly_group_budget': monthlyGroupBudget,
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory FamilyGroup.fromJson(Map<String, dynamic> map) => FamilyGroup(
        id: map['id'] as String,
        name: (map['name'] as String?) ?? 'Keluarga Kita',
        inviteCode6: (map['invite_code_6'] as String?) ?? 'SK0000',
        createdBy: (map['created_by'] as String?) ?? '',
        monthlyGroupBudget:
            (map['monthly_group_budget'] as num?)?.toInt() ?? 7500000,
        updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
            DateTime.now(),
        syncStatus: (map['sync_status'] as String?) ?? 'synced',
      );
}

class FamilyMember {
  final String groupId;
  final String userId;
  final String badgeColor;
  final DateTime joinedAt;
  final String syncStatus;

  const FamilyMember({
    required this.groupId,
    required this.userId,
    required this.badgeColor,
    required this.joinedAt,
    this.syncStatus = 'synced',
  });

  Map<String, dynamic> toJson() => {
        'group_id': groupId,
        'user_id': userId,
        'badge_color': badgeColor,
        'joined_at': joinedAt.toUtc().toIso8601String(),
        'sync_status': syncStatus,
      };

  Map<String, dynamic> toSupabaseMap() => {
        'group_id': groupId,
        'user_id': userId,
        'badge_color': badgeColor,
        'joined_at': joinedAt.toUtc().toIso8601String(),
      };

  factory FamilyMember.fromJson(Map<String, dynamic> map) => FamilyMember(
        groupId: map['group_id'] as String,
        userId: map['user_id'] as String,
        badgeColor: (map['badge_color'] as String?) ?? '#FFDCC8',
        joinedAt: DateTime.tryParse((map['joined_at'] as String?) ?? '') ??
            DateTime.now(),
        syncStatus: (map['sync_status'] as String?) ?? 'synced',
      );
}

class WalletModel {
  final String id;
  final String userId;
  final String name;
  final String walletType; // Tunai | Bank | E-Wallet
  final int initialBalance;
  final String colorHex;
  final String iconKey;
  final bool isDefault;
  final bool isDeleted;
  final DateTime updatedAt;
  final String syncStatus;

  const WalletModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.walletType,
    required this.initialBalance,
    required this.colorHex,
    required this.iconKey,
    required this.isDefault,
    this.isDeleted = false,
    required this.updatedAt,
    this.syncStatus = 'synced',
  });

  WalletModel copyWith({
    String? name,
    String? walletType,
    int? initialBalance,
    String? colorHex,
    String? iconKey,
    bool? isDefault,
    bool? isDeleted,
    DateTime? updatedAt,
    String? syncStatus,
  }) {
    return WalletModel(
      id: id,
      userId: userId,
      name: name ?? this.name,
      walletType: walletType ?? this.walletType,
      initialBalance: initialBalance ?? this.initialBalance,
      colorHex: colorHex ?? this.colorHex,
      iconKey: iconKey ?? this.iconKey,
      isDefault: isDefault ?? this.isDefault,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'wallet_type': walletType,
        'initial_balance': initialBalance,
        'color_hex': colorHex,
        'icon_key': iconKey,
        'is_default': isDefault,
        'is_deleted': isDeleted,
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'sync_status': syncStatus,
      };

  Map<String, dynamic> toSupabaseMap() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'wallet_type': walletType,
        'initial_balance': initialBalance,
        'color_hex': colorHex,
        'icon_key': iconKey,
        'is_default': isDefault,
        'is_deleted': isDeleted,
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory WalletModel.fromJson(Map<String, dynamic> map) => WalletModel(
        id: map['id'] as String,
        userId: map['user_id'] as String,
        name: (map['name'] as String?) ?? 'Tunai',
        walletType: (map['wallet_type'] as String?) ?? 'Tunai',
        initialBalance: (map['initial_balance'] as num?)?.toInt() ?? 0,
        colorHex: (map['color_hex'] as String?) ?? '#A8E6CF',
        iconKey: (map['icon_key'] as String?) ?? 'wallet',
        isDefault: map['is_default'] == true || map['is_default'] == 1,
        isDeleted: map['is_deleted'] == true || map['is_deleted'] == 1,
        updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
            DateTime.now(),
        syncStatus: (map['sync_status'] as String?) ?? 'synced',
      );
}

class CategoryModel {
  final String id;
  final String userId;
  final String name;
  final String kind; // expense | income
  final String iconKey;
  final String colorHex;
  final bool isDeleted;
  final DateTime updatedAt;
  final String syncStatus;

  const CategoryModel({
    required this.id,
    required this.userId,
    required this.name,
    required this.kind,
    required this.iconKey,
    required this.colorHex,
    this.isDeleted = false,
    required this.updatedAt,
    this.syncStatus = 'synced',
  });

  CategoryModel copyWith({
    String? name,
    String? kind,
    String? iconKey,
    String? colorHex,
    bool? isDeleted,
    DateTime? updatedAt,
    String? syncStatus,
  }) {
    return CategoryModel(
      id: id,
      userId: userId,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      iconKey: iconKey ?? this.iconKey,
      colorHex: colorHex ?? this.colorHex,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'kind': kind,
        'icon_key': iconKey,
        'color_hex': colorHex,
        'is_deleted': isDeleted,
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'sync_status': syncStatus,
      };

  Map<String, dynamic> toSupabaseMap() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'kind': kind,
        'icon_key': iconKey,
        'color_hex': colorHex,
        'is_deleted': isDeleted,
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory CategoryModel.fromJson(Map<String, dynamic> map) => CategoryModel(
        id: map['id'] as String,
        userId: map['user_id'] as String,
        name: (map['name'] as String?) ?? 'Lainnya',
        kind: (map['kind'] as String?) ?? 'expense',
        iconKey: (map['icon_key'] as String?) ?? 'shapes',
        colorHex: (map['color_hex'] as String?) ?? '#FFE8EA',
        isDeleted: map['is_deleted'] == true || map['is_deleted'] == 1,
        updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
            DateTime.now(),
        syncStatus: (map['sync_status'] as String?) ?? 'synced',
      );
}

class DebtModel {
  final String id;
  final String userId;
  final DebtKind kind;
  final String personName;
  final String note;
  final int totalAmount;
  final int paidAmount;
  final bool adjustWallet;
  final String? walletId;
  final DateTime? dueDate;
  final String status; // open | paid
  final bool isDeleted;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String syncStatus;

  const DebtModel({
    required this.id,
    required this.userId,
    required this.kind,
    required this.personName,
    required this.note,
    required this.totalAmount,
    required this.paidAmount,
    required this.adjustWallet,
    this.walletId,
    this.dueDate,
    required this.status,
    this.isDeleted = false,
    required this.createdAt,
    required this.updatedAt,
    this.syncStatus = 'synced',
  });

  int get remainingAmount =>
      (totalAmount - paidAmount) < 0 ? 0 : (totalAmount - paidAmount);

  bool get isPaid => status == 'paid' || remainingAmount == 0;

  DebtModel copyWith({
    String? personName,
    String? note,
    int? totalAmount,
    int? paidAmount,
    bool? adjustWallet,
    String? walletId,
    DateTime? dueDate,
    String? status,
    bool? isDeleted,
    DateTime? updatedAt,
    String? syncStatus,
  }) {
    return DebtModel(
      id: id,
      userId: userId,
      kind: kind,
      personName: personName ?? this.personName,
      note: note ?? this.note,
      totalAmount: totalAmount ?? this.totalAmount,
      paidAmount: paidAmount ?? this.paidAmount,
      adjustWallet: adjustWallet ?? this.adjustWallet,
      walletId: walletId ?? this.walletId,
      dueDate: dueDate ?? this.dueDate,
      status: status ?? this.status,
      isDeleted: isDeleted ?? this.isDeleted,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'kind': kind.dbValue,
        'person_name': personName,
        'note': note,
        'total_amount': totalAmount,
        'paid_amount': paidAmount,
        'adjust_wallet': adjustWallet,
        'wallet_id': walletId,
        'due_date': dueDate?.toIso8601String().split('T').first,
        'status': status,
        'is_deleted': isDeleted,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'sync_status': syncStatus,
      };

  Map<String, dynamic> toSupabaseMap() => {
        'id': id,
        'user_id': userId,
        'kind': kind.dbValue,
        'person_name': personName,
        'note': note,
        'total_amount': totalAmount,
        'paid_amount': paidAmount,
        'adjust_wallet': adjustWallet,
        'wallet_id': walletId,
        'due_date': dueDate?.toIso8601String().split('T').first,
        'status': status,
        'is_deleted': isDeleted,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory DebtModel.fromJson(Map<String, dynamic> map) => DebtModel(
        id: map['id'] as String,
        userId: map['user_id'] as String,
        kind: DebtKindX.fromDb((map['kind'] as String?) ?? 'debt'),
        personName: (map['person_name'] as String?) ?? '',
        note: (map['note'] as String?) ?? '',
        totalAmount: (map['total_amount'] as num?)?.toInt() ?? 0,
        paidAmount: (map['paid_amount'] as num?)?.toInt() ?? 0,
        adjustWallet:
            map['adjust_wallet'] == true || map['adjust_wallet'] == 1,
        walletId: map['wallet_id'] as String?,
        dueDate: map['due_date'] != null
            ? DateTime.tryParse(map['due_date'] as String)
            : null,
        status: (map['status'] as String?) ?? 'open',
        isDeleted: map['is_deleted'] == true || map['is_deleted'] == 1,
        createdAt: DateTime.tryParse((map['created_at'] as String?) ?? '') ??
            DateTime.now(),
        updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
            DateTime.now(),
        syncStatus: (map['sync_status'] as String?) ?? 'synced',
      );
}

class TransactionModel {
  final String id;
  final String userId;
  final String walletId;
  final String? toWalletId;
  final String? categoryId;
  final TxType txType;
  final int amount; // signed for debtAdjustment if needed, positive for income/expense/transfer
  final String note;
  final DateTime txDate;
  final String? relatedDebtId;
  final bool isDeleted;
  final DateTime updatedAt;
  final String syncStatus;

  const TransactionModel({
    required this.id,
    required this.userId,
    required this.walletId,
    this.toWalletId,
    this.categoryId,
    required this.txType,
    required this.amount,
    required this.note,
    required this.txDate,
    this.relatedDebtId,
    this.isDeleted = false,
    required this.updatedAt,
    this.syncStatus = 'synced',
  });

  TransactionModel copyWith({
    String? walletId,
    String? toWalletId,
    String? categoryId,
    TxType? txType,
    int? amount,
    String? note,
    DateTime? txDate,
    bool? isDeleted,
    DateTime? updatedAt,
    String? syncStatus,
  }) {
    return TransactionModel(
      id: id,
      userId: userId,
      walletId: walletId ?? this.walletId,
      toWalletId: toWalletId ?? this.toWalletId,
      categoryId: categoryId ?? this.categoryId,
      txType: txType ?? this.txType,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      txDate: txDate ?? this.txDate,
      relatedDebtId: relatedDebtId,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
      syncStatus: syncStatus ?? this.syncStatus,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'wallet_id': walletId,
        'to_wallet_id': toWalletId,
        'category_id': categoryId,
        'tx_type': txType.dbValue,
        'amount': amount,
        'note': note,
        'tx_date': txDate.toUtc().toIso8601String(),
        'related_debt_id': relatedDebtId,
        'is_deleted': isDeleted,
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'sync_status': syncStatus,
      };

  Map<String, dynamic> toSupabaseMap() => {
        'id': id,
        'user_id': userId,
        'wallet_id': walletId,
        'to_wallet_id': toWalletId,
        'category_id': categoryId,
        'tx_type': txType.dbValue,
        'amount': amount.abs(),
        'note': note,
        'tx_date': txDate.toUtc().toIso8601String(),
        'related_debt_id': relatedDebtId,
        'is_deleted': isDeleted,
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };

  factory TransactionModel.fromJson(Map<String, dynamic> map) =>
      TransactionModel(
        id: map['id'] as String,
        userId: map['user_id'] as String,
        walletId: map['wallet_id'] as String,
        toWalletId: map['to_wallet_id'] as String?,
        categoryId: map['category_id'] as String?,
        txType: TxTypeX.fromDb((map['tx_type'] as String?) ?? 'expense'),
        amount: (map['amount'] as num?)?.toInt() ?? 0,
        note: (map['note'] as String?) ?? '',
        txDate: (DateTime.tryParse((map['tx_date'] as String?) ?? '') ??
                DateTime.now())
            .toLocal(),
        relatedDebtId: map['related_debt_id'] as String?,
        isDeleted: map['is_deleted'] == true || map['is_deleted'] == 1,
        updatedAt: DateTime.tryParse((map['updated_at'] as String?) ?? '') ??
            DateTime.now(),
        syncStatus: (map['sync_status'] as String?) ?? 'synced',
      );
}
