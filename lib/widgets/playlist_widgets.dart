import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/format.dart';
import '../models/playlist.dart';
import '../models/song.dart';
import '../providers/library_provider.dart';
import '../providers/app_providers.dart';
import 'album_art.dart';

/// 2x2 mosaic of the first tracks' covers, or generated art when empty.
class PlaylistCover extends ConsumerWidget {
  const PlaylistCover({
    super.key,
    required this.playlist,
    required this.size,
    this.radius = 18,
  });

  final Playlist playlist;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final byId = ref.watch(songsByIdProvider);
    final songs = <Song>[
      for (final id in playlist.songIds)
        if (byId[id] != null) byId[id]!,
    ].take(4).toList();

    final customCover = playlist.coverFile == null
        ? null
        : File(p.join(ref.read(storageProvider).coversDir.path, playlist.coverFile!));
    Widget content;
    if (customCover != null && customCover.existsSync()) {
      content = Image.file(
        customCover,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => GenerativeArt(seed: playlist.id),
      );
    } else if (songs.isEmpty) {
      content = GenerativeArt(seed: playlist.id);
    } else if (songs.length < 4) {
      content = AlbumArt(song: songs.first, radius: 0);
    } else {
      final half = size / 2;
      content = Column(
        children: [
          Row(
            children: [
              AlbumArt(song: songs[0], size: half, radius: 0),
              AlbumArt(song: songs[1], size: half, radius: 0),
            ],
          ),
          Row(
            children: [
              AlbumArt(song: songs[2], size: half, radius: 0),
              AlbumArt(song: songs[3], size: half, radius: 0),
            ],
          ),
        ],
      );
    }
    return SizedBox(
      width: size,
      height: size,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: content,
      ),
    );
  }
}

class PlaylistCard extends ConsumerWidget {
  const PlaylistCard({
    super.key,
    required this.playlist,
    required this.onTap,
    this.width = 144,
  });

  final Playlist playlist;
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
            PlaylistCover(playlist: playlist, size: width, radius: 22),
            const SizedBox(height: 10),
            Text(
              playlist.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
            ),
            const SizedBox(height: 2),
            Text(
              plural(playlist.songIds.length, 'track'),
              style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}
