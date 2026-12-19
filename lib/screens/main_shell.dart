import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../providers/app_providers.dart';
import '../widgets/add_music_sheet.dart';
import '../widgets/bottom_navigation.dart';
import '../widgets/mini_player.dart';
import 'home/home_screen.dart';
import 'library/library_screen.dart';
import 'playlists/playlists_screen.dart';
import 'settings/settings_screen.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  @override
  Widget build(BuildContext context) {
    final index = ref.watch(navIndexProvider);

    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(navIndexProvider.notifier).state = 0;
      },
      child: Scaffold(
        body: _FadeIndexedStack(
          index: index,
          children: const [
            HomeScreen(),
            LibraryScreen(),
            PlaylistsScreen(),
            SettingsScreen(),
          ],
        ),
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ImportBanner(),
            const MiniPlayer(),
            NocturneBottomNav(
              index: index,
              onChanged: (i) {
                ref.read(navIndexProvider.notifier).state = i;
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Like [IndexedStack] (every tab keeps its state and scroll position) but
/// tabs cross-fade instead of switching instantly.
class _FadeIndexedStack extends StatelessWidget {
  const _FadeIndexedStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < children.length; i++)
          IgnorePointer(
            ignoring: i != index,
            child: ExcludeSemantics(
              excluding: i != index,
              child: AnimatedOpacity(
                opacity: i == index ? 1 : 0,
                duration: AppMotion.fadeThrough,
                curve: i == index ? AppMotion.fadeIn : AppMotion.fadeOut,
                child: TickerMode(enabled: i == index, child: children[i]),
              ),
            ),
          ),
      ],
    );
  }
}
