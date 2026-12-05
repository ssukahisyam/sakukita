import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/icons/app_icons.dart';
import '../../core/models/finance_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/pastel_palette.dart';
import '../../core/utils/formatters.dart';
import '../transactions/quick_add_sheet.dart';

class WalletsDebtsScreen extends ConsumerStatefulWidget {
  const WalletsDebtsScreen({super.key});

  @override
  ConsumerState<WalletsDebtsScreen> createState() => _WalletsDebtsScreenState();
}

class _WalletsDebtsScreenState extends ConsumerState<WalletsDebtsScreen> {
  int _subTab = 0; // 0 = Dompet, 1 = Utang & Piutang

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final p = context.pastel;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 110),
      children: [
        // Sub-Tab Selector: [ Daftar Dompet | Utang & Piutang ]
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: p.surfaceSecondary,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: p.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: _SubTabPill(
                  icon: LucideIcons.wallet,
                  label: 'Daftar Dompet',
                  selected: _subTab == 0,
                  onTap: () => setState(() => _subTab = 0),
                ),
              ),
              Expanded(
                child: _SubTabPill(
                  icon: LucideIcons.handCoins,
                  label: 'Utang & Piutang',
                  selected: _subTab == 1,
                  onTap: () => setState(() => _subTab = 1),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        if (_subTab == 0)
          _buildWalletsView(context, state, p)
        else
          _buildDebtsView(context, state, p),
      ],
    );
  }

  Widget _buildWalletsView(
    BuildContext context,
    AppState state,
    PastelPalette p,
  ) {
    final wallets = state.activeScopeWallets;
    final isCombined = state.scopeMode == ScopeMode.combined;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCombined
                      ? 'Total Saldo Seluruh Dompet Gabungan'
                      : 'Total Saldo Dompet Pribadi',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  CurrencyFormatter.rupiah(state.activeTotalBalance),
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w800,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => _openWalletDialog(context),
                        style: FilledButton.styleFrom(
                          backgroundColor: p.mintContainer,
                          foregroundColor: p.mintForeground,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        icon: const Icon(LucideIcons.plus, size: 16),
                        label: const Text(
                          'Tambah Dompet',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => showQuickAddTransactionSheet(
                          context,
                          initialType: TxType.transfer,
                        ),
                        style: OutlinedButton.styleFrom(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(13),
                          ),
                        ),
                        icon: const Icon(LucideIcons.arrowLeftRight, size: 15),
                        label: const Text(
                          'Pindah Saldo',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        ...wallets.map((w) {
          final isOwn = state.isOwnRecord(w.userId);
          final bal = state.walletCurrentBalance(w.id);
          final wBadge = p.resolveBadge(w.colorHex);
          final mBadge = p.resolveBadge(state.memberBadgeHex(w.userId));
          final ownerName = isOwn ? 'Anda' : state.memberName(w.userId);

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: isOwn
                    ? () => _openWalletDialog(context, existing: w)
                    : null,
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: wBadge.background,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          AppIcons.fromKey(w.iconKey),
                          size: 20,
                          color: wBadge.foreground,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    w.name,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                if (w.isDefault) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: p.surfaceSecondary,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      'Utama',
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: p.textSecondary,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: mBadge.background,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    ownerName,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: mBadge.foreground,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  '· ${w.walletType}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            CurrencyFormatter.rupiah(bal),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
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
                                isOwn ? 'Ubah' : 'Hanya lihat',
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
            ),
          );
        }),
      ],
    );
  }

  Widget _buildDebtsView(
    BuildContext context,
    AppState state,
    PastelPalette p,
  ) {
    final debts = state.activeScopeDebts;
    final totalReceivable = debts
        .where((d) => d.kind == DebtKind.receivable && !d.isPaid)
        .fold<int>(0, (s, d) => s + d.remainingAmount);
    final totalDebt = debts
        .where((d) => d.kind == DebtKind.debt && !d.isPaid)
        .fold<int>(0, (s, d) => s + d.remainingAmount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.incomeContainer,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Piutang (Dipinjam Orang)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: p.incomeForeground,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      CurrencyFormatter.rupiah(totalReceivable),
                      style: TextStyle(
                        fontSize: 15,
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
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.expenseContainer,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Utang (Kita Pinjam)',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: p.expenseForeground,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      CurrencyFormatter.rupiah(totalDebt),
                      style: TextStyle(
                        fontSize: 15,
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
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: () => _openAddDebtDialog(context),
          style: FilledButton.styleFrom(
            backgroundColor: p.mintContainer,
            foregroundColor: p.mintForeground,
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(LucideIcons.plus, size: 17),
          label: const Text(
            'Catat Utang / Piutang Baru',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 14),
        if (debts.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
              child: Column(
                children: [
                  Icon(
                    LucideIcons.handCoins,
                    size: 28,
                    color: p.textSecondary,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Belum ada catatan utang atau piutang',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Catat pinjaman dengan opsi menyesuaikan saldo dompet secara otomatis.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                ],
              ),
            ),
          )
        else
          ...debts.map((d) {
            final isOwn = state.isOwnRecord(d.userId);
            final isRec = d.kind == DebtKind.receivable;
            final ratio = d.totalAmount <= 0
                ? 1.0
                : (d.paidAmount / d.totalAmount).clamp(0.0, 1.0);
            final mBadge = p.resolveBadge(state.memberBadgeHex(d.userId));
            final ownerLabel = isOwn ? 'Anda' : state.memberName(d.userId);

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              d.personName,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: d.isPaid
                                  ? p.surfaceSecondary
                                  : (isRec
                                      ? p.incomeContainer
                                      : p.expenseContainer),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              d.isPaid
                                  ? 'Lunas'
                                  : (isRec ? 'Piutang' : 'Utang'),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: d.isPaid
                                    ? p.textSecondary
                                    : (isRec
                                        ? p.incomeForeground
                                        : p.expenseForeground),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (d.note.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          d.note,
                          style: TextStyle(fontSize: 12, color: p.textSecondary),
                        ),
                      ],
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 7,
                          backgroundColor: p.surfaceSecondary,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            isRec ? p.incomeForeground : p.expenseForeground,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Sisa: ${CurrencyFormatter.rupiah(d.remainingAmount)} / ${CurrencyFormatter.rupiah(d.totalAmount)}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: mBadge.background,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Oleh $ownerLabel',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: mBadge.foreground,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            d.adjustWallet
                                ? 'Terhubung ke saldo dompet'
                                : 'Pengingat saja (tanpa potong dompet)',
                            style: TextStyle(
                              fontSize: 11,
                              color: p.textSecondary,
                            ),
                          ),
                          if (!isOwn)
                            Row(
                              children: [
                                Icon(
                                  LucideIcons.lock,
                                  size: 12,
                                  color: p.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Hanya lihat',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: p.textSecondary,
                                  ),
                                ),
                              ],
                            )
                          else
                            Row(
                              children: [
                                if (!d.isPaid)
                                  TextButton.icon(
                                    onPressed: () =>
                                        _openPayInstallmentDialog(context, d),
                                    icon: const Icon(
                                      LucideIcons.check,
                                      size: 14,
                                    ),
                                    label: const Text(
                                      'Cicil / Lunasi',
                                      style: TextStyle(fontSize: 12),
                                    ),
                                  ),
                                IconButton(
                                  onPressed: () => ref
                                      .read(appControllerProvider.notifier)
                                      .deleteDebt(d),
                                  icon: Icon(
                                    LucideIcons.trash2,
                                    size: 15,
                                    color: p.expenseForeground,
                                  ),
                                  visualDensity: VisualDensity.compact,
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
          }),
      ],
    );
  }

  Future<void> _openWalletDialog(
    BuildContext context, {
    WalletModel? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final balCtrl = TextEditingController(
      text: (existing?.initialBalance ?? 0).toString(),
    );
    String wType = existing?.walletType ?? 'Bank';
    String iconKey = existing?.iconKey ?? 'landmark';
    String colorHex = existing?.colorHex ?? '#A8E6CF';
    bool makeDefault = existing?.isDefault ?? false;
    final p = context.pastel;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: Text(
            existing != null ? 'Ubah Dompet' : 'Tambah Dompet Baru',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nama Dompet / Rekening',
                    hintText: 'Misal: BCA, Mandiri, GoPay',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: wType,
                  decoration: const InputDecoration(labelText: 'Jenis Dompet'),
                  items: const [
                    DropdownMenuItem(value: 'Tunai', child: Text('Tunai')),
                    DropdownMenuItem(
                      value: 'Bank',
                      child: Text('Rekening Bank'),
                    ),
                    DropdownMenuItem(
                      value: 'E-Wallet',
                      child: Text('E-Wallet'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setModal(() => wType = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: balCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Saldo Awal (Rp)',
                    prefixText: 'Rp ',
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Ikon & Warna Pastel',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: AppIcons.walletIconKeys.map((k) {
                    final sel = iconKey == k;
                    return InkWell(
                      onTap: () => setModal(() => iconKey = k),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: sel ? p.mintContainer : p.surfaceSecondary,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: sel ? p.mintAccent : p.border,
                          ),
                        ),
                        child: Icon(
                          AppIcons.fromKey(k),
                          size: 18,
                          color: sel ? p.mintForeground : p.textPrimary,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: PastelPalette.selectablePastelHexes.map((hex) {
                    final pair = p.resolveBadge(hex);
                    final sel = colorHex == hex;
                    return InkWell(
                      onTap: () => setModal(() => colorHex = hex),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: pair.background,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: sel ? pair.foreground : p.border,
                            width: sel ? 2 : 1,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Jadikan dompet utama saat input cepat',
                    style: TextStyle(fontSize: 12.5),
                  ),
                  value: makeDefault,
                  onChanged: (v) => setModal(() => makeDefault = v),
                ),
              ],
            ),
          ),
          actions: [
            if (existing != null)
              TextButton(
                onPressed: () async {
                  try {
                    await ref
                        .read(appControllerProvider.notifier)
                        .deleteWallet(existing);
                    if (ctx.mounted) Navigator.pop(ctx);
                  } catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(
                        SnackBar(content: Text(e.toString())),
                      );
                    }
                  }
                },
                child: Text(
                  'Hapus',
                  style: TextStyle(color: p.expenseForeground),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final initBal = int.tryParse(
                      balCtrl.text.replaceAll(RegExp(r'[^0-9\-]'), ''),
                    ) ??
                    0;
                await ref.read(appControllerProvider.notifier).saveWallet(
                      existingId: existing?.id,
                      name: nameCtrl.text,
                      walletType: wType,
                      initialBalance: initBal,
                      colorHex: colorHex,
                      iconKey: iconKey,
                      makeDefault: makeDefault,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openAddDebtDialog(BuildContext context) async {
    final state = ref.read(appControllerProvider);
    final ownWallets = state.ownWallets;
    DebtKind kind = DebtKind.receivable;
    final personCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    bool adjustWallet = true;
    String? walletId = ownWallets.firstOrNull?.id;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text(
            'Catat Utang / Piutang',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SegmentedButton<DebtKind>(
                  segments: const [
                    ButtonSegment(
                      value: DebtKind.receivable,
                      label: Text('Piutang', style: TextStyle(fontSize: 12)),
                    ),
                    ButtonSegment(
                      value: DebtKind.debt,
                      label: Text('Utang', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                  selected: {kind},
                  onSelectionChanged: (s) => setModal(() => kind = s.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: personCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nama Orang / Pihak',
                    hintText: 'Misal: Raka, Koperasi',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nominal Total (Rp)',
                    prefixText: 'Rp ',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Catatan (Opsional)',
                  ),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Sesuaikan saldo dompet otomatis',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    kind == DebtKind.receivable
                        ? 'Mengurangi saldo dompet saat dipinjamkan'
                        : 'Menambah saldo dompet dari dana pinjaman',
                    style: const TextStyle(fontSize: 11),
                  ),
                  value: adjustWallet,
                  onChanged: (v) => setModal(() => adjustWallet = v),
                ),
                if (adjustWallet && ownWallets.isNotEmpty)
                  DropdownButtonFormField<String>(
                    initialValue: walletId,
                    decoration:
                        const InputDecoration(labelText: 'Pilih Dompet'),
                    items: ownWallets
                        .map(
                          (w) => DropdownMenuItem(
                            value: w.id,
                            child: Text(w.name),
                          ),
                        )
                        .toList(),
                    onChanged: (v) => setModal(() => walletId = v),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final amt = int.tryParse(
                      amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                    ) ??
                    0;
                if (personCtrl.text.trim().isEmpty || amt <= 0) return;
                await ref.read(appControllerProvider.notifier).addDebt(
                      kind: kind,
                      personName: personCtrl.text,
                      totalAmount: amt,
                      adjustWallet: adjustWallet,
                      walletId: walletId,
                      note: noteCtrl.text,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openPayInstallmentDialog(
    BuildContext context,
    DebtModel debt,
  ) async {
    final state = ref.read(appControllerProvider);
    final ownWallets = state.ownWallets;
    final payCtrl =
        TextEditingController(text: debt.remainingAmount.toString());
    String? walletId = debt.walletId ?? ownWallets.firstOrNull?.id;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: Text(
            'Pelunasan / Cicilan — ${debt.personName}',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: payCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText:
                      'Nominal Bayar (Sisa ${CurrencyFormatter.rupiah(debt.remainingAmount)})',
                  prefixText: 'Rp ',
                ),
              ),
              if (debt.adjustWallet && ownWallets.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: walletId,
                  decoration:
                      const InputDecoration(labelText: 'Dompet Penampung/Sumber'),
                  items: ownWallets
                      .map(
                        (w) =>
                            DropdownMenuItem(value: w.id, child: Text(w.name)),
                      )
                      .toList(),
                  onChanged: (v) => setModal(() => walletId = v),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final val = int.tryParse(
                      payCtrl.text.replaceAll(RegExp(r'[^0-9]'), ''),
                    ) ??
                    0;
                if (val <= 0) return;
                await ref.read(appControllerProvider.notifier).recordDebtPayment(
                      debt: debt,
                      paymentAmount: val,
                      walletId: walletId,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Catat Pelunasan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SubTabPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SubTabPill({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pastel;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 170),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? p.card : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? p.textPrimary : p.textSecondary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: selected ? p.textPrimary : p.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
