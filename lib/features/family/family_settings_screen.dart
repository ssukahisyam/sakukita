import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/icons/app_icons.dart';
import '../../core/models/finance_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/sync/supabase_sync_service.dart';
import '../../core/theme/pastel_palette.dart';

class FamilySettingsScreen extends ConsumerWidget {
  const FamilySettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final p = context.pastel;
    final group = state.activeFamilyGroup;
    final user = state.currentUser;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
      children: [
        // Profil Pengguna Aktif
        if (user != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: p.resolveBadge(user.avatarPastelHex).background,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Icon(
                      LucideIcons.user,
                      size: 21,
                      color: p.resolveBadge(user.avatarPastelHex).foreground,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          user.displayName,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          user.email,
                          style: TextStyle(
                            fontSize: 12,
                            color: p.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: ctrl.signOut,
                    icon: const Icon(LucideIcons.logOut, size: 14),
                    label: const Text('Ganti Akun', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 14),

        // Kartu Grup Pasangan / Keluarga
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: group == null
                ? _buildNoGroupContent(context, ref, p)
                : _buildActiveGroupContent(context, ref, state, group, p),
          ),
        ),
        const SizedBox(height: 14),

        // Pengaturan Tema Pastel (Light / Dark / System)
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Mode Tema Pastel',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 10),
                SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(LucideIcons.sun, size: 15),
                      label: Text('Light', style: TextStyle(fontSize: 12)),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(LucideIcons.moon, size: 15),
                      label: Text('Dark', style: TextStyle(fontSize: 12)),
                    ),
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text('Otomatis', style: TextStyle(fontSize: 12)),
                    ),
                  ],
                  selected: {state.themeMode},
                  onSelectionChanged: (s) => ctrl.setThemeMode(s.first),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Kelola Kategori Kustom
        Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 6,
            ),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: p.lavenderContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                LucideIcons.shapes,
                size: 18,
                color: p.lavenderForeground,
              ),
            ),
            title: const Text(
              'Kelola Kategori Kustom',
              style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              'Tambah, ubah ikon vektor, atau sesuaikan warna pastel kategori',
              style: TextStyle(fontSize: 11.5, color: p.textSecondary),
            ),
            trailing: const Icon(LucideIcons.chevronRight, size: 18),
            onTap: () => _openManageCategoriesSheet(context, ref),
          ),
        ),
        const SizedBox(height: 14),

        // Status Penyimpanan Offline-First & Konfigurasi Cloud Supabase
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      state.isCloudConnected
                          ? LucideIcons.cloudCheck
                          : LucideIcons.database,
                      size: 18,
                      color: state.isCloudConnected
                          ? p.incomeForeground
                          : p.mintAccent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.storageLabel,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _openSupabaseConfigDialog(context, ref),
                      child: const Text(
                        'Konfigurasi Cloud',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                Text(
                  state.isCloudConnected
                      ? 'Terhubung ke Supabase (${SupabaseConfig.activeUrl}). Catatan tersinkronisasi otomatis.'
                      : 'Berjalan dalam mode Offline-First lokal penuh. Hubungkan URL & Anon Key Supabase kapan saja untuk sinkronisasi lintas HP.',
                  style: TextStyle(fontSize: 12, color: p.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNoGroupContent(
    BuildContext context,
    WidgetRef ref,
    PastelPalette p,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: p.lavenderContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                LucideIcons.users,
                size: 20,
                color: p.lavenderForeground,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Hubungkan Pasangan / Keluarga',
                    style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '100% catatan anggota otomatis terjumlah di tampilan Gabungan',
                    style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        FilledButton.icon(
          onPressed: () => _openCreateGroupDialog(context, ref),
          style: FilledButton.styleFrom(
            backgroundColor: p.mintContainer,
            foregroundColor: p.mintForeground,
            padding: const EdgeInsets.symmetric(vertical: 13),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(LucideIcons.plus, size: 16),
          label: const Text(
            'Buat Grup Keluarga Baru',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () => _openJoinGroupDialog(context, ref),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          icon: const Icon(LucideIcons.qrCode, size: 16),
          label: const Text('Gabung Pakai Kode 6-Digit / QR'),
        ),
        const SizedBox(height: 8),
        TextButton.icon(
          onPressed: () => _openAddDemoPartnerDialog(context, ref),
          icon: const Icon(LucideIcons.sparkles, size: 15),
          label: const Text(
            'Tambah Simulasi Akun Pasangan (Uji Lokal)',
            style: TextStyle(fontSize: 12),
          ),
        ),
      ],
    );
  }

  Widget _buildActiveGroupContent(
    BuildContext context,
    WidgetRef ref,
    AppState state,
    FamilyGroup group,
    PastelPalette p,
  ) {
    final members = state.familyMembers
        .where((m) => m.groupId == group.id)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    group.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Seluruh buku kas pribadi otomatis dijumlahkan penuh',
                    style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                  ),
                ],
              ),
            ),
            InkWell(
              onTap: () => _showQrInviteDialog(context, group),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: p.lavenderContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      LucideIcons.qrCode,
                      size: 14,
                      color: p.lavenderForeground,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      group.inviteCode6,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        color: p.lavenderForeground,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...members.map((m) {
          final isMe = m.userId == state.currentUser?.id;
          final badge = p.resolveBadge(m.badgeColor);
          final mName = state.memberName(m.userId);

          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: p.surfaceSecondary,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(LucideIcons.user, size: 15, color: p.textPrimary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isMe ? '$mName (Anda)' : mName,
                      style: const TextStyle(
                        fontSize: 12.5,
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
                      color: badge.background,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (!isMe) ...[
                          Icon(
                            LucideIcons.lock,
                            size: 11,
                            color: badge.foreground,
                          ),
                          const SizedBox(width: 4),
                        ],
                        Text(
                          isMe ? 'Edit Milik Sendiri' : 'Hanya Lihat',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: badge.foreground,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => _showQrInviteDialog(context, group),
              icon: const Icon(LucideIcons.qrCode, size: 14),
              label: const Text('QR & Bagikan Kode', style: TextStyle(fontSize: 12)),
            ),
            OutlinedButton.icon(
              onPressed: () => _openAddDemoPartnerDialog(context, ref),
              icon: const Icon(LucideIcons.plus, size: 14),
              label: const Text('Simulasi Anggota', style: TextStyle(fontSize: 12)),
            ),
            TextButton(
              onPressed: () =>
                  ref.read(appControllerProvider.notifier).leaveFamilyGroup(),
              child: Text(
                'Keluar Grup',
                style: TextStyle(fontSize: 12, color: p.expenseForeground),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _openCreateGroupDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final ctrl = TextEditingController(text: 'Keluarga Kita');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Buat Grup Pasangan / Keluarga',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: ctrl,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Nama Grup',
            hintText: 'Misal: Rumah Tangga Kita',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              await ref
                  .read(appControllerProvider.notifier)
                  .createFamilyGroup(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Buat Grup'),
          ),
        ],
      ),
    );
  }

  Future<void> _openJoinGroupDialog(BuildContext context, WidgetRef ref) async {
    final codeCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Gabung Grup Keluarga',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: codeCtrl,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Kode Undangan 6-Digit',
                hintText: 'Contoh: K8P4M2',
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final scanned = await _openQrScannerModal(ctx);
                if (scanned != null && scanned.isNotEmpty) {
                  codeCtrl.text = scanned;
                }
              },
              icon: const Icon(LucideIcons.scanLine, size: 16),
              label: const Text('Scan QR Code Kamera'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                await ref
                    .read(appControllerProvider.notifier)
                    .joinFamilyGroupByCode(codeCtrl.text);
                if (ctx.mounted) Navigator.pop(ctx);
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text(e.toString())),
                  );
                }
              }
            },
            child: const Text('Gabung'),
          ),
        ],
      ),
    );
  }

  Future<String?> _openQrScannerModal(BuildContext context) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SizedBox(
        height: 360,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Arahkan Kamera ke QR Undangan',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(ctx),
                    icon: const Icon(LucideIcons.x, size: 18),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: MobileScanner(
                  onDetect: (capture) {
                    final raw = capture.barcodes.firstOrNull?.rawValue;
                    if (raw != null && raw.isNotEmpty) {
                      Navigator.pop(ctx, raw);
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showQrInviteDialog(BuildContext context, FamilyGroup group) {
    final p = context.pastel;
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Undangan ${group.name}',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: QrImageView(
                data: group.inviteCode6,
                size: 180,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              group.inviteCode6,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: 3,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Bagikan kode 6-digit atau scan QR dari akun pasangan/keluarga.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: p.textSecondary),
            ),
          ],
        ),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: group.inviteCode6));
              if (ctx.mounted) {
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(content: Text('Kode undangan disalin.')),
                );
              }
            },
            icon: const Icon(LucideIcons.copy, size: 14),
            label: const Text('Salin'),
          ),
          FilledButton.icon(
            onPressed: () {
              SharePlus.instance.share(
                ShareParams(
                  text:
                      'Yuk gabung ke buku kas keluarga "${group.name}" di SakuKita! Masukkan kode undangan: ${group.inviteCode6}',
                ),
              );
            },
            icon: const Icon(LucideIcons.users, size: 14),
            label: const Text('Bagikan'),
          ),
        ],
      ),
    );
  }

  Future<void> _openAddDemoPartnerDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final nameCtrl = TextEditingController(text: 'Nisa');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Simulasi Anggota Keluarga',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        content: TextField(
          controller: nameCtrl,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Nama Pasangan / Anggota',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () async {
              await ref
                  .read(appControllerProvider.notifier)
                  .addDemoPartnerMember(nameCtrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Tambahkan'),
          ),
        ],
      ),
    );
  }

  Future<void> _openManageCategoriesSheet(
    BuildContext context,
    WidgetRef ref,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _ManageCategoriesModal(),
    );
  }

  Future<void> _openSupabaseConfigDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final urlCtrl = TextEditingController(text: SupabaseConfig.activeUrl);
    final keyCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Konfigurasi Cloud Supabase',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: urlCtrl,
              decoration: const InputDecoration(
                labelText: 'Supabase URL',
                hintText: 'https://xxxx.supabase.co',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: keyCtrl,
              decoration: const InputDecoration(
                labelText: 'Supabase Anon Key',
              ),
            ),
          ],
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
                  .configureSupabase(url: urlCtrl.text, anonKey: keyCtrl.text);
              if (ctx.mounted) {
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? 'Koneksi Supabase berhasil diaktifkan.'
                          : 'Kredensial belum valid; tetap berjalan Offline-First.',
                    ),
                  ),
                );
              }
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}

