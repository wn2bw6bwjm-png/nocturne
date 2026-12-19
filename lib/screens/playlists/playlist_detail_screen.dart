import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../models/song.dart';
import '../../providers/app_providers.dart';
import '../../providers/library_provider.dart';
import '../../providers/player_provider.dart';
import '../../providers/playlist_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/mini_player.dart';
import '../../widgets/playlist_widgets.dart';
import '../../widgets/song_tile.dart';
import '../../widgets/collection_playback_controls.dart';
import 'song_picker_screen.dart';

class PlaylistDetailScreen extends ConsumerWidget {
  const PlaylistDetailScreen({super.key, required this.playlistId});
  final String playlistId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlist = ref.watch(playlistByIdProvider(playlistId));
    if (playlist == null) {
      // Deleted while open.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) Navigator.of(context).maybePop();
      });
      return const Scaffold();
    }
    final byId = ref.watch(songsByIdProvider);
    final notifier = ref.read(playlistProvider.notifier);
    final controller = ref.read(playerControllerProvider);
    final songs = <Song>[
      for (final id in playlist.songIds)
        if (byId[id] != null) byId[id]!,
    ];
    final totalMs = songs.fold<int>(0, (a, s) => a + s.durationMs);

    Future<void> rename() async {
      final name = await promptText(
        context,
        title: 'Rename playlist',
        initial: playlist.name,
        hint: 'Playlist name',
      );
      if (name != null && name.isNotEmpty)
        await notifier.rename(playlist.id, name);
    }

    Future<void> changeCover() async {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
        withData: true,
      );
      if (result == null || result.files.isEmpty) return;
      final picked = result.files.single;
      final bytes = picked.bytes;
      if (bytes == null || bytes.isEmpty) {
        ref.read(uiMessageProvider.notifier).state = UiMessage(
          'Could not read the selected image',
        );
        return;
      }
      final ext = (picked.extension ?? 'jpg').toLowerCase().replaceAll(
        RegExp(r'[^a-z0-9]'),
        '',
      );
      final file = await ref
          .read(storageProvider)
          .writeCover(
            '${playlist.id}_custom',
            bytes,
            ext.isEmpty ? 'jpg' : ext,
          );
      await notifier.updateCover(playlist.id, file.uri.pathSegments.last);
      ref.read(uiMessageProvider.notifier).state = UiMessage(
        'Playlist cover updated',
      );
    }

    Future<void> delete() async {
      final ok = await confirmDialog(
        context,
        title: 'Delete playlist?',
        message:
            '"${playlist.name}" will be removed. Your tracks stay in the library.',
        action: 'Delete',
        destructive: true,
      );
      if (!ok) return;
      await notifier.delete(playlist.id);
      ref.read(uiMessageProvider.notifier).state = UiMessage(
        'Playlist deleted',
      );
    }

    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: MiniPlayer()),
      body: SafeArea(
        bottom: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                children: [
                  ScreenHeader(
                    back: true,
                    actions: [
                      PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'rename') {
                            rename();
                          } else if (v == 'cover') {
                            changeCover();
                          } else {
                            delete();
                          }
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'rename', child: Text('Rename')),
                          PopupMenuItem(
                            value: 'cover',
                            child: Text('Change cover'),
                          ),
                          PopupMenuItem(
                            value: 'delete',
                            child: Text('Delete playlist'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  PlaylistCover(
                    playlist: playlist,
                    size: AppSize.headerArt,
                    radius: AppRadius.artLarge,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.xl,
                      AppSpace.l,
                      AppSpace.xl,
                      AppSpace.xs,
                    ),
                    child: Text(
                      playlist.name,
                      textAlign: TextAlign.center,
                      style: AppType.playerTitle,
                    ),
                  ),
                  Text(
                    songs.isEmpty
                        ? 'Empty playlist'
                        : '${plural(songs.length, 'track')}, ${formatTotal(totalMs)}',
                    style: AppType.meta,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    alignment: WrapAlignment.center,
                    children: [
                      CollectionPlaybackControls(songs: songs),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                SongPickerScreen(playlistId: playlist.id),
                          ),
                        ),
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('Add songs'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
              ),
            ),
            if (songs.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: EmptyState(
                  icon: Icons.queue_music_rounded,
                  title: 'Nothing here yet',
                  message: 'Use "Add songs" to fill this playlist.',
                ),
              )
            else
              SliverReorderableList(
                itemCount: songs.length,
                proxyDecorator: liftedRow,
                onReorder: (o, n) => notifier.reorder(playlist.id, o, n),
                itemBuilder: (context, i) {
                  final song = songs[i];
                  return Dismissible(
                    key: ValueKey('pl-${song.id}'),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 24),
                      color: AppColors.danger.withAlpha(60),
                      child: const Icon(Icons.playlist_remove_rounded),
                    ),
                    onDismissed: (_) => notifier.removeAt(playlist.id, i),
                    child: SongTile(
                      song: song,
                      onTap: () => controller.playSongs(songs, index: i),
                      onRemoveFromPlaylist: () =>
                          notifier.removeAt(playlist.id, i),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(formatMs(song.durationMs), style: AppType.meta),
                          ReorderableDragStartListener(
                            index: i,
                            child: const Padding(
                              padding: EdgeInsets.all(10),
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
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}
