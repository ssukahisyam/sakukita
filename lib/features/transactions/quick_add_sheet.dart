import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/icons/app_icons.dart';
import '../../core/models/finance_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/pastel_palette.dart';
import '../../core/utils/formatters.dart';

Future<void> showQuickAddTransactionSheet(
  BuildContext context, {
  TransactionModel? existingTx,
  TxType initialType = TxType.expense,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => QuickAddTransactionSheet(
      existingTx: existingTx,
      initialType: initialType,
    ),
  );
}

class QuickAddTransactionSheet extends ConsumerStatefulWidget {
  final TransactionModel? existingTx;
  final TxType initialType;

  const QuickAddTransactionSheet({
    super.key,
    this.existingTx,
    this.initialType = TxType.expense,
  });

  @override
  ConsumerState<QuickAddTransactionSheet> createState() =>
      _QuickAddTransactionSheetState();
}

class _QuickAddTransactionSheetState
    extends ConsumerState<QuickAddTransactionSheet> {
  late TxType _txType;
  late String _expr;
  String? _walletId;
  String? _toWalletId;
  String? _categoryId;
  late DateTime _txDate;
  late final TextEditingController _noteCtrl;

  @override
  void initState() {
    super.initState();
    final tx = widget.existingTx;
    _txType = tx?.txType ?? widget.initialType;
    if (_txType == TxType.debtAdjustment) _txType = TxType.expense;
    _expr = tx != null ? tx.amount.abs().toString() : '0';
    _walletId = tx?.walletId;
    _toWalletId = tx?.toWalletId;
    _categoryId = tx?.categoryId;
    _txDate = tx?.txDate ?? DateTime.now();
    _noteCtrl = TextEditingController(text: tx?.note ?? '');
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  void _tapKey(String key) {
    setState(() {
      if (key == 'C') {
        _expr = '0';
      } else if (key == 'DEL') {
        _expr = _expr.length > 1 ? _expr.substring(0, _expr.length - 1) : '0';
      } else if ('+-*/'.contains(key)) {
        if (RegExp(r'[+\-*/]$').hasMatch(_expr)) {
          _expr = _expr.substring(0, _expr.length - 1) + key;
        } else {
          _expr += key;
        }
      } else {
        _expr = _expr == '0' ? key : (_expr + key);
      }
    });
  }

  Future<void> _save() async {
    final amount = CalculatorEvaluator.evaluate(_expr);
    if (amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan nominal lebih dari Rp 0.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final state = ref.read(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final ownWallets = state.ownWallets;
    if (ownWallets.isEmpty) return;

    final fromWallet = _walletId ??
        ownWallets.where((w) => w.isDefault).firstOrNull?.id ??
        ownWallets.first.id;

    if (_txType == TxType.transfer) {
      final destWallet = _toWalletId ??
          ownWallets.where((w) => w.id != fromWallet).firstOrNull?.id;
      if (destWallet == null || destWallet == fromWallet) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Tambahkan minimal 2 dompet untuk melakukan pindah saldo.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
      if (widget.existingTx != null) {
        await ctrl.updateTransaction(
          widget.existingTx!.copyWith(
            txType: TxType.transfer,
            amount: amount,
            walletId: fromWallet,
            toWalletId: destWallet,
            note: _noteCtrl.text.trim(),
            txDate: _txDate,
          ),
        );
      } else {
        await ctrl.addTransaction(
          txType: TxType.transfer,
          amount: amount,
          walletId: fromWallet,
          toWalletId: destWallet,
          note: _noteCtrl.text.trim(),
          txDate: _txDate,
        );
      }
      if (mounted) Navigator.pop(context);
      return;
    }

    final catKind = _txType == TxType.income ? 'income' : 'expense';
    final ownCats = state.ownCategoriesByKind(catKind);
    final chosenCat =
        ownCats.any((c) => c.id == _categoryId) ? _categoryId : ownCats.firstOrNull?.id;

    if (widget.existingTx != null) {
      await ctrl.updateTransaction(
        widget.existingTx!.copyWith(
          txType: _txType,
          amount: amount,
          walletId: fromWallet,
          categoryId: chosenCat,
          note: _noteCtrl.text.trim(),
          txDate: _txDate,
        ),
      );
    } else {
      await ctrl.addTransaction(
        txType: _txType,
        amount: amount,
        walletId: fromWallet,
        categoryId: chosenCat,
        note: _noteCtrl.text.trim(),
        txDate: _txDate,
      );
    }
    if (mounted) Navigator.pop(context);
  }

  Future<void> _openQuickCategoryDialog(String kind) async {
    final nameCtrl = TextEditingController();
    String selectedIcon = AppIcons.categoryIconKeys.first;
    String selectedHex = PastelPalette.selectablePastelHexes.first;
    final p = context.pastel;

    final created = await showDialog<CategoryModel?>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: const Text(
            'Kategori Kustom Baru',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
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
                    labelText: 'Nama Kategori',
                    hintText: 'Misal: Kopi, Parkir, Freelance',
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Pilih Ikon Vektor',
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
                  children: AppIcons.categoryIconKeys.map((k) {
                    final sel = selectedIcon == k;
                    return InkWell(
                      onTap: () => setModal(() => selectedIcon = k),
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
                const SizedBox(height: 14),
                Text(
                  'Pilih Warna Pastel',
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
                  children: PastelPalette.selectablePastelHexes.map((hex) {
                    final pair = p.resolveBadge(hex);
                    final sel = selectedHex == hex;
                    return InkWell(
                      onTap: () => setModal(() => selectedHex = hex),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: pair.background,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: sel ? pair.foreground : p.border,
                            width: sel ? 2 : 1,
                          ),
                        ),
                        child: sel
                            ? Icon(
                                LucideIcons.check,
                                size: 15,
                                color: pair.foreground,
                              )
                            : null,
                      ),
                    );
                  }).toList(),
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
                if (nameCtrl.text.trim().isEmpty) return;
                final saved = await ref
                    .read(appControllerProvider.notifier)
                    .saveCategory(
                      name: nameCtrl.text,
                      kind: kind,
                      iconKey: selectedIcon,
                      colorHex: selectedHex,
                    );
                if (ctx.mounted) Navigator.pop(ctx, saved);
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (created != null && mounted) {
      setState(() => _categoryId = created.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final p = context.pastel;
    final ownWallets = state.ownWallets;

    final effectiveWalletId = _walletId ??
        ownWallets.where((w) => w.isDefault).firstOrNull?.id ??
        ownWallets.firstOrNull?.id;

    final effectiveToWalletId = _toWalletId ??
        ownWallets.where((w) => w.id != effectiveWalletId).firstOrNull?.id;

    final catKind = _txType == TxType.income ? 'income' : 'expense';
    final cats = state.ownCategoriesByKind(catKind);
    final effectiveCatId = cats.any((c) => c.id == _categoryId)
        ? _categoryId
        : cats.firstOrNull?.id;

    final evaluatedAmount = CalculatorEvaluator.evaluate(_expr);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(18, 12, 18, 16 + bottomInset),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Type Selector
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: p.surfaceSecondary,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: [
                        _TypeSegment(
                          label: 'Pengeluaran',
                          selected: _txType == TxType.expense,
                          bg: p.expenseContainer,
                          fg: p.expenseForeground,
                          onTap: () =>
                              setState(() => _txType = TxType.expense),
                        ),
                        _TypeSegment(
                          label: 'Pemasukan',
                          selected: _txType == TxType.income,
                          bg: p.incomeContainer,
                          fg: p.incomeForeground,
                          onTap: () => setState(() => _txType = TxType.income),
                        ),
                        _TypeSegment(
                          label: 'Transfer',
                          selected: _txType == TxType.transfer,
                          bg: p.transferContainer,
                          fg: p.transferForeground,
                          onTap: () =>
                              setState(() => _txType = TxType.transfer),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(LucideIcons.x, size: 18),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Live Calculator Amount Box
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: p.background,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (CalculatorEvaluator.hasOperator(_expr))
                    Text(
                      _expr,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: p.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  Text(
                    CurrencyFormatter.rupiah(evaluatedAmount),
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: _txType == TxType.expense
                          ? p.expenseForeground
                          : _txType == TxType.income
                              ? p.incomeForeground
                              : p.transferForeground,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // Wallet Selector Row
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  ...ownWallets.map((w) {
                    final sel = w.id == effectiveWalletId;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selected: sel,
                        showCheckmark: false,
                        avatar: Icon(
                          AppIcons.fromKey(w.iconKey),
                          size: 14,
                          color: sel ? p.mintForeground : p.textSecondary,
                        ),
                        label: Text(
                          _txType == TxType.transfer
                              ? 'Dari: ${w.name}'
                              : w.name,
                        ),
                        selectedColor: p.mintContainer,
                        backgroundColor: p.surfaceSecondary,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: sel ? p.mintForeground : p.textPrimary,
                        ),
                        side: BorderSide(
                          color: sel ? p.mintAccent : p.border,
                        ),
                        onSelected: (_) => setState(() => _walletId = w.id),
                      ),
                    );
                  }),
                ],
              ),
            ),

            if (_txType == TxType.transfer && ownWallets.length > 1) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: ownWallets
                      .where((w) => w.id != effectiveWalletId)
                      .map((w) {
                    final sel = w.id == effectiveToWalletId;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selected: sel,
                        showCheckmark: false,
                        avatar: Icon(
                          LucideIcons.arrowLeftRight,
                          size: 13,
                          color: sel ? p.transferForeground : p.textSecondary,
                        ),
                        label: Text('Ke: ${w.name}'),
                        selectedColor: p.transferContainer,
                        backgroundColor: p.surfaceSecondary,
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: sel ? p.transferForeground : p.textPrimary,
                        ),
                        side: BorderSide(
                          color: sel ? p.transferForeground : p.border,
                        ),
                        onSelected: (_) => setState(() => _toWalletId = w.id),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],

            // Category Vector Grid (for Expense / Income)
            if (_txType != TxType.transfer) ...[
              const SizedBox(height: 10),
              SizedBox(
                height: 76,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    ...cats.map((c) {
                      final sel = c.id == effectiveCatId;
                      final badge = p.resolveBadge(c.colorHex);
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: InkWell(
                          onTap: () => setState(() => _categoryId = c.id),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 78,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: sel ? badge.background : p.surfaceSecondary,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: sel ? badge.foreground : p.border,
                                width: sel ? 1.5 : 1,
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  AppIcons.fromKey(c.iconKey),
                                  size: 18,
                                  color: sel ? badge.foreground : p.textPrimary,
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  c.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color:
                                        sel ? badge.foreground : p.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                    InkWell(
                      onTap: () => _openQuickCategoryDialog(catKind),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 72,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: p.surfaceSecondary,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.border),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              LucideIcons.plus,
                              size: 18,
                              color: p.textSecondary,
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'Kustom',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 10),

            // Date Chip + Short Note Input
            Row(
              children: [
                InkWell(
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _txDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2035),
                    );
                    if (picked != null) {
                      setState(() => _txDate = picked);
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: p.surfaceSecondary,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.border),
                    ),
                    child: Text(
                      DateFormatter.dayHeader(_txDate),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _noteCtrl,
                    style: const TextStyle(fontSize: 13),
                    decoration: const InputDecoration(
                      hintText: 'Catatan singkat (opsional)...',
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // 4x4 Calculator Numpad
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.95,
              children: [
                for (final key in [
                  '7', '8', '9', '+',
                  '4', '5', '6', '-',
                  '1', '2', '3', '*',
                  'C', '0', '000', 'DEL',
                ])
                  _NumpadButton(
                    label: key,
                    onTap: () => _tapKey(key),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            FilledButton.icon(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: p.mintContainer,
                foregroundColor: p.mintForeground,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              icon: const Icon(LucideIcons.check, size: 18),
              label: Text(
                widget.existingTx != null
                    ? 'Simpan Perubahan'
                    : 'Simpan Transaksi',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypeSegment extends StatelessWidget {
  final String label;
  final bool selected;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  const _TypeSegment({
    required this.label,
    required this.selected,
    required this.bg,
    required this.fg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pastel;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? bg : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: selected ? fg : p.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _NumpadButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _NumpadButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = context.pastel;
    final isOp = '+-*C'.contains(label);

    return Material(
      color: isOp ? p.lavenderContainer.withValues(alpha: 0.55) : p.surfaceSecondary,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Center(
          child: label == 'DEL'
              ? Icon(LucideIcons.delete, size: 18, color: p.textPrimary)
              : Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: isOp ? p.lavenderForeground : p.textPrimary,
                  ),
                ),
        ),
      ),
    );
  }
}
