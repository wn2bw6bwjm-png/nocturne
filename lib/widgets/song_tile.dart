import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/color_ext.dart';
import '../core/utils/format.dart';
import '../models/song.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import 'album_art.dart';
import 'song_menu.dart';
import 'track_row.dart';

/// Row used in every track list: cover, title, artist, duration, menu.
class SongTile extends ConsumerWidget {
  const SongTile({
    super.key,
    required this.song,
    required this.onTap,
    this.trailing,
    this.onRemoveFromPlaylist,
  });

  final Song song;
  final VoidCallback onTap;

  /// Replaces the duration + menu (used for drag handles and pickers).
  final Widget? trailing;
  final VoidCallback? onRemoveFromPlaylist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isCurrent =
        ref.watch(mediaItemProvider.select((v) => v.valueOrNull?.id)) ==
        song.id;
    final playing = isCurrent && ref.watch(isPlayingProvider);
    final missing = ref.watch(
      missingIdsProvider.select((s) => s.contains(song.id)),
    );

    void menu() => showSongMenu(
      context,
      ref,
      song,
      onRemoveFromPlaylist: onRemoveFromPlaylist,
    );

    return Opacity(
      opacity: missing ? 0.5 : 1,
      child: TrackRow(
        onTap: onTap,
        onLongPress: menu,
        title: song.title,
        titleColor: isCurrent ? AppColors.accent : null,
        subtitle: missing ? 'File missing' : song.artist,
        subtitleColor: missing ? AppColors.danger : null,
        leading: Stack(
          children: [
            AlbumArt(song: song, size: AppSize.rowArt),
            if (isCurrent)
              Container(
                width: AppSize.rowArt,
                height: AppSize.rowArt,
                decoration: BoxDecoration(
                  color: Colors.black.o(0.55),
                  borderRadius: BorderRadius.circular(AppRadius.art),
                ),
                child: Icon(
                  playing ? Icons.graphic_eq_rounded : Icons.pause_rounded,
                  size: 20,
                  color: AppColors.accent,
                ),
              ),
          ],
        ),
        trailing:
            trailing ??
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(formatMs(song.durationMs), style: AppType.meta),
                IconButton(
                  tooltip: 'More',
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    size: 20,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: menu,
                ),
              ],
            ),
      ),
    );
  }
}

/// Cover-first item of a horizontal shelf. Long press opens the track menu.
class SongCard extends ConsumerWidget {
  const SongCard({
    super.key,
    required this.song,
    required this.onTap,
    this.width = AppSize.shelfArt,
  });

  final Song song;
  final VoidCallback onTap;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: () => showSongMenu(context, ref, song),
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AlbumArt(song: song, size: width),
            const SizedBox(height: AppSpace.s),
            Text(
              song.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.rowTitle,
            ),
            Text(
              song.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppType.meta,
            ),
          ],
        ),
      ),
    );
  }
}
