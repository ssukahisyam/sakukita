import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'core/providers/app_providers.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/auth_screen.dart';
import 'features/shell/main_shell_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  LucideIcons.forceCompileTimeTreeShaking();
  runApp(const ProviderScope(child: SakuKitaApp()));
}

class SakuKitaApp extends ConsumerWidget {
  const SakuKitaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(appControllerProvider);

    return MaterialApp(
      title: 'SakuKita',
      debugShowCheckedModeBanner: false,
      themeMode: state.themeMode,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: !state.initialized
          ? const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            )
          : (state.currentUser == null
              ? const AuthScreen()
              : const MainShellScreen()),
    );
  }
}
