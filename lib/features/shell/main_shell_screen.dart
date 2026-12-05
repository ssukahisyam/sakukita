import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/theme/pastel_palette.dart';
import '../common/scope_header_bar.dart';
import '../dashboard/dashboard_screen.dart';
import '../family/family_settings_screen.dart';
import '../statistics/statistics_screen.dart';
import '../transactions/quick_add_sheet.dart';
import '../wallets/wallets_debts_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _tabIndex = 0;

  static const _pages = [
    DashboardScreen(),
    StatisticsScreen(),
    WalletsDebtsScreen(),
    FamilySettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.pastel;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                if (_tabIndex != 3) const ScopeHeaderBar(),
                Expanded(
                  child: IndexedStack(
                    index: _tabIndex,
                    children: _pages,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: SizedBox(
        width: 56,
        height: 56,
        child: FloatingActionButton(
          onPressed: () => showQuickAddTransactionSheet(context),
          elevation: 2,
          backgroundColor: p.mintContainer,
          foregroundColor: p.mintForeground,
          shape: const CircleBorder(),
          tooltip: 'Catat Transaksi Cepat',
          child: const Icon(LucideIcons.plus, size: 26),
        ),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: p.card,
          border: Border(top: BorderSide(color: p.border, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                _BottomNavItem(
                  icon: LucideIcons.house,
                  label: 'Beranda',
                  selected: _tabIndex == 0,
                  onTap: () => setState(() => _tabIndex = 0),
                ),
                _BottomNavItem(
                  icon: LucideIcons.chartPie,
                  label: 'Statistik',
                  selected: _tabIndex == 1,
                  onTap: () => setState(() => _tabIndex = 1),
                ),
                const SizedBox(width: 64), // Ruang untuk tombol (+) tengah
                _BottomNavItem(
                  icon: LucideIcons.wallet,
                  label: 'Dompet',
                  selected: _tabIndex == 2,
                  onTap: () => setState(() => _tabIndex = 2),
                ),
                _BottomNavItem(
                  icon: LucideIcons.users,
                  label: 'Keluarga',
                  selected: _tabIndex == 3,
                  onTap: () => setState(() => _tabIndex = 3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _BottomNavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = context.pastel;
    final activeColor = p.mintAccent;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 20,
              color: selected ? activeColor : p.textSecondary,
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? activeColor : p.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
