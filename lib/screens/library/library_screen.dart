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
import '../../widgets/track_row.dart';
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
          ScreenHeader(
            title: 'Library',
            actions: [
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
              IconButton(
                tooltip: 'Add music',
                onPressed: () => showAddMusicSheet(context),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.page,
              AppSpace.xs,
              AppSpace.page,
              AppSpace.xs,
            ),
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
                        tooltip: 'Clear',
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () {
                          _search.clear();
                          ref.read(searchQueryProvider.notifier).state = '';
                        },
                      ),
              ),
            ),
          ),
          _Tabs(
            selected: tab,
            onSelected: (t) => ref.read(libraryTabProvider.notifier).state = t,
          ),
          const Divider(),
          Expanded(
            child: AnimatedSwitcher(
              duration: AppMotion.fadeThrough,
              switchInCurve: AppMotion.fadeIn,
              switchOutCurve: AppMotion.switchOut,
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
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s),
          itemCount: artists.length,
          itemBuilder: (_, i) {
            final a = artists[i];
            return TrackRow(
              leading: ClipOval(
                child: AlbumArt(song: a.cover, size: AppSize.rowArt, radius: 0),
              ),
              title: a.name,
              subtitle: plural(a.songs.length, 'track'),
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
            );
          },
        );
    }
  }
}

/// Text tabs with an accent underline on the selected one.
class _Tabs extends StatelessWidget {
  const _Tabs({required this.selected, required this.onSelected});

  final LibraryTab selected;
  final ValueChanged<LibraryTab> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.s),
        itemCount: LibraryTab.values.length,
        itemBuilder: (_, i) {
          final t = LibraryTab.values[i];
          final on = t == selected;
          return Semantics(
            button: true,
            selected: on,
            child: InkWell(
              onTap: () => onSelected(t),
              child: Container(
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.m),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                      width: 2,
                      color: on ? AppColors.accent : Colors.transparent,
                    ),
                  ),
                ),
                child: Text(
                  t.label,
                  style: AppType.rowTitle.copyWith(
                    color: on ? AppColors.text : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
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
      padding: const EdgeInsets.only(bottom: AppSpace.s),
      itemCount: songs.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpace.page,
              AppSpace.xs,
              AppSpace.s,
              AppSpace.xs,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    plural(songs.length, 'track'),
                    style: AppType.meta,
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
