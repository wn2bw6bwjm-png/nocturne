import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../providers/app_providers.dart';
import '../../providers/playlist_provider.dart';
import '../../widgets/common.dart';
import '../../widgets/playlist_widgets.dart';
import '../../widgets/track_row.dart';
import 'playlist_detail_screen.dart';

class PlaylistsScreen extends ConsumerWidget {
  const PlaylistsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlists = ref.watch(playlistProvider);
    final notifier = ref.read(playlistProvider.notifier);

    Future<void> create() async {
      final name = await promptText(
        context,
        title: 'New playlist',
        hint: 'Playlist name',
        action: 'Create',
      );
      if (name == null || name.isEmpty) return;
      final pl = await notifier.create(name);
      if (context.mounted) {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => PlaylistDetailScreen(playlistId: pl.id),
          ),
        );
      }
    }

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          ScreenHeader(
            title: 'Playlists',
            actions: [
              IconButton(
                tooltip: 'New playlist',
                onPressed: create,
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          Expanded(
            child: playlists.isEmpty
                ? EmptyState(
                    icon: Icons.queue_music_rounded,
                    title: 'No playlists yet',
                    action: FilledButton.icon(
                      onPressed: create,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('New playlist'),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: AppSpace.s),
                    itemCount: playlists.length,
                    itemBuilder: (_, i) {
                      final pl = playlists[i];
                      return TrackRow(
                        leading: PlaylistCover(
                          playlist: pl,
                          size: AppSize.rowArt,
                        ),
                        title: pl.name,
                        subtitle: plural(pl.songIds.length, 'track'),
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) =>
                                PlaylistDetailScreen(playlistId: pl.id),
                          ),
                        ),
                        trailing: PopupMenuButton<String>(
                          icon: const Icon(
                            Icons.more_vert_rounded,
                            color: AppColors.textSecondary,
                          ),
                          onSelected: (v) async {
                            if (v == 'rename') {
                              final name = await promptText(
                                context,
                                title: 'Rename playlist',
                                initial: pl.name,
                                hint: 'Playlist name',
                              );
                              if (name != null && name.isNotEmpty) {
                                await notifier.rename(pl.id, name);
                              }
                            } else if (v == 'delete') {
                              if (!context.mounted) return;
                              final ok = await confirmDialog(
                                context,
                                title: 'Delete playlist?',
                                message:
                                    '"${pl.name}" will be removed. Your tracks stay in the library.',
                                action: 'Delete',
                                destructive: true,
                              );
                              if (ok) {
                                await notifier.delete(pl.id);
                                ref.read(uiMessageProvider.notifier).state =
                                    UiMessage('Playlist deleted');
                              }
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'rename',
                              child: Text('Rename'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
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
