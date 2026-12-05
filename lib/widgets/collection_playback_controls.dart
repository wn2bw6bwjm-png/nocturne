import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../models/song.dart';
import '../providers/player_provider.dart';

/// Playback actions for a library collection or playlist. The primary action
/// becomes Pause when this exact collection is the active queue.
class CollectionPlaybackControls extends ConsumerWidget {
  const CollectionPlaybackControls({
    super.key,
    required this.songs,
    this.centered = true,
    this.compact = false,
  });

  final List<Song> songs;
  final bool centered;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(playerControllerProvider);
    final current = ref.watch(currentSongProvider);
    final playing = ref.watch(isPlayingProvider);
    final shuffle = ref.watch(shuffleEnabledProvider);
    final queue = ref.watch(queueStreamProvider).valueOrNull ?? const [];
    final ids = songs.map((song) => song.id).toSet();
    final activeQueue = songs.isNotEmpty &&
        queue.length == ids.length &&
        queue.every((item) => ids.contains(item.id));
    final active = activeQueue && current != null && ids.contains(current.id);
    final pause = active && playing;

    if (compact) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton.filledTonal(
            tooltip: shuffle && activeQueue ? 'Turn shuffle off' : 'Shuffle',
            style: IconButton.styleFrom(
              backgroundColor: AppColors.card,
              foregroundColor: shuffle && activeQueue
                  ? AppColors.accent
                  : AppColors.text,
            ),
            onPressed: songs.isEmpty
                ? null
                : () => activeQueue && shuffle
                    ? controller.toggleShuffle()
                    : controller.playSongs(songs, shuffle: true),
            icon: const Icon(Icons.shuffle_rounded),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            tooltip: pause ? 'Pause' : 'Play all',
            style: IconButton.styleFrom(
              backgroundColor: AppColors.accent,
              foregroundColor: AppColors.onAccent,
            ),
            onPressed: songs.isEmpty
                ? null
                : () => active
                    ? controller.togglePlay()
                    : controller.playSongs(songs),
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Icon(
                pause ? Icons.pause_rounded : Icons.play_arrow_rounded,
                key: ValueKey(pause),
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisAlignment:
          centered ? MainAxisAlignment.center : MainAxisAlignment.start,
      children: [
        FilledButton.icon(
          onPressed: songs.isEmpty
              ? null
              : () => active
                  ? controller.togglePlay()
                  : controller.playSongs(songs),
          icon: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Icon(
              pause ? Icons.pause_rounded : Icons.play_arrow_rounded,
              key: ValueKey(pause),
            ),
          ),
          label: AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: Text(pause ? 'Pause' : 'Play', key: ValueKey(pause)),
          ),
        ),
        const SizedBox(width: 10),
        OutlinedButton.icon(
          onPressed: songs.isEmpty
              ? null
              : () => activeQueue && shuffle
                  ? controller.toggleShuffle()
                  : controller.playSongs(songs, shuffle: true),
          style: OutlinedButton.styleFrom(
            foregroundColor: shuffle && activeQueue
                ? AppColors.accent
                : null,
          ),
          icon: Icon(
            Icons.shuffle_rounded,
            color: shuffle && activeQueue ? AppColors.accent : null,
          ),
          label: const Text('Shuffle'),
        ),
      ],
    );
  }
}
