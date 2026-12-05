import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/icons/app_icons.dart';
import '../../core/models/finance_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/pastel_palette.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/report_exporter.dart';

class StatisticsScreen extends ConsumerStatefulWidget {
  const StatisticsScreen({super.key});

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen> {
  TxType _chartKind = TxType.expense;

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final p = context.pastel;

    final stats = state.categoryStats(_chartKind);
    final total = _chartKind == TxType.expense
        ? state.monthlyExpense
        : state.monthlyIncome;
    final isCombined = state.scopeMode == ScopeMode.combined;

    final chartColors = [
      p.expenseForeground,
      p.transferForeground,
      p.warningForeground,
      p.mintAccent,
      p.lavenderForeground,
      p.incomeForeground,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 110),
      children: [
        // Month Selector + Export CSV / PDF Buttons
        Row(
          children: [
            IconButton(
              onPressed: () => ctrl.changeMonth(-1),
              icon: const Icon(LucideIcons.chevronLeft, size: 18),
              visualDensity: VisualDensity.compact,
            ),
            Text(
              DateFormatter.monthYear(state.selectedMonth),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            IconButton(
              onPressed: () => ctrl.changeMonth(1),
              icon: const Icon(LucideIcons.chevronRight, size: 18),
              visualDensity: VisualDensity.compact,
            ),
            const Spacer(),
            PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'csv') {
                  await ReportExporter.exportCsv(state);
                } else {
                  await ReportExporter.exportPdf(state);
                }
              },
              itemBuilder: (_) => const [
                PopupMenuItem(
                  value: 'csv',
                  child: Row(
                    children: [
                      Icon(LucideIcons.fileSpreadsheet, size: 16),
                      SizedBox(width: 8),
                      Text('Ekspor CSV / Excel'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'pdf',
                  child: Row(
                    children: [
                      Icon(LucideIcons.fileText, size: 16),
                      SizedBox(width: 8),
                      Text('Ekspor Dokumen PDF'),
                    ],
                  ),
                ),
              ],
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: p.transferContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.download,
                      size: 13.5,
                      color: p.transferForeground,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'Ekspor CSV / PDF',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: p.transferForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Donut Chart & Category Breakdown Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                            Expanded(
                              child: GestureDetector(
                                onTap: () => setState(
                                  () => _chartKind = TxType.expense,
                                ),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: _chartKind == TxType.expense
                                        ? p.expenseContainer
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Pengeluaran',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _chartKind == TxType.expense
                                          ? p.expenseForeground
                                          : p.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            Expanded(
                              child: GestureDetector(
                                onTap: () =>
                                    setState(() => _chartKind = TxType.income),
                                child: Container(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 8),
                                  decoration: BoxDecoration(
                                    color: _chartKind == TxType.income
                                        ? p.incomeContainer
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Pemasukan',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: _chartKind == TxType.income
                                          ? p.incomeForeground
                                          : p.textSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                if (stats.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            LucideIcons.chartPie,
                            size: 28,
                            color: p.textSecondary,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Belum ada data di bulan ini',
                            style: TextStyle(
                              fontSize: 13,
                              color: p.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  SizedBox(
                    height: 190,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        PieChart(
                          PieChartData(
                            sectionsSpace: 3,
                            centerSpaceRadius: 58,
                            sections: List.generate(stats.length, (idx) {
                              final item = stats[idx];
                              final color =
                                  chartColors[idx % chartColors.length];
                              return PieChartSectionData(
                                value: item.amount.toDouble(),
                                color: color,
                                radius: 26,
                                showTitle: false,
                              );
                            }),
                          ),
                        ),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _chartKind == TxType.expense
                                  ? 'Total Keluar'
                                  : 'Total Masuk',
                              style: TextStyle(
                                fontSize: 11,
                                color: p.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              CurrencyFormatter.compactRupiah(total),
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ...List.generate(stats.length, (idx) {
                    final item = stats[idx];
                    final barColor = chartColors[idx % chartColors.length];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              Icon(
                                AppIcons.fromKey(item.category.iconKey),
                                size: 15,
                                color: barColor,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  item.category.name,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              Text(
                                '${item.percentage.toStringAsFixed(0)}% · ${CurrencyFormatter.rupiah(item.amount)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: (item.percentage / 100).clamp(0.0, 1.0),
                              minHeight: 6,
                              backgroundColor: p.surfaceSecondary,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(barColor),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ),

        // Perbandingan Antar Anggota (Khusus Mode Gabungan)
        if (isCombined) ...[
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Ringkasan Porsi Antar Anggota',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Rincian pemasukan, pengeluaran, dan saldo tiap pemilik di bulan ini.',
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                  const SizedBox(height: 14),
                  ...state.familyMemberSummaries.map((ms) {
                    final badge = p.resolveBadge(ms.badgeHex);
                    final expShare = state.monthlyExpense <= 0
                        ? 0
                        : ((ms.monthlyExpense / state.monthlyExpense) * 100)
                            .round();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          color: badge.background,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      LucideIcons.user,
                                      size: 14,
                                      color: badge.foreground,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      ms.profile.displayName,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: badge.foreground,
                                      ),
                                    ),
                                  ],
                                ),
                                Text(
                                  '$expShare% porsi keluar',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: badge.foreground,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Masuk: ${CurrencyFormatter.compactRupiah(ms.monthlyIncome)}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: badge.foreground,
                                  ),
                                ),
                                Text(
                                  'Keluar: ${CurrencyFormatter.compactRupiah(ms.monthlyExpense)}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: badge.foreground,
                                  ),
                                ),
                                Text(
                                  'Saldo: ${CurrencyFormatter.compactRupiah(ms.totalBalance)}',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: badge.foreground,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
