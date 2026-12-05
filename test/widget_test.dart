import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakukita/core/models/finance_models.dart';
import 'package:sakukita/core/providers/app_providers.dart';
import 'package:sakukita/core/sync/supabase_sync_service.dart';
import 'package:sakukita/core/utils/formatters.dart';
import 'package:sakukita/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SupabaseConfig.disableForTests = true;
    GoogleFonts.config.allowRuntimeFetching = false;
    SharedPreferences.setMockInitialValues({});
  });

  test('CalculatorEvaluator menghitung operasi numpad cepat dengan akurat', () {
    expect(CalculatorEvaluator.evaluate('15000+20000'), 35000);
    expect(CalculatorEvaluator.evaluate('100000-25000+5000'), 80000);
    expect(CalculatorEvaluator.evaluate('12000*3'), 36000);
    expect(CalculatorEvaluator.evaluate('25000+'), 25000);
  });

  test(
    'Alur Pribadi vs Gabungan 100%, Transfer anti-duplikasi, Utang, & Kunci Hanya-Lihat',
    () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final ctrl = container.read(appControllerProvider.notifier);
      await ctrl.initialize();

      // 1. Registrasi Akun Utama -> Otomatis punya 1 dompet default "Tunai"
      await ctrl.signInOrRegister(
        email: 'budi@sakukita.id',
        password: 'password123',
        displayName: 'Budi',
        isRegister: true,
      );

      var state = container.read(appControllerProvider);
      expect(state.currentUser?.displayName, 'Budi');
      expect(state.ownWallets.length, 1);
      expect(state.ownWallets.first.name, 'Tunai');

      final tunaiId = state.ownWallets.first.id;
      final incomeCatId = state.ownCategoriesByKind('income').first.id;
      final expenseCatId = state.ownCategoriesByKind('expense').first.id;

      // 2. Catat Pemasukan Rp 5.000.000 & Pengeluaran Rp 200.000
      await ctrl.addTransaction(
        txType: TxType.income,
        amount: 5000000,
        walletId: tunaiId,
        categoryId: incomeCatId,
        note: 'Gaji Budi',
      );
      await ctrl.addTransaction(
        txType: TxType.expense,
        amount: 200000,
        walletId: tunaiId,
        categoryId: expenseCatId,
        note: 'Makan Malam',
      );

      state = container.read(appControllerProvider);
      expect(state.activeTotalBalance, 4800000);
      expect(state.monthlyIncome, 5000000);
      expect(state.monthlyExpense, 200000);

      // 3. Tambah dompet kedua "BCA" & Transfer Rp 1.000.000 -> Saldo total tetap 4.800.000, arus kas tidak ganda
      await ctrl.saveWallet(
        name: 'BCA',
        walletType: 'Bank',
        initialBalance: 0,
        colorHex: '#D0EBFF',
        iconKey: 'landmark',
      );
      state = container.read(appControllerProvider);
      final bcaId = state.ownWallets.firstWhere((w) => w.name == 'BCA').id;

      await ctrl.addTransaction(
        txType: TxType.transfer,
        amount: 1000000,
        walletId: tunaiId,
        toWalletId: bcaId,
      );

      state = container.read(appControllerProvider);
      expect(state.walletCurrentBalance(tunaiId), 3800000);
      expect(state.walletCurrentBalance(bcaId), 1000000);
      expect(state.activeTotalBalance, 4800000);
      expect(state.monthlyIncome, 5000000);
      expect(state.monthlyExpense, 200000);

      // 4. Catat Piutang Rp 300.000 dengan saklar "Sesuaikan saldo dompet" aktif
      await ctrl.addDebt(
        kind: DebtKind.receivable,
        personName: 'Raka',
        totalAmount: 300000,
        adjustWallet: true,
        walletId: bcaId,
      );
      state = container.read(appControllerProvider);
      expect(state.walletCurrentBalance(bcaId), 700000);
      expect(state.activeTotalBalance, 4500000);

      // 5. Hubungkan Pasangan ("Nisa") -> Mode Gabungan otomatis menjumlahkan 100%
      await ctrl.addDemoPartnerMember('Nisa');
      state = container.read(appControllerProvider);
      expect(state.scopeMode, ScopeMode.combined);
      // Saldo Nisa = 1.200.000 + 4.500.000 - 165.000 = 5.535.000
      // Total Gabungan = 4.500.000 + 5.535.000 = 10.035.000
      expect(state.activeTotalBalance, 10035000);
      expect(state.monthlyIncome, 9500000);
      expect(state.monthlyExpense, 365000);

      // Pindah ke mode Pribadi -> Hanya menampilkan buku kas Budi
      ctrl.setScopeMode(ScopeMode.personal);
      state = container.read(appControllerProvider);
      expect(state.activeTotalBalance, 4500000);
      expect(state.monthlyIncome, 5000000);
      expect(state.monthlyExpense, 200000);

      // 6. Hak Akses Aman: Budi TIDAK BISA menghapus transaksi milik Nisa
      ctrl.setScopeMode(ScopeMode.combined);
      state = container.read(appControllerProvider);
      final partnerTx = state.monthlyScopeTransactions.firstWhere(
        (t) => !state.isOwnRecord(t.userId),
      );
      expect(
        () => ctrl.deleteTransaction(partnerTx),
        throwsA(isA<StateError>()),
      );
    },
  );

  testWidgets('SakuKitaApp menampilkan layar login berdesain bersih saat awal',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: SakuKitaApp()));
    await tester.pumpAndSettle();

    expect(find.text('SakuKita'), findsOneWidget);
    expect(find.text('Mulai Catat Sekarang'), findsOneWidget);
  });
}
