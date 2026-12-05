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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Material(
        color: isCurrent
            ? AppColors.accent.withOpacity(.075)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(15),
        child: InkWell(
          borderRadius: BorderRadius.circular(15),
          onTap: onTap,
          child: Opacity(
            opacity: missing ? 0.5 : 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
              child: Row(
            children: [
              Stack(
                alignment: Alignment.center,
                children: [
                  AlbumArt(song: song, size: 52, radius: 14),
                  if (isCurrent)
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: Colors.black.o(0.55),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        playing
                            ? Icons.graphic_eq_rounded
                            : Icons.pause_rounded,
                        color: AppColors.accent,
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      song.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: isCurrent ? AppColors.accent : AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      missing ? 'File missing' : song.artist,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        color: missing ? AppColors.danger : AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null)
                trailing!
              else ...[
                Text(
                  formatMs(song.durationMs),
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontSize: 13,
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.more_vert_rounded,
                    color: AppColors.textMuted,
                  ),
                  onPressed: () => showSongMenu(
                    context,
                    ref,
                    song,
                    onRemoveFromPlaylist: onRemoveFromPlaylist,
                  ),
                ),
              ],
            ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Square card used in horizontal shelves.
class SongCard extends ConsumerWidget {
  const SongCard({
    super.key,
    required this.song,
    required this.onTap,
    this.width = 144,
  });

  final Song song;
  final VoidCallback onTap;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AlbumArt(song: song, size: width, radius: 20),
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.o(0.6),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      formatMs(song.durationMs),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 2,
                  top: 2,
                  child: IconButton(
                    visualDensity: VisualDensity.compact,
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.black.o(0.45),
                    ),
                    icon: const Icon(Icons.more_horiz_rounded, size: 20),
                    onPressed: () => showSongMenu(context, ref, song),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              song.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            const SizedBox(height: 2),
            Text(
              song.artist,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
