import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/library_utils.dart';
import '../../models/song.dart';
import '../../providers/library_provider.dart';
import '../../providers/player_provider.dart';
import '../../widgets/add_music_sheet.dart';
import '../../widgets/album_art.dart';
import '../../widgets/common.dart';
import '../../widgets/song_tile.dart';
import '../../widgets/collection_playback_controls.dart';
import 'collection_screen.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tab = ref.watch(libraryTabProvider);
    final query = ref.watch(searchQueryProvider);
    final sort = ref.watch(sortProvider);
    final all = ref.watch(libraryProvider);

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 8, 2),
            child: Row(
              children: [
                const Spacer(),
                PopupMenuButton<SortMode>(
                  tooltip: 'Sort',
                  icon: const Icon(Icons.sort_rounded),
                  onSelected: (mode) {
                    final n = ref.read(sortProvider.notifier);
                    if (mode == sort.mode) {
                      n.state = SortState(mode, !sort.ascending);
                    } else {
                      n.state = SortState(mode, mode != SortMode.dateAdded);
                    }
                  },
                  itemBuilder: (_) => [
                    for (final m in SortMode.values)
                      PopupMenuItem(
                        value: m,
                        child: Row(
                          children: [
                            Expanded(child: Text(m.label)),
                            if (m == sort.mode)
                              Icon(
                                sort.ascending
                                    ? Icons.arrow_upward_rounded
                                    : Icons.arrow_downward_rounded,
                                size: 18,
                                color: AppColors.accent,
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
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
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
            child: TextField(
              controller: _search,
              onChanged: (v) =>
                  ref.read(searchQueryProvider.notifier).state = v,
              textInputAction: TextInputAction.search,
              decoration: fieldDecoration(
                'Search title or artist',
                icon: Icons.search_rounded,
                suffix: query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _search.clear();
                          ref.read(searchQueryProvider.notifier).state = '';
                        },
                      ),
              ),
            ),
          ),
          SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: LibraryTab.values.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final t = LibraryTab.values[i];
                return PillButton(
                  label: t.label,
                  selected: t == tab,
                  onTap: () => ref.read(libraryTabProvider.notifier).state = t,
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 260),
              reverseDuration: const Duration(milliseconds: 200),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final slide = Tween<Offset>(
                  begin: const Offset(0.025, 0),
                  end: Offset.zero,
                ).animate(animation);
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: slide,
                    child: child,
                  ),
                );
              },
              child: KeyedSubtree(
                key: ValueKey<LibraryTab>(tab),
                child: all.isEmpty
                    ? EmptyState(
                        icon: Icons.library_music_rounded,
                        title: 'Your library is empty',
                        action: FilledButton.icon(
                          onPressed: () => showAddMusicSheet(context),
                          icon: const Icon(Icons.add_rounded),
                          label: const Text('Add Music'),
                        ),
                      )
                    : _content(tab, query, sort),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _content(LibraryTab tab, String query, SortState sort) {
    switch (tab) {
      case LibraryTab.allSongs:
        return _SongList(
          songs: sortSongs(
            filterSongs(ref.watch(libraryProvider), query),
            sort,
          ),
          emptyTitle: 'No matches',
        );
      case LibraryTab.favourites:
        return _SongList(
          songs: sortSongs(
            filterSongs(ref.watch(favouritesProvider), query),
            sort,
          ),
          emptyTitle: 'No favourites yet',
          emptyMessage: 'Tap the heart in the player to add some.',
        );
      case LibraryTab.recentlyPlayed:
        return _SongList(
          songs: filterSongs(ref.watch(recentlyPlayedProvider), query),
          emptyTitle: 'Nothing played yet',
          emptyMessage: 'Tracks you listen to will appear here.',
        );
      case LibraryTab.recentlyAdded:
        return _SongList(
          songs: filterSongs(ref.watch(recentlyAddedProvider), query),
          emptyTitle: 'No matches',
        );
      case LibraryTab.artists:
        final q = query.toLowerCase().trim();
        final artists = ref
            .watch(artistsProvider)
            .where((a) => q.isEmpty || a.name.toLowerCase().contains(q))
            .toList();
        if (artists.isEmpty) {
          return const EmptyState(
            icon: Icons.person_rounded,
            title: 'No artists',
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.only(bottom: 24),
          itemCount: artists.length,
          itemBuilder: (_, i) {
            final a = artists[i];
            return InkWell(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => CollectionScreen(
                    title: a.name,
                    subtitle:
                        '${plural(a.albumCount, 'album')}, ${plural(a.songs.length, 'track')}',
                    songIds: a.songs.map((s) => s.id).toList(),
                  ),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    ClipOval(
                      child: AlbumArt(song: a.cover, size: 52, radius: 0),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            a.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            plural(a.songs.length, 'track'),
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: AppColors.textMuted,
                    ),
                  ],
                ),
              ),
            );
          },
        );
    }
  }
}

class _SongList extends ConsumerWidget {
  const _SongList({
    required this.songs,
    required this.emptyTitle,
    this.emptyMessage,
  });

  final List<Song> songs;
  final String emptyTitle;
  final String? emptyMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (songs.isEmpty) {
      return EmptyState(
        icon: Icons.music_off_rounded,
        title: emptyTitle,
        message: emptyMessage,
      );
    }
    final controller = ref.read(playerControllerProvider);
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 24),
      itemCount: songs.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    plural(songs.length, 'track'),
                    style: const TextStyle(color: AppColors.textMuted),
                  ),
                ),
                CollectionPlaybackControls(
                  songs: songs,
                  centered: false,
                  compact: true,
                ),
              ],
            ),
          );
        }
        final song = songs[i - 1];
        return SongTile(
          song: song,
          onTap: () => controller.playSongs(songs, index: i - 1),
        );
      },
    );
  }
}
