import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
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
        padding: const EdgeInsets.only(bottom: AppSpace.xl),
        children: [
          const ScreenHeader(title: 'Settings'),
          const _Label('Playback'),
          SwitchListTile(
            title: const Text('Resume last session'),
            subtitle: const Text(
              'Reload the last queue and position on launch',
            ),
            value: settings.resumeOnLaunch,
            onChanged: (v) =>
                notifier.update(settings.copyWith(resumeOnLaunch: v)),
          ),
          SwitchListTile(
            title: const Text('Previous restarts the track'),
            subtitle: const Text(
              'After 3 seconds, Previous jumps to the start first',
            ),
            value: settings.previousRestartsTrack,
            onChanged: (v) =>
                notifier.update(settings.copyWith(previousRestartsTrack: v)),
          ),
          const _Caption('Skip interval'),
          _Chips(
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
          const SizedBox(height: AppSpace.l),
          const Divider(),
          const _Label('Sleep timer'),
          const _Caption('Default duration'),
          _Chips(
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
            title: const Text('Fade out before stopping'),
            value: settings.sleepFadeOut,
            onChanged: (v) =>
                notifier.update(settings.copyWith(sleepFadeOut: v)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    timer.active ? 'A timer is running' : 'No timer running',
                    style: TextStyle(
                      color: timer.active
                          ? AppColors.accent
                          : AppColors.textSecondary,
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
          ),
          const SizedBox(height: AppSpace.l),
          const Divider(),
          const _Label('About'),
          ListTile(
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
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.page,
      AppSpace.l,
      AppSpace.page,
      AppSpace.xs,
    ),
    child: Text(text, style: AppType.section),
  );
}

class _Caption extends StatelessWidget {
  const _Caption(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      AppSpace.page,
      AppSpace.m,
      AppSpace.page,
      AppSpace.s,
    ),
    child: Text(text, style: AppType.rowTitle),
  );
}

class _Chips extends StatelessWidget {
  const _Chips({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
    child: Wrap(
      spacing: AppSpace.s,
      runSpacing: AppSpace.s,
      children: children,
    ),
  );
}
