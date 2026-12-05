import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/color_ext.dart';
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

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          // Editorial masthead
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 8, 18),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const NocturneLogo(size: 38),
                const Spacer(),
                IconButton.filled(
                  tooltip: 'Add music',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.onAccent,
                    fixedSize: const Size(46, 46),
                  ),
                  onPressed: () => showAddMusicSheet(context),
                  icon: const Icon(Icons.add_rounded, size: 23),
                ),
              ],
            ),
          ),
          if (songs.isNotEmpty && recentlyPlayed.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: _ContinueListening(
                song: recentlyPlayed.first,
                onTap: () => play(recentlyPlayed, 0),
              ),
            ),

          if (songs.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 36),
              child: EmptyState(
                icon: Icons.library_music_rounded,
                title: 'No music yet',
                action: FilledButton.icon(
                  onPressed: () => showAddMusicSheet(context),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add Music'),
                ),
              ),
            )
          else ...[
            if (recentlyPlayed.length > 1) ...[
              SectionHeader(
                'Recently Played',
                actionLabel: 'See all',
                onAction: () => _openLibrary(ref, LibraryTab.recentlyPlayed),
              ),
              SizedBox(
                height: 202,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: (recentlyPlayed.length - 1).clamp(0, 9).toInt(),
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (_, i) => SongCard(
                    song: recentlyPlayed[i + 1],
                    onTap: () => play(recentlyPlayed, i + 1),
                  ),
                ),
              ),
            ],
            SectionHeader(
              'Recently Added',
              actionLabel: 'See all',
              onAction: () => _openLibrary(ref, LibraryTab.recentlyAdded),
            ),
            for (var i = 0; i < recentlyAdded.take(5).length; i++)
              SongTile(
                song: recentlyAdded[i],
                onTap: () => play(recentlyAdded, i),
              ),
          ],

          SectionHeader(
            'Favourite Tracks',
            actionLabel: favourites.isEmpty ? null : 'See all',
            onAction: () => _openLibrary(ref, LibraryTab.favourites),
          ),
          if (favourites.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Tap the heart in the player to keep tracks you love here.',
                style: TextStyle(color: AppColors.textMuted, height: 1.4),
              ),
            )
          else
            for (var i = 0; i < favourites.take(5).length; i++)
              SongTile(song: favourites[i], onTap: () => play(favourites, i)),

          SectionHeader(
            'My Playlists',
            actionLabel: 'See all',
            onAction: () => ref.read(navIndexProvider.notifier).state = 2,
          ),
          SizedBox(
            height: 202,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _NewPlaylistCard(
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
                ),
                for (final pl in playlists) ...[
                  const SizedBox(width: 14),
                  PlaylistCard(
                    playlist: pl,
                    width: 136,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PlaylistDetailScreen(playlistId: pl.id),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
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
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              SizedBox(
                width: 76,
                height: 76,
                child: AlbumArt(song: song, radius: 15),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'PICK UP WHERE YOU LEFT OFF',
                      style: TextStyle(
                        color: AppColors.secondary,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.05,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.25,
                      ),
                    ),
                    const SizedBox(height: 3),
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
              const SizedBox(width: 8),
              IconButton.filled(
                tooltip: isPlaying ? 'Pause' : 'Play',
                onPressed: isCurrent ? controller.togglePlay : onTap,
                style: IconButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.onAccent,
                  fixedSize: const Size(44, 44),
                ),
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, animation) =>
                      ScaleTransition(scale: animation, child: child),
                  child: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    key: ValueKey(isPlaying),
                    size: 25,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewPlaylistCard extends StatelessWidget {
  const _NewPlaylistCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 136,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 136,
              height: 136,
              decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.accent.o(0.24)),
              ),
              child: const Icon(
                Icons.add_rounded,
                size: 40,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'New playlist',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}
