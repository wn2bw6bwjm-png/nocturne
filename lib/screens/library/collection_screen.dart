import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../models/song.dart';
import '../../providers/library_provider.dart';
import '../../providers/player_provider.dart';
import '../../widgets/album_art.dart';
import '../../widgets/mini_player.dart';
import '../../widgets/collection_playback_controls.dart';
import '../../widgets/song_tile.dart';

/// Track list for an album or an artist.
class CollectionScreen extends ConsumerWidget {
  const CollectionScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.songIds,
  });

  final String title;
  final String subtitle;
  final List<String> songIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final byId = ref.watch(songsByIdProvider);
    final songs = <Song>[
      for (final id in songIds)
        if (byId[id] != null) byId[id]!,
    ];
    final controller = ref.read(playerControllerProvider);

    return Scaffold(
      bottomNavigationBar: const SafeArea(top: false, child: MiniPlayer()),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
            if (songs.isNotEmpty)
              Center(child: AlbumArt(song: songs.first, size: 180, radius: 28)),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 18, 24, 4),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 16),
            CollectionPlaybackControls(songs: songs),
            const SizedBox(height: 12),
            for (var i = 0; i < songs.length; i++)
              SongTile(
                song: songs[i],
                onTap: () => controller.playSongs(songs, index: i),
              ),
          ],
        ),
      ),
    );
  }
}
