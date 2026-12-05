import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/icons/app_icons.dart';
import '../../core/models/finance_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/pastel_palette.dart';
import '../../core/utils/formatters.dart';
import '../transactions/quick_add_sheet.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final p = context.pastel;
    final isCombined = state.scopeMode == ScopeMode.combined;

    final txs = state.filteredMonthlyTransactions;
    final budgetTarget = state.activeMonthlyBudget;
    final expense = state.monthlyExpense;
    final budgetRatio =
        budgetTarget <= 0 ? 0.0 : (expense / budgetTarget).clamp(0.0, 1.0);
    final budgetPct = budgetTarget <= 0
        ? 0
        : ((expense / budgetTarget) * 100).round();

    final Color budgetBarColor = budgetPct >= 100
        ? p.expenseForeground
        : budgetPct >= 75
            ? p.warningForeground
            : p.mintAccent;

    // Kelompokkan transaksi per hari
    final groupedByDay = <DateTime, List<TransactionModel>>{};
    for (final tx in txs) {
      final dayKey = DateTime(tx.txDate.year, tx.txDate.month, tx.txDate.day);
      groupedByDay.putIfAbsent(dayKey, () => []).add(tx);
    }
    final sortedDays = groupedByDay.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
      children: [
        // Pemilih Bulan & Tombol Filter/Pencarian
        Row(
          children: [
            IconButton(
              onPressed: () => ctrl.changeMonth(-1),
              icon: const Icon(LucideIcons.chevronLeft, size: 18),
              visualDensity: VisualDensity.compact,
            ),
            Text(
              DateFormatter.monthYear(state.selectedMonth),
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: p.textPrimary,
              ),
            ),
            IconButton(
              onPressed: () => ctrl.changeMonth(1),
              icon: const Icon(LucideIcons.chevronRight, size: 18),
              visualDensity: VisualDensity.compact,
            ),
            const Spacer(),
            InkWell(
              onTap: () => _openFilterSheet(context, ref),
              borderRadius: BorderRadius.circular(999),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: state.filter.hasActiveFilter
                      ? p.lavenderContainer
                      : p.card,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: state.filter.hasActiveFilter
                        ? p.lavenderForeground
                        : p.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.slidersHorizontal,
                      size: 14,
                      color: state.filter.hasActiveFilter
                          ? p.lavenderForeground
                          : p.textPrimary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      state.filter.hasActiveFilter ? 'Filter Aktif' : 'Filter',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: state.filter.hasActiveFilter
                            ? p.lavenderForeground
                            : p.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Hero Balance Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        isCombined
                            ? 'Total Keseluruhan Uang Gabungan'
                            : 'Total Saldo Pribadi Saya',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: p.textSecondary,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isCombined
                            ? p.lavenderContainer
                            : p.incomeContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        isCombined
                            ? '${state.visibleOwnerIds.length} Akun Terhubung'
                            : 'Buku Kas Pribadi',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: isCombined
                              ? p.lavenderForeground
                              : p.incomeForeground,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  CurrencyFormatter.rupiah(state.activeTotalBalance),
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                    color: p.textPrimary,
                  ),
                ),

                // Chip kontribusi tiap pemilik di mode Gabungan
                if (isCombined) ...[
                  const SizedBox(height: 10),
                  if (state.activeFamilyGroup == null)
                    Text(
                      'Belum terhubung ke grup pasangan/keluarga. Buka tab Keluarga untuk buat/gabung grup.',
                      style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                    )
                  else
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: state.familyMemberSummaries.map((ms) {
                        final badge = p.resolveBadge(ms.badgeHex);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: badge.background,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.user,
                                size: 11,
                                color: badge.foreground,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${ms.profile.displayName}: ${CurrencyFormatter.rupiah(ms.totalBalance)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: badge.foreground,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                ],
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: p.incomeContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  LucideIcons.arrowDownLeft,
                                  size: 14,
                                  color: p.incomeForeground,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Pemasukan',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.incomeForeground,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              CurrencyFormatter.rupiah(state.monthlyIncome),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: p.incomeForeground,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: p.expenseContainer,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  LucideIcons.arrowUpRight,
                                  size: 14,
                                  color: p.expenseForeground,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Pengeluaran',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: p.expenseForeground,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              CurrencyFormatter.rupiah(state.monthlyExpense),
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: p.expenseForeground,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Kartu Budget Bulanan Sederhana
        Card(
          child: InkWell(
            onTap: () => _openEditBudgetDialog(context, ref, isCombined),
            borderRadius: BorderRadius.circular(20),
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(
                            isCombined && state.activeFamilyGroup != null
                                ? 'Budget Bulanan (Gabungan)'
                                : 'Budget Bulanan (Pribadi)',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(
                            LucideIcons.pencil,
                            size: 12,
                            color: p.textSecondary,
                          ),
                        ],
                      ),
                      Text(
                        '$budgetPct% terpakai',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: budgetBarColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: budgetRatio,
                      minHeight: 8,
                      backgroundColor: p.surfaceSecondary,
                      valueColor: AlwaysStoppedAnimation<Color>(budgetBarColor),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Keluar: ${CurrencyFormatter.rupiah(expense)}',
                        style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                      ),
                      Text(
                        'Batas: ${CurrencyFormatter.rupiah(budgetTarget)}',
                        style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Header Riwayat Transaksi
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Riwayat Transaksi',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            if (state.filter.hasActiveFilter)
              GestureDetector(
                onTap: ctrl.resetFilter,
                child: Text(
                  'Reset Filter',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.lavenderForeground,
                  ),
                ),
              )
            else
              Text(
                '${txs.length} catatan',
                style: TextStyle(fontSize: 12, color: p.textSecondary),
              ),
          ],
        ),
        const SizedBox(height: 10),

        if (txs.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
              child: Column(
                children: [
                  Icon(
                    LucideIcons.receiptText,
                    size: 28,
                    color: p.textSecondary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Belum ada transaksi di periode ini',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tekan tombol (+) di tengah bawah untuk mencatat pemasukan atau pengeluaran dalam 3 detik.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                ],
              ),
            ),
          )
        else
          ...sortedDays.map((day) {
            final dayItems = groupedByDay[day]!;
            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, left: 2),
                    child: Text(
                      DateFormatter.dayHeader(day),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                  ...dayItems.map(
                    (tx) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _TransactionTile(tx: tx),
                    ),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Future<void> _openEditBudgetDialog(
    BuildContext context,
    WidgetRef ref,
    bool isCombined,
  ) async {
    final state = ref.read(appControllerProvider);
    final forGroup = isCombined && state.activeFamilyGroup != null;
    final ctrl = TextEditingController(
      text: state.activeMonthlyBudget.toString(),
    );

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          forGroup
              ? 'Atur Budget Bulanan Gabungan'
              : 'Atur Budget Bulanan Pribadi',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Batas Pengeluaran Bulanan (Rp)',
            prefixText: 'Rp ',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              final val =
                  int.tryParse(ctrl.text.replaceAll(RegExp(r'[^0-9]'), '')) ??
                      0;
              if (val > 0) {
                await ref
                    .read(appControllerProvider.notifier)
                    .updateBudget(amount: val, forGroup: forGroup);
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  Future<void> _openFilterSheet(BuildContext context, WidgetRef ref) async {
    final state = ref.read(appControllerProvider);
    final p = context.pastel;
    final searchCtrl = TextEditingController(text: state.filter.query);
    String? selWallet = state.filter.walletId;
    String? selCat = state.filter.categoryId;
    String? selMember = state.filter.memberUserId;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            24 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Cari & Filter Transaksi',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        ref.read(appControllerProvider.notifier).resetFilter();
                        Navigator.pop(ctx);
                      },
                      child: const Text('Reset'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: searchCtrl,
                  decoration: const InputDecoration(
                    hintText: 'Cari catatan, kategori, dompet, atau nama...',
                    prefixIcon: Icon(LucideIcons.search, size: 17),
                  ),
                ),
                if (state.scopeMode == ScopeMode.combined &&
                    state.visibleOwnerIds.length > 1) ...[
                  const SizedBox(height: 14),
                  Text(
                    'Filter Pencatat (Anggota)',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Semua Anggota'),
                        selected: selMember == null,
                        onSelected: (_) => setModal(() => selMember = null),
                      ),
                      ...state.visibleOwnerIds.map((uid) {
                        return ChoiceChip(
                          label: Text(state.memberName(uid)),
                          selected: selMember == uid,
                          onSelected: (_) => setModal(() => selMember = uid),
                        );
                      }),
                    ],
                  ),
                ],
                const SizedBox(height: 14),
                Text(
                  'Filter Dompet',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Semua Dompet'),
                      selected: selWallet == null,
                      onSelected: (_) => setModal(() => selWallet = null),
                    ),
                    ...state.activeScopeWallets.map((w) {
                      return ChoiceChip(
                        label: Text(w.name),
                        selected: selWallet == w.id,
                        onSelected: (_) => setModal(() => selWallet = w.id),
                      );
                    }),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  'Filter Kategori',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Semua Kategori'),
                      selected: selCat == null,
                      onSelected: (_) => setModal(() => selCat = null),
                    ),
                    ...state.availableCategories.map((c) {
                      return ChoiceChip(
                        label: Text(c.name),
                        selected: selCat == c.id,
                        onSelected: (_) => setModal(() => selCat = c.id),
                      );
                    }),
                  ],
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      ref.read(appControllerProvider.notifier).updateFilter(
                            TransactionFilter(
                              query: searchCtrl.text,
                              walletId: selWallet,
                              categoryId: selCat,
                              memberUserId: selMember,
                            ),
                          );
                      Navigator.pop(ctx);
                    },
                    child: const Text('Terapkan Filter'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TransactionTile extends ConsumerWidget {
  final TransactionModel tx;

  const _TransactionTile({required this.tx});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final p = context.pastel;

    final isOwn = state.isOwnRecord(tx.userId);
    final cat = state.categoryById(tx.categoryId);
    final fromWallet = state.walletById(tx.walletId)?.name ?? 'Dompet';
    final toWallet = state.walletById(tx.toWalletId)?.name;
    final memberBadge = p.resolveBadge(state.memberBadgeHex(tx.userId));
    final ownerLabel = isOwn ? 'Anda' : state.memberName(tx.userId);

    late final Color iconBg;
    late final Color iconFg;
    late final IconData iconData;
    late final String amountText;
    late final Color amountColor;

    if (tx.txType == TxType.income) {
      iconBg = p.incomeContainer;
      iconFg = p.incomeForeground;
      iconData = AppIcons.fromKey(cat?.iconKey ?? 'briefcase');
      amountText = CurrencyFormatter.rupiah(tx.amount, showSign: true);
      amountColor = p.incomeForeground;
    } else if (tx.txType == TxType.transfer) {
      iconBg = p.transferContainer;
      iconFg = p.transferForeground;
      iconData = LucideIcons.arrowLeftRight;
      amountText = CurrencyFormatter.rupiah(tx.amount);
      amountColor = p.transferForeground;
    } else if (tx.txType == TxType.debtAdjustment) {
      final positive = tx.amount >= 0;
      iconBg = positive ? p.incomeContainer : p.warningContainer;
      iconFg = positive ? p.incomeForeground : p.warningForeground;
      iconData = LucideIcons.handCoins;
      amountText = CurrencyFormatter.rupiah(tx.amount, showSign: true);
      amountColor = iconFg;
    } else {
      iconBg = p.expenseContainer;
      iconFg = p.expenseForeground;
      iconData = AppIcons.fromKey(cat?.iconKey ?? 'utensils');
      amountText = '-${CurrencyFormatter.rupiah(tx.amount)}';
      amountColor = p.expenseForeground;
    }

    final title = tx.note.isNotEmpty
        ? tx.note
        : tx.txType == TxType.transfer
            ? 'Transfer ke ${toWallet ?? 'Dompet'}'
            : (cat?.name ?? 'Transaksi');

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _onTapTransaction(context, ref, isOwn, title, fromWallet),
        child: Padding(
          padding: const EdgeInsets.all(13),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(iconData, size: 19, color: iconFg),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: memberBadge.background,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Oleh $ownerLabel',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: memberBadge.foreground,
                            ),
                          ),
                        ),
                        Text(
                          tx.txType == TxType.transfer && toWallet != null
                              ? '$fromWallet -> $toWallet'
                              : fromWallet,
                          style: TextStyle(
                            fontSize: 11,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    amountText,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: amountColor,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isOwn ? LucideIcons.pencil : LucideIcons.lock,
                        size: 11,
                        color: p.textSecondary,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        isOwn ? 'Kelola' : 'Hanya lihat',
                        style: TextStyle(
                          fontSize: 10.5,
                          color: p.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onTapTransaction(
    BuildContext context,
    WidgetRef ref,
    bool isOwn,
    String title,
    String fromWallet,
  ) {
    final p = context.pastel;
    final state = ref.read(appControllerProvider);

    if (!isOwn) {
      showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              Icon(LucideIcons.lock, size: 17, color: p.textSecondary),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Detail Catatan Anggota',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Nominal: ${CurrencyFormatter.rupiah(tx.amount.abs())}\n'
                'Dicatat oleh: ${state.memberName(tx.userId)}\n'
                'Dompet: $fromWallet\n'
                'Tanggal: ${DateFormatter.shortDate(tx.txDate)}',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.5,
                  color: p.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: p.surfaceSecondary,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Sesuai aturan grup keluarga, hanya pemilik asli catatan yang dapat mengubah atau menghapus transaksi ini.',
                  style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Tutup'),
            ),
          ],
        ),
      );
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${CurrencyFormatter.rupiah(tx.amount.abs())} · $fromWallet · ${DateFormatter.shortDate(tx.txDate)}',
                style: TextStyle(fontSize: 12.5, color: p.textSecondary),
              ),
              const SizedBox(height: 16),
              if (tx.txType != TxType.debtAdjustment)
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    showQuickAddTransactionSheet(context, existingTx: tx);
                  },
                  icon: const Icon(LucideIcons.pencil, size: 16),
                  label: const Text('Edit Transaksi'),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  await ref
                      .read(appControllerProvider.notifier)
                      .deleteTransaction(tx);
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.expenseForeground,
                ),
                icon: const Icon(LucideIcons.trash2, size: 16),
                label: const Text('Hapus Catatan'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
