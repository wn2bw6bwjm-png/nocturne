import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/format.dart';
import '../models/song.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import 'album_art.dart';
import 'common.dart';
import 'track_row.dart';

Future<void> showQueueSheet(BuildContext context) {
  return showNocturneSheet<void>(context, (_) => const _QueueSheet());
}

class _QueueSheet extends ConsumerStatefulWidget {
  const _QueueSheet();

  @override
  ConsumerState<_QueueSheet> createState() => _QueueSheetState();
}

class _QueueSheetState extends ConsumerState<_QueueSheet> {
  /// The order as the user left it, shown until the player confirms it, so a
  /// dragged row does not jump back and a swiped one does not reappear.
  List<MediaItem>? _pending;

  @override
  Widget build(BuildContext context) {
    ref.listen(queueStreamProvider, (_, __) => _pending = null);
    final source = ref.watch(queueStreamProvider).valueOrNull ?? const [];
    final items = _pending ?? source;
    final byId = ref.watch(songsByIdProvider);
    final index = ref.watch(playbackStateProvider).valueOrNull?.queueIndex;
    final shuffle = ref.watch(shuffleEnabledProvider);
    final controller = ref.read(playerControllerProvider);
    final playingItem = index != null && index >= 0 && index < source.length
        ? source[index]
        : null;

    final songs = <Song?>[for (final i in items) byId[i.id]];

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.78,
      child: Column(
        children: [
          SheetTitle(
            'Queue',
            subtitle:
                '${plural(items.length, 'track')}${shuffle ? ', shuffled' : ''}',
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
                    proxyDecorator: liftedRow,
                    onReorder: (from, to) {
                      final next = [...items];
                      next.insert(
                        to > from ? to - 1 : to,
                        next.removeAt(from),
                      );
                      setState(() => _pending = next);
                      controller.moveQueueItem(from, to);
                    },
                    itemBuilder: (context, i) {
                      final song = songs[i];
                      final current = identical(items[i], playingItem);
                      if (song == null) {
                        return SizedBox.shrink(key: ObjectKey(items[i]));
                      }
                      return Dismissible(
                        key: ObjectKey(items[i]),
                        direction: DismissDirection.endToStart,
                        background: Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 24),
                          color: AppColors.danger.withAlpha(60),
                          child: const Icon(Icons.close_rounded),
                        ),
                        onDismissed: (_) {
                          setState(() => _pending = [...items]..removeAt(i));
                          controller.removeFromQueue(i);
                        },
                        child: TrackRow(
                          onTap: () => controller.jumpTo(i),
                          leading: AlbumArt(song: song, size: AppSize.rowArt),
                          title: song.title,
                          titleColor: current ? AppColors.accent : null,
                          subtitle: song.artist,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (current)
                                const Icon(
                                  Icons.graphic_eq_rounded,
                                  color: AppColors.accent,
                                  size: 20,
                                ),
                              ReorderableDragStartListener(
                                index: i,
                                child: const Padding(
                                  padding: EdgeInsets.all(AppSpace.m),
                                  child: Icon(
                                    Icons.drag_handle_rounded,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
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
