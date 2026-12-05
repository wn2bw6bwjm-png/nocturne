import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/format.dart';
import '../models/song.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import 'album_art.dart';
import 'common.dart';

Future<void> showQueueSheet(BuildContext context) {
  return showNocturneSheet<void>(context, (_) => const _QueueSheet());
}

class _QueueSheet extends ConsumerWidget {
  const _QueueSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(queueStreamProvider).valueOrNull ?? const [];
    final byId = ref.watch(songsByIdProvider);
    final index = ref.watch(playbackStateProvider).valueOrNull?.queueIndex;
    final shuffle = ref.watch(shuffleEnabledProvider);
    final controller = ref.read(playerControllerProvider);

    final songs = <Song?>[for (final i in items) byId[i.id]];

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.78,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 12, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Queue',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '${plural(items.length, 'track')}${shuffle ? ', shuffled' : ''}',
                        style: const TextStyle(color: AppColors.textMuted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: items.isEmpty
                ? const EmptyState(
                    icon: Icons.queue_music_rounded,
                    title: 'Queue is empty',
                    message: 'Play something and it will show up here.',
                  )
                : ReorderableListView.builder(
                    buildDefaultDragHandles: false,
                    padding: const EdgeInsets.only(bottom: 24),
                    itemCount: items.length,
                    onReorder: controller.moveQueueItem,
                    itemBuilder: (context, i) {
                      final song = songs[i];
                      final current = i == index;
                      if (song == null) {
                        return SizedBox.shrink(key: ValueKey('gone-$i'));
                      }
                      return Dismissible(
                        key: ValueKey('q-$i-${song.id}'),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          color: AppColors.danger.withAlpha(60),
                          child: const Icon(Icons.close_rounded),
                        ),
                        onDismissed: (_) => controller.removeFromQueue(i),
                        child: InkWell(
                          onTap: () => controller.jumpTo(i),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 6,
                            ),
                            child: Row(
                              children: [
                                AlbumArt(song: song, size: 46, radius: 12),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        song.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: current
                                              ? AppColors.accent
                                              : AppColors.text,
                                        ),
                                      ),
                                      Text(
                                        song.artist,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (current)
                                  const Padding(
                                    padding: EdgeInsets.only(right: 8),
                                    child: Icon(
                                      Icons.graphic_eq_rounded,
                                      color: AppColors.accent,
                                      size: 20,
                                    ),
                                  ),
                                ReorderableDragStartListener(
                                  index: i,
                                  child: const Padding(
                                    padding: EdgeInsets.all(8),
                                    child: Icon(
                                      Icons.drag_handle_rounded,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
