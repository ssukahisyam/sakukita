import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/providers/app_providers.dart';
import '../../core/sync/supabase_sync_service.dart';
import '../../core/theme/pastel_palette.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _isRegister = true;
  bool _loading = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    final name = _nameCtrl.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      _showMsg('Masukkan alamat email yang valid.');
      return;
    }
    if (SupabaseConfig.isConnected && pass.length < 6) {
      _showMsg('Kata sandi minimal 6 karakter.');
      return;
    }

    setState(() => _loading = true);
    try {
      await ref.read(appControllerProvider.notifier).signInOrRegister(
            email: email,
            password: pass.isEmpty ? 'offline123' : pass,
            displayName: name,
            isRegister: _isRegister,
          );
    } catch (e) {
      _showMsg(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showMsg(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _openSupabaseSetupDialog() async {
    final urlCtrl = TextEditingController(text: SupabaseConfig.activeUrl);
    final keyCtrl = TextEditingController();
    final p = context.pastel;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Koneksi Cloud Supabase',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Opsional: Masukkan Project URL & Anon Key Supabase untuk mengaktifkan sinkronisasi cloud antar HP pasangan/keluarga.',
                style: TextStyle(fontSize: 12, color: p.textSecondary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: urlCtrl,
                decoration: const InputDecoration(
                  labelText: 'Supabase Project URL',
                  hintText: 'https://xxxx.supabase.co',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: keyCtrl,
                decoration: const InputDecoration(
                  labelText: 'Supabase Anon Public Key',
                  hintText: 'eyJhbGciOiJIUzI1NiIs...',
                ),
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
              final ok = await ref
                  .read(appControllerProvider.notifier)
                  .configureSupabase(
                    url: urlCtrl.text,
                    anonKey: keyCtrl.text,
                  );
              if (ctx.mounted) Navigator.pop(ctx);
              _showMsg(
                ok
                    ? 'Terhubung ke Supabase Cloud.'
                    : 'Tetap dalam mode Offline-First Lokal.',
              );
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final p = context.pastel;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: state.isCloudConnected
                              ? p.incomeContainer
                              : p.surfaceSecondary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              state.isCloudConnected
                                  ? LucideIcons.cloudCheck
                                  : LucideIcons.database,
                              size: 14,
                              color: state.isCloudConnected
                                  ? p.incomeForeground
                                  : p.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              state.isCloudConnected
                                  ? 'Supabase Cloud Aktif'
                                  : 'Offline-First Siap Pakai',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: state.isCloudConnected
                                    ? p.incomeForeground
                                    : p.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => ref
                            .read(appControllerProvider.notifier)
                            .toggleQuickTheme(),
                        icon: Icon(
                          p.isDark ? LucideIcons.sun : LucideIcons.moon,
                          size: 19,
                        ),
                        tooltip: 'Ganti Tema Pastel',
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: p.mintContainer,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        LucideIcons.wallet,
                        size: 26,
                        color: p.mintForeground,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'SakuKita',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                      color: p.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Catat keuangan harian dalam 3 detik. Simpel untuk pribadi, otomatis terjumlah saat terhubung pasangan atau keluarga.',
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: p.surfaceSecondary,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _AuthTabChip(
                                    label: 'Akun Baru',
                                    selected: _isRegister,
                                    onTap: () =>
                                        setState(() => _isRegister = true),
                                  ),
                                ),
                                Expanded(
                                  child: _AuthTabChip(
                                    label: 'Masuk',
                                    selected: !_isRegister,
                                    onTap: () =>
                                        setState(() => _isRegister = false),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          if (_isRegister) ...[
                            TextField(
                              controller: _nameCtrl,
                              textCapitalization: TextCapitalization.words,
                              decoration: const InputDecoration(
                                labelText: 'Nama Panggilan',
                                hintText: 'Misal: Budi / Nisa',
                                prefixIcon: Icon(LucideIcons.user, size: 18),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: const InputDecoration(
                              labelText: 'Alamat Email',
                              hintText: 'nama@email.com',
                              prefixIcon:
                                  Icon(LucideIcons.receiptText, size: 18),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _passCtrl,
                            obscureText: true,
                            decoration: InputDecoration(
                              labelText: state.isCloudConnected
                                  ? 'Kata Sandi'
                                  : 'Kata Sandi (Opsional saat Offline)',
                              prefixIcon: const Icon(LucideIcons.lock, size: 18),
                            ),
                          ),
                          const SizedBox(height: 18),
                          FilledButton.icon(
                            onPressed: _loading ? null : _submit,
                            style: FilledButton.styleFrom(
                              backgroundColor: p.mintContainer,
                              foregroundColor: p.mintForeground,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: Icon(
                              _loading
                                  ? LucideIcons.cloudUpload
                                  : LucideIcons.check,
                              size: 18,
                            ),
                            label: Text(
                              _loading
                                  ? 'Memproses...'
                                  : (_isRegister
                                      ? 'Mulai Catat Sekarang'
                                      : 'Masuk ke Buku Kas'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          if (state.isCloudConnected) ...[
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: () async {
                                try {
                                  await ref
                                      .read(appControllerProvider.notifier)
                                      .signInWithGoogle();
                                } catch (e) {
                                  _showMsg(e.toString());
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              icon: const Icon(LucideIcons.sparkles, size: 16),
                              label: const Text('Masuk dengan Google'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (state.profiles.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    Text(
                      'Akun Tersimpan di Perangkat Ini',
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
                      children: state.profiles.map((prof) {
                        final badge = p.resolveBadge(prof.avatarPastelHex);
                        return ActionChip(
                          avatar: Icon(
                            LucideIcons.user,
                            size: 14,
                            color: badge.foreground,
                          ),
                          backgroundColor: badge.background,
                          side: BorderSide.none,
                          label: Text(
                            '${prof.displayName} (${prof.email})',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: badge.foreground,
                            ),
                          ),
                          onPressed: () => ref
                              .read(appControllerProvider.notifier)
                              .switchLocalAccount(prof.id),
                        );
                      }).toList(),
                    ),
                  ],
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: _openSupabaseSetupDialog,
                    icon: Icon(
                      LucideIcons.database,
                      size: 15,
                      color: p.textSecondary,
                    ),
                    label: Text(
                      'Atur Koneksi Cloud Supabase',
                      style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuthTabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _AuthTabChip({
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
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? p.card : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? p.textPrimary : p.textSecondary,
          ),
        ),
      ),
    );
  }
}
