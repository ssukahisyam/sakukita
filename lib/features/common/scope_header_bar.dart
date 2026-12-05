import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/models/finance_models.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/pastel_palette.dart';

class ScopeHeaderBar extends ConsumerWidget {
  const ScopeHeaderBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final p = context.pastel;
    final isCombined = state.scopeMode == ScopeMode.combined;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
      child: Row(
        children: [
          // Segmented Pill Switcher: [ Pribadi | Gabungan ]
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: p.surfaceSecondary,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: p.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ScopePillItem(
                  icon: LucideIcons.user,
                  label: 'Pribadi',
                  selected: !isCombined,
                  activeBg: p.mintContainer,
                  activeFg: p.mintForeground,
                  inactiveFg: p.textSecondary,
                  onTap: () => ctrl.setScopeMode(ScopeMode.personal),
                ),
                _ScopePillItem(
                  icon: LucideIcons.users,
                  label: 'Gabungan',
                  selected: isCombined,
                  activeBg: p.isDark
                      ? const Color(0xFFB5AAFA)
                      : p.lavenderContainer,
                  activeFg:
                      p.isDark ? const Color(0xFF191530) : p.lavenderForeground,
                  inactiveFg: p.textSecondary,
                  onTap: () => ctrl.setScopeMode(ScopeMode.combined),
                ),
              ],
            ),
          ),
          const Spacer(),
          // Cloud / Offline-First indicator
          GestureDetector(
            onTap: () => ctrl.triggerSync(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: state.isCloudConnected
                    ? p.incomeContainer
                    : p.surfaceSecondary,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    state.isCloudConnected
                        ? (state.pendingSyncCount > 0
                            ? LucideIcons.cloudUpload
                            : LucideIcons.cloudCheck)
                        : LucideIcons.database,
                    size: 13,
                    color: state.isCloudConnected
                        ? p.incomeForeground
                        : p.textSecondary,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    state.isCloudConnected
                        ? (state.pendingSyncCount > 0
                            ? '${state.pendingSyncCount} Antre'
                            : 'Sinkron')
                        : 'Lokal',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: state.isCloudConnected
                          ? p.incomeForeground
                          : p.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Light / Dark Pastel Quick Switcher
          InkWell(
            onTap: ctrl.toggleQuickTheme,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: p.card,
                shape: BoxShape.circle,
                border: Border.all(color: p.border),
              ),
              child: Icon(
                p.isDark ? LucideIcons.sun : LucideIcons.moon,
                size: 16,
                color: p.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScopePillItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final Color activeBg;
  final Color activeFg;
  final Color inactiveFg;
  final VoidCallback onTap;

  const _ScopePillItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.activeBg,
    required this.activeFg,
    required this.inactiveFg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13.5, color: selected ? activeFg : inactiveFg),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected ? activeFg : inactiveFg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
