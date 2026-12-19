import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../models/song.dart';
import '../providers/player_provider.dart';
import '../screens/player/player_screen.dart';
import 'album_art.dart';
import 'track_swiper.dart';

/// Compact player docked above the navigation bar. Tap or swipe up to open the
/// full player, swipe sideways to change track.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = ref.watch(currentSongProvider);
    if (song == null) return const SizedBox(width: double.infinity);
    final controller = ref.read(playerControllerProvider);

    return TrackSwiper(
      trackKey: song.id,
      onNext: controller.nextCircular,
      onPrevious: controller.previousCircular,
      onTap: () => openPlayer(context),
      onSwipeUp: () => openPlayer(context),
      child: _MiniPanel(song: song),
    );
  }
}

class _MiniPanel extends ConsumerWidget {
  const _MiniPanel({required this.song});
  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(playerControllerProvider);
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      child: Material(
        color: AppColors.elevated,
        borderRadius: BorderRadius.circular(AppRadius.control),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 7, 4, 7),
              child: Row(
                children: [
                  AlbumArt(song: song, size: 40, radius: AppRadius.art),
                  const SizedBox(width: AppSpace.m),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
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
                  Consumer(
                    builder: (_, ref, __) {
                      final playing = ref.watch(isPlayingProvider);
                      return IconButton(
                        tooltip: playing ? 'Pause' : 'Play',
                        onPressed: controller.togglePlay,
                        icon: Icon(
                          playing
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded,
                          size: 28,
                        ),
                      );
                    },
                  ),
                  IconButton(
                    tooltip: 'Next',
                    onPressed: controller.nextCircular,
                    icon: const Icon(Icons.skip_next_rounded, size: 24),
                  ),
                ],
              ),
            ),
            _MiniProgress(song: song),
          ],
        ),
      ),
    );
  }
}

/// Progress of [song]. A panel that is sliding away keeps its last value
/// instead of picking up the position of the track that replaced it.
class _MiniProgress extends ConsumerStatefulWidget {
  const _MiniProgress({required this.song});
  final Song song;

  @override
  ConsumerState<_MiniProgress> createState() => _MiniProgressState();
}

class _MiniProgressState extends ConsumerState<_MiniProgress> {
  double _value = 0;

  @override
  Widget build(BuildContext context) {
    final current =
        ref.watch(mediaItemProvider.select((v) => v.valueOrNull?.id)) ==
        widget.song.id;
    if (current) {
      final pos = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
      final dur =
          ref.watch(durationProvider).valueOrNull ?? widget.song.duration;
      _value = dur.inMilliseconds <= 0
          ? 0
          : (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0);
    }
    return LinearProgressIndicator(
      value: _value,
      minHeight: 2,
      backgroundColor: AppColors.divider,
    );
  }
}
