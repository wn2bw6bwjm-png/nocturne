import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/format.dart';
import '../providers/app_providers.dart';
import '../providers/player_provider.dart';
import 'common.dart';

Future<void> showSleepTimerSheet(BuildContext context) {
  return showNocturneSheet<void>(context, (_) => const _SleepTimerSheet());
}

class _SleepTimerSheet extends ConsumerWidget {
  const _SleepTimerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timer = ref.watch(sleepTimerProvider);
    final notifier = ref.read(sleepTimerProvider.notifier);
    final defaultMin = ref.watch(settingsProvider).sleepDefaultMinutes;

    String status() {
      if (timer.endOfTrack) return 'Stops at the end of this track';
      final r = timer.remaining;
      return r == null
          ? 'Music will pause by itself'
          : 'Pausing in ${formatDuration(r)}';
    }

    void start(Duration d) {
      notifier.start(d);
      Navigator.pop(context);
      ref.read(uiMessageProvider.notifier).state = UiMessage(
        'Sleep timer set for ${d.inMinutes} min',
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Sleep timer',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                status(),
                style: TextStyle(
                  color: timer.active ? AppColors.accent : AppColors.textMuted,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final m in AppConstants.sleepPresetsMinutes)
                  PillButton(
                    label: '$m min',
                    selected: m == defaultMin && !timer.active,
                    onTap: () => start(Duration(minutes: m)),
                  ),
                PillButton(
                  label: 'End of track',
                  icon: Icons.music_note_rounded,
                  selected: timer.endOfTrack,
                  onTap: () {
                    notifier.startEndOfTrack();
                    Navigator.pop(context);
                    ref.read(uiMessageProvider.notifier).state = UiMessage(
                      'Will stop after this track',
                    );
                  },
                ),
              ],
            ),
            if (timer.active) ...[
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () {
                    notifier.cancel();
                    Navigator.pop(context);
                  },
                  icon: const Icon(Icons.timer_off_outlined),
                  label: const Text('Turn off timer'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