class _ManageCategoriesModal extends ConsumerStatefulWidget {
  const _ManageCategoriesModal();

  @override
  ConsumerState<_ManageCategoriesModal> createState() =>
      _ManageCategoriesModalState();
}

class _ManageCategoriesModalState
    extends ConsumerState<_ManageCategoriesModal> {
  String _kind = 'expense';

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final p = context.pastel;
    final cats = state.ownCategoriesByKind(_kind);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kategori Kustom Saya',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
              ),
              FilledButton.icon(
                onPressed: () => _editCategoryDialog(context),
                icon: const Icon(LucideIcons.plus, size: 15),
                label: const Text('Tambah', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'expense', label: Text('Pengeluaran')),
              ButtonSegment(value: 'income', label: Text('Pemasukan')),
            ],
            selected: {_kind},
            onSelectionChanged: (s) => setState(() => _kind = s.first),
          ),
          const SizedBox(height: 12),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: cats.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, idx) {
                final c = cats[idx];
                final pair = p.resolveBadge(c.colorHex);
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: p.surfaceSecondary,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: pair.background,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          AppIcons.fromKey(c.iconKey),
                          size: 17,
                          color: pair.foreground,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          c.name,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            _editCategoryDialog(context, existing: c),
                        icon: const Icon(LucideIcons.pencil, size: 15),
                        visualDensity: VisualDensity.compact,
                      ),
                      IconButton(
                        onPressed: () => ref
                            .read(appControllerProvider.notifier)
                            .deleteCategory(c),
                        icon: Icon(
                          LucideIcons.trash2,
                          size: 15,
                          color: p.expenseForeground,
                        ),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _editCategoryDialog(
    BuildContext context, {
    CategoryModel? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    String iconKey = existing?.iconKey ?? AppIcons.categoryIconKeys.first;
    String colorHex =
        existing?.colorHex ?? PastelPalette.selectablePastelHexes.first;
    final p = context.pastel;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: Text(
            existing != null ? 'Ubah Kategori' : 'Tambah Kategori',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Nama Kategori'),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: AppIcons.categoryIconKeys.map((k) {
                    final sel = iconKey == k;
                    return InkWell(
                      onTap: () => setModal(() => iconKey = k),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: sel ? p.mintContainer : p.surfaceSecondary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          AppIcons.fromKey(k),
                          size: 17,
                          color: sel ? p.mintForeground : p.textPrimary,
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  children: PastelPalette.selectablePastelHexes.map((hex) {
                    final pair = p.resolveBadge(hex);
                    final sel = colorHex == hex;
                    return InkWell(
                      onTap: () => setModal(() => colorHex = hex),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        width: 28,
                        height: 28,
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
                await ref.read(appControllerProvider.notifier).saveCategory(
                      existingId: existing?.id,
                      name: nameCtrl.text,
                      kind: _kind,
                      iconKey: iconKey,
                      colorHex: colorHex,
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
}
