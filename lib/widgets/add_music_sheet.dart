import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../providers/library_provider.dart';
import 'common.dart';

Future<void> showAddMusicSheet(BuildContext context) {
  return showNocturneSheet<void>(context, (_) => const _AddMusicSheet());
}

class _AddMusicSheet extends ConsumerWidget {
  const _AddMusicSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final importer = ref.read(importControllerProvider.notifier);

    Widget option(
      IconData icon,
      String title,
      String subtitle,
      VoidCallback run,
    ) {
      return ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        onTap: () {
          // Close first: progress is shown by the banner in the app shell.
          Navigator.pop(context);
          run();
        },
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.l),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SheetTitle(
              'Add music',
              subtitle: AppConstants.supportedExtensions
                  .map((e) => e.toUpperCase())
                  .join(', '),
            ),
            option(
              Icons.audio_file_outlined,
              'Choose files',
              'Pick one or several tracks',
              importer.importFiles,
            ),
            option(
              Icons.folder_open_rounded,
              'Import a folder',
              'Add every track inside, including subfolders',
              importer.importFolder,
            ),
            const SizedBox(height: AppSpace.m),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpace.page),
              child: Text(
                'Files are copied into the app. Nothing leaves your device.',
                textAlign: TextAlign.center,
                style: AppType.meta,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thin progress strip shown above the mini player while importing.
class ImportBanner extends ConsumerWidget {
  const ImportBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(importControllerProvider);
    // AnimatedSwitcher keeps the old strip on screen while it collapses;
    // AnimatedSize removed its content at once and left an empty gap.
    return AnimatedSwitcher(
      duration: AppMotion.medium,
      switchInCurve: AppMotion.enter,
      switchOutCurve: AppMotion.enter.flipped,
      transitionBuilder: (child, animation) => SizeTransition(
        sizeFactor: animation,
        axisAlignment: -1,
        child: FadeTransition(opacity: animation, child: child),
      ),
      child: !s.busy
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.page,
                AppSpace.s,
                AppSpace.page,
                AppSpace.xs,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.total == 0
                        ? 'Importing...'
                        : 'Importing ${s.done} of ${s.total}',
                    style: AppType.meta,
                  ),
                  const SizedBox(height: AppSpace.s),
                  LinearProgressIndicator(
                    value: s.total == 0 ? null : s.done / s.total,
                    minHeight: 2,
                  ),
                ],
              ),
            ),
    );
  }
}
