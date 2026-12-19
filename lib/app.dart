import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:permission_handler/permission_handler.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'providers/app_providers.dart';
import 'providers/library_provider.dart';
import 'providers/player_provider.dart';
import 'providers/playlist_provider.dart';
import 'screens/main_shell.dart';

final messengerKey = GlobalKey<ScaffoldMessengerState>();

class NocturneApp extends ConsumerStatefulWidget {
  const NocturneApp({super.key});

  @override
  ConsumerState<NocturneApp> createState() => _NocturneAppState();
}

class _NocturneAppState extends ConsumerState<NocturneApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  Future<void> _bootstrap() async {
    ref.read(libraryProvider.notifier).checkFiles();
    await ref
        .read(playlistProvider.notifier)
        .pruneMissing(ref.read(songsByIdProvider).keys.toSet());
    await ref.read(playerControllerProvider).init();
    if (Platform.isAndroid) {
      // Android 13+ needs this for the media notification to be visible.
      try {
        await Permission.notification.request();
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<UiMessage?>(uiMessageProvider, (_, m) {
      if (m == null) return;
      messengerKey.currentState
        ?..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(m.text), duration: const Duration(seconds: 3)),
        );
    });

    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      scaffoldMessengerKey: messengerKey,
      home: const MainShell(),
    );
  }
}
