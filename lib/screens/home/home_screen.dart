import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../models/song.dart';
import '../../providers/app_providers.dart';
import '../../providers/library_provider.dart';
import '../../providers/player_provider.dart';
import '../../providers/playlist_provider.dart';
import '../../widgets/add_music_sheet.dart';
import '../../widgets/album_art.dart';
import '../../widgets/common.dart';
import '../../widgets/logo.dart';
import '../../widgets/playlist_widgets.dart';
import '../../widgets/song_tile.dart';
import '../playlists/playlist_detail_screen.dart';

/// Tracks shown per list section before "See all".
const _preview = 4;

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  void _openLibrary(WidgetRef ref, LibraryTab tab) {
    ref.read(libraryTabProvider.notifier).state = tab;
    ref.read(navIndexProvider.notifier).state = 1;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final songs = ref.watch(libraryProvider);
    final recentlyPlayed = ref.watch(recentlyPlayedProvider);
    final recentlyAdded = ref.watch(recentlyAddedProvider);
    final favourites = ref.watch(favouritesProvider);
    final playlists = ref.watch(playlistProvider);
    final controller = ref.read(playerControllerProvider);

    void play(List<Song> list, int i) => controller.playSongs(list, index: i);

    // Two text lines below the cover, following the system text size.
    final scaler = MediaQuery.textScalerOf(context);
    final shelfHeight =
        AppSize.shelfArt +
        AppSpace.s +
        (scaler.scale(15) + scaler.scale(13)) * 1.4 +
        2;

    Widget shelf({required int count, required IndexedWidgetBuilder item}) =>
        SizedBox(
          height: shelfHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.page),
            itemCount: count,
            separatorBuilder: (_, __) => const SizedBox(width: AppSpace.m),
            itemBuilder: item,
          ),
        );

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: AppSpace.l),
        children: [
          ScreenHeader(
            title: 'Nocturne',
            leading: const NocturneLogo(size: 24),
            actions: [
              IconButton(
                tooltip: 'Add music',
                onPressed: () => showAddMusicSheet(context),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          if (songs.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 72),
              child: EmptyState(
                icon: Icons.library_music_outlined,
                title: 'No music yet',
                action: FilledButton.icon(
                  onPressed: () => showAddMusicSheet(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add Music'),
                ),
              ),
            )
          else ...[
            if (recentlyPlayed.isNotEmpty) ...[
              const SectionHeader('Continue Listening'),
              _ContinueListening(
                song: recentlyPlayed.first,
                onTap: () => play(recentlyPlayed, 0),
              ),
            ],
            SectionHeader(
              'Recently Added',
              actionLabel: 'See all',
              onAction: () => _openLibrary(ref, LibraryTab.recentlyAdded),
            ),
            for (var i = 0; i < recentlyAdded.take(_preview).length; i++)
              SongTile(
                song: recentlyAdded[i],
                onTap: () => play(recentlyAdded, i),
              ),
            SectionHeader(
              'Favourite Tracks',
              actionLabel: favourites.isEmpty ? null : 'See all',
              onAction: () => _openLibrary(ref, LibraryTab.favourites),
            ),
            if (favourites.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpace.page),
                child: Text(
                  'Tap the heart in the player to keep tracks here.',
                  style: AppType.meta,
                ),
              )
            else
              for (var i = 0; i < favourites.take(_preview).length; i++)
                SongTile(song: favourites[i], onTap: () => play(favourites, i)),
          ],
          if (songs.isNotEmpty || playlists.isNotEmpty) ...[
            SectionHeader(
              'Playlists',
              actionLabel: 'See all',
              onAction: () => ref.read(navIndexProvider.notifier).state = 2,
            ),
            shelf(
              count: playlists.length + 1,
              item: (_, i) {
                if (i == playlists.length) {
                  return _NewPlaylistTile(
                    onTap: () async {
                      final name = await promptText(
                        context,
                        title: 'New playlist',
                        hint: 'Playlist name',
                        action: 'Create',
                      );
                      if (name == null || name.isEmpty) return;
                      await ref.read(playlistProvider.notifier).create(name);
                    },
                  );
                }
                final pl = playlists[i];
                return PlaylistCard(
                  playlist: pl,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => PlaylistDetailScreen(playlistId: pl.id),
                    ),
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _ContinueListening extends ConsumerWidget {
  const _ContinueListening({required this.song, required this.onTap});

  final Song song;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCurrent = ref.watch(currentSongProvider)?.id == song.id;
    final isPlaying = ref.watch(isPlayingProvider) && isCurrent;
    final controller = ref.read(playerControllerProvider);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.page,
          vertical: AppSpace.xs,
        ),
        child: Row(
          children: [
            AlbumArt(song: song, size: 96, radius: AppRadius.control),
            const SizedBox(width: AppSpace.l),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    song.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.section,
                  ),
                  const SizedBox(height: AppSpace.xs),
                  Text(
                    song.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppType.meta,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.m),
            IconButton.filled(
              tooltip: isPlaying ? 'Pause' : 'Play',
              onPressed: isCurrent ? controller.togglePlay : onTap,
              style: IconButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.onAccent,
                fixedSize: const Size.square(44),
              ),
              icon: Icon(
                isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NewPlaylistTile extends StatelessWidget {
  const _NewPlaylistTile({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: AppSize.shelfArt,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: AppSize.shelfArt,
              height: AppSize.shelfArt,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.art),
              ),
              child: const Icon(
                Icons.add_rounded,
                size: 28,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpace.s),
            const Text('New playlist', style: AppType.rowTitle),
          ],
        ),
      ),
    );
  }
}
