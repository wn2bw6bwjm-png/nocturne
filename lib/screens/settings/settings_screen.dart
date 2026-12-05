import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/color_ext.dart';
import '../../providers/app_providers.dart';
import '../../providers/player_provider.dart';
import '../../widgets/common.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final timer = ref.watch(sleepTimerProvider);

    void say(String t) =>
        ref.read(uiMessageProvider.notifier).state = UiMessage(t);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        children: [
          const SizedBox(height: 4),

          const _Label('Playback'),
          _Card(
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Resume last session'),
                subtitle: const Text(
                  'Reload the last queue and position on launch',
                  style: TextStyle(color: AppColors.textMuted),
                ),
                value: settings.resumeOnLaunch,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(resumeOnLaunch: v)),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Previous restarts the track'),
                subtitle: const Text(
                  'After 3 seconds, Previous jumps to the start first',
                  style: TextStyle(color: AppColors.textMuted),
                ),
                value: settings.previousRestartsTrack,
                onChanged: (v) => notifier.update(
                  settings.copyWith(previousRestartsTrack: v),
                ),
              ),
              const SizedBox(height: 6),
              const Text('Skip interval'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in AppConstants.skipOptionsSeconds)
                    PillButton(
                      label: '${s}s',
                      selected: settings.skipSeconds == s,
                      onTap: () =>
                          notifier.update(settings.copyWith(skipSeconds: s)),
                    ),
                ],
              ),
            ],
          ),

          const _Label('Sleep timer'),
          _Card(
            children: [
              const Text('Default duration'),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in AppConstants.sleepPresetsMinutes)
                    PillButton(
                      label: '$m min',
                      selected: settings.sleepDefaultMinutes == m,
                      onTap: () => notifier.update(
                        settings.copyWith(sleepDefaultMinutes: m),
                      ),
                    ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Fade out before stopping'),
                value: settings.sleepFadeOut,
                onChanged: (v) =>
                    notifier.update(settings.copyWith(sleepFadeOut: v)),
              ),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      timer.active ? 'A timer is running' : 'No timer running',
                      style: TextStyle(
                        color: timer.active
                            ? AppColors.accent
                            : AppColors.textMuted,
                      ),
                    ),
                  ),
                  if (timer.active)
                    TextButton(
                      onPressed: ref.read(sleepTimerProvider.notifier).cancel,
                      child: const Text('Turn off'),
                    )
                  else
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40),
                      ),
                      onPressed: () {
                        ref
                            .read(sleepTimerProvider.notifier)
                            .start(
                              Duration(minutes: settings.sleepDefaultMinutes),
                            );
                        say(
                          'Sleep timer set for ${settings.sleepDefaultMinutes} min',
                        );
                      },
                      child: Text('Start ${settings.sleepDefaultMinutes} min'),
                    ),
                ],
              ),
            ],
          ),

          const _Label('About'),
          _Card(
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.description_outlined),
                title: const Text('Open source licences'),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: AppConstants.appName,
                  applicationVersion: AppConstants.version,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 26, 0, 10),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: .2,
        color: AppColors.accent,
      ),
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: AppColors.divider.withOpacity(0.65)),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
}
