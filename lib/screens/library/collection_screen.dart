import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../models/song.dart';
import '../../providers/library_provider.dart';
import '../../providers/player_provider.dart';
import '../../widgets/album_art.dart';
import '../../widgets/common.dart';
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
            const ScreenHeader(back: true),
            if (songs.isNotEmpty)
              Center(
                child: AlbumArt(
                  song: songs.first,
                  size: AppSize.headerArt,
                  radius: AppRadius.artLarge,
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.xl,
                AppSpace.l,
                AppSpace.xl,
                AppSpace.xs,
              ),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppType.playerTitle,
              ),
            ),
            Text(subtitle, textAlign: TextAlign.center, style: AppType.meta),
            const SizedBox(height: AppSpace.l),
            CollectionPlaybackControls(songs: songs),
            const SizedBox(height: AppSpace.m),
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
