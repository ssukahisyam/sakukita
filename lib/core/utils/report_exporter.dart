import 'dart:convert';
import 'dart:typed_data';

import 'package:csv/csv.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../models/finance_models.dart';
import '../providers/app_providers.dart';
import 'formatters.dart';

class ReportExporter {
  const ReportExporter._();

  static Future<void> exportCsv(AppState state) async {
    final scopeTitle =
        state.scopeMode == ScopeMode.combined ? 'Gabungan' : 'Pribadi';
    final monthStr = DateFormatter.monthYear(state.selectedMonth);
    final txs = state.monthlyScopeTransactions;

    final rows = <List<dynamic>>[
      [
        'Tanggal',
        'Jenis',
        'Kategori',
        'Catatan',
        'Dompet',
        'Dicatat Oleh',
        'Nominal (Rp)',
      ],
      ...txs.map((t) {
        final catName = t.txType == TxType.transfer
            ? 'Transfer'
            : (state.categoryById(t.categoryId)?.name ?? 'Lainnya');
        final walletName = state.walletById(t.walletId)?.name ?? '-';
        final ownerName = state.memberName(t.userId);
        final jenisLabel = t.txType == TxType.income
            ? 'Pemasukan'
            : t.txType == TxType.expense
                ? 'Pengeluaran'
                : t.txType == TxType.transfer
                    ? 'Transfer'
                    : 'Penyesuaian Utang';
        return [
          DateFormatter.shortDate(t.txDate),
          jenisLabel,
          catName,
          t.note,
          walletName,
          ownerName,
          t.amount,
        ];
      }),
    ];

    final csvContent = excel.encode(rows);
    final bytes = Uint8List.fromList(utf8.encode(csvContent));
    final safeFile =
        'SakuKita_${scopeTitle}_${monthStr.replaceAll(' ', '_')}.csv';

    final xFile = XFile.fromData(
      bytes,
      mimeType: 'text/csv',
      name: safeFile,
    );

    await SharePlus.instance.share(
      ShareParams(
        files: [xFile],
        subject: 'Laporan Keuangan $scopeTitle — $monthStr',
        text: 'Rekap pembukuan SakuKita ($scopeTitle) periode $monthStr.',
      ),
    );
  }

  static Future<void> exportPdf(AppState state) async {
    final scopeTitle = state.scopeMode == ScopeMode.combined
        ? 'Gabungan Keluarga'
        : 'Buku Pribadi';
    final monthStr = DateFormatter.monthYear(state.selectedMonth);
    final txs = state.monthlyScopeTransactions;

    final doc = pw.Document();

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'SakuKita — Laporan Keuangan',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Mode: $scopeTitle  |  Periode: $monthStr',
                    style: const pw.TextStyle(
                      fontSize: 11,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
              pw.Container(
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: pw.BoxDecoration(
                  color: PdfColors.teal50,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Text(
                  'Saldo: ${CurrencyFormatter.rupiah(state.activeTotalBalance)}',
                  style: pw.TextStyle(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.teal900,
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 16),
          pw.Row(
            children: [
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Total Pemasukan',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        CurrencyFormatter.rupiah(state.monthlyIncome),
                        style: pw.TextStyle(
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.teal800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Expanded(
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(10),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey300),
                    borderRadius: pw.BorderRadius.circular(8),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Total Pengeluaran',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 3),
                      pw.Text(
                        CurrencyFormatter.rupiah(state.monthlyExpense),
                        style: pw.TextStyle(
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.red800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          pw.SizedBox(height: 18),
          pw.TableHelper.fromTextArray(
            headerStyle: pw.TextStyle(
              fontSize: 9.5,
              fontWeight: pw.FontWeight.bold,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            headers: [
              'Tanggal',
              'Jenis',
              'Kategori / Catatan',
              'Dompet',
              'Pencatat',
              'Nominal',
            ],
            data: txs.map((t) {
              final catName =
                  state.categoryById(t.categoryId)?.name ?? 'Transaksi';
              final desc = t.note.isNotEmpty ? '$catName - ${t.note}' : catName;
              final wName = state.walletById(t.walletId)?.name ?? '-';
              final jenis = t.txType == TxType.income
                  ? 'Masuk'
                  : t.txType == TxType.expense
                      ? 'Keluar'
                      : 'Transfer';
              return [
                DateFormatter.shortDate(t.txDate),
                jenis,
                desc,
                wName,
                state.memberName(t.userId),
                CurrencyFormatter.rupiah(t.amount.abs()),
              ];
            }).toList(),
          ),
        ],
      ),
    );

    final pdfBytes = await doc.save();
    final filename =
        'SakuKita_${scopeTitle.replaceAll(' ', '_')}_${monthStr.replaceAll(' ', '_')}.pdf';
    await Printing.sharePdf(bytes: pdfBytes, filename: filename);
  }
}
