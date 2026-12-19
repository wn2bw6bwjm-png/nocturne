import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../models/song.dart';
import '../../providers/app_providers.dart';
import '../../providers/library_provider.dart';
import '../../providers/player_provider.dart';
import '../../widgets/album_art.dart';
import '../../widgets/queue_sheet.dart';
import '../../widgets/seek_bar.dart';
import '../../widgets/sleep_timer_sheet.dart';
import '../../widgets/track_swiper.dart';

/// Opens the full player. A second call while it is already opening is ignored.
Future<void> openPlayer(BuildContext context) async {
  if (ModalRoute.of(context)?.isCurrent == false) return;
  await Navigator.of(context, rootNavigator: true).push(_PlayerRoute());
}

/// Full player sheet.
///
/// The route controller's value *is* the sheet position (linear, no curve in
/// the transition), so a finger can take over at any moment without a jump.
/// Easing is applied to the animations that move the controller instead.
class _PlayerRoute extends PageRouteBuilder<void> {
  _PlayerRoute()
    : super(
        opaque: false,
        barrierColor: const Color(0x99000000),
        transitionDuration: AppMotion.sheet,
        reverseTransitionDuration: AppMotion.medium,
        pageBuilder: (_, __, ___) => const PlayerScreen(),
        transitionsBuilder: _slide,
      );

  static Widget _slide(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => SlideTransition(
    position: Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(animation),
    child: child,
  );

  @override
  TickerFuture didPush() {
    super.didPush();
    return controller!.animateTo(1, curve: AppMotion.enter);
  }

  @override
  bool didPop(void result) {
    final popped = super.didPop(result);
    if (popped) controller!.animateBack(0, curve: Curves.easeInOutCubic);
    return popped;
  }

  /// Downward travel of the drag in progress (share of the screen), or null
  /// when no drag is active.
  double? _pulled;

  void dragStart() {
    if (!isCurrent) return;
    controller!.stop();
    _pulled = 0;
  }

  void dragBy(double fraction) {
    final pulled = _pulled;
    if (pulled == null || !isCurrent) return;
    _pulled = pulled + fraction;
    // Never reach exactly 0 while dragging: the pop still needs a status
    // change to remove the route.
    controller!.value = (controller!.value - fraction).clamp(0.001, 1.0);
  }

  void dragEnd(double velocity) {
    // Also reached when the recognizer merely loses a tap or a horizontal
    // swipe, in which case no drag ever started.
    final pulled = _pulled;
    _pulled = null;
    if (pulled == null || !isCurrent) return;
    final c = controller!;
    // A touch that did not pull down (for example while the sheet is still
    // opening) must not close it.
    final dismiss =
        velocity > 700 || (velocity > -700 && pulled > 0.02 && c.value < 0.72);
    final left = dismiss ? c.value : 1 - c.value;
    // easeOutCubic starts at 3 * distance / duration, so this continues at
    // the finger's speed instead of jerking ahead after a slow release.
    final distance = left * MediaQuery.sizeOf(navigator!.context).height;
    final speed = velocity.abs();
    final ms = speed > 0 ? (3000 * distance / speed).round() : 320;
    final duration = Duration(milliseconds: ms.clamp(200, 360));
    if (dismiss) {
      navigator!.pop();
      c.animateBack(0, duration: duration, curve: AppMotion.enter);
    } else {
      c.animateTo(1, duration: duration, curve: AppMotion.enter);
    }
  }
}

/// Pull down to close. Horizontal drags on the artwork win their own axis in
/// the gesture arena, so the two never run together.
class _DragToDismiss extends StatelessWidget {
  const _DragToDismiss({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    if (route is! _PlayerRoute) return child;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (_) => route.dragStart(),
      onVerticalDragUpdate: (d) =>
          route.dragBy(d.delta.dy / MediaQuery.sizeOf(context).height),
      onVerticalDragEnd: (d) => route.dragEnd(d.velocity.pixelsPerSecond.dy),
      onVerticalDragCancel: () => route.dragEnd(0),
      child: child,
    );
  }
}

class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = ref.watch(currentSongProvider);

    return Scaffold(
      body: _DragToDismiss(
        child: SafeArea(child: song == null ? const _Empty() : _Body(song)),
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton();

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Close',
    onPressed: () => Navigator.of(context).maybePop(),
    icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
  );
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => const Column(
    children: [
      Align(alignment: Alignment.centerLeft, child: _CloseButton()),
      Expanded(
        child: Center(
          child: Text('Nothing is playing', style: AppType.subtitle),
        ),
      ),
    ],
  );
}

class _Body extends ConsumerWidget {
  const _Body(this.song);
  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(playerControllerProvider);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.s),
          child: Row(
            children: [
              const _CloseButton(),
              const Spacer(),
              IconButton(
                tooltip: 'Queue',
                onPressed: () => showQueueSheet(context),
                icon: const Icon(Icons.queue_music_rounded),
              ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpace.xl,
                vertical: AppSpace.m,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: TrackSwiper(
                    trackKey: song.id,
                    onNext: controller.nextCircular,
                    onPrevious: controller.previousCircular,
                    child: AlbumArt(song: song, radius: AppRadius.artLarge),
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpace.xl,
            AppSpace.m,
            AppSpace.m,
            AppSpace.m,
          ),
          child: Row(
            children: [
              Expanded(child: _Titles(song)),
              IconButton(
                tooltip: song.isFavourite
                    ? 'Remove from favourites'
                    : 'Add to favourites',
                onPressed: () =>
                    ref.read(libraryProvider.notifier).toggleFavourite(song.id),
                icon: Icon(
                  song.isFavourite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 26,
                  color: song.isFavourite
                      ? AppColors.accent
                      : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xl),
          child: _SeekSection(key: ValueKey(song.id), song: song),
        ),
        const SizedBox(height: AppSpace.s),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpace.m),
          child: _Transport(),
        ),
        const SizedBox(height: AppSpace.s),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: AppSpace.m),
          child: _Extras(),
        ),
        const SizedBox(height: AppSpace.s),
      ],
    );
  }
}

/// Title and artist on one line each, so the block keeps its height and the
/// artwork never resizes between tracks.
class _Titles extends StatelessWidget {
  const _Titles(this.song);
  final Song song;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.fadeThrough,
    switchInCurve: AppMotion.fadeIn,
    switchOutCurve: AppMotion.switchOut,
    layoutBuilder: (current, previous) => Stack(
      alignment: Alignment.centerLeft,
      children: [...previous, if (current != null) current],
    ),
    child: Column(
      key: ValueKey(song.id),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          song.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppType.playerTitle,
        ),
        const SizedBox(height: AppSpace.xs),
        Text(
          song.artist,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppType.subtitle,
        ),
      ],
    ),
  );
}

class _Transport extends ConsumerWidget {
  const _Transport();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(playerControllerProvider);
    final playing = ref.watch(isPlayingProvider);
    final shuffle = ref.watch(shuffleEnabledProvider);
    final repeat = ref.watch(repeatModeProvider);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          tooltip: 'Shuffle',
          isSelected: shuffle,
          onPressed: controller.toggleShuffle,
          icon: Icon(
            Icons.shuffle_rounded,
            color: shuffle ? AppColors.accent : AppColors.textSecondary,
          ),
        ),
        IconButton(
          tooltip: 'Previous',
          iconSize: 36,
          onPressed: controller.previous,
          icon: const Icon(Icons.skip_previous_rounded),
        ),
        IconButton.filled(
          tooltip: playing ? 'Pause' : 'Play',
          iconSize: 36,
          style: IconButton.styleFrom(
            backgroundColor: AppColors.accent,
            foregroundColor: AppColors.onAccent,
            fixedSize: const Size.square(68),
          ),
          onPressed: controller.togglePlay,
          icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
        ),
        IconButton(
          tooltip: 'Next',
          iconSize: 36,
          onPressed: controller.next,
          icon: const Icon(Icons.skip_next_rounded),
        ),
        IconButton(
          tooltip: switch (repeat) {
            AudioServiceRepeatMode.none => 'Repeat off',
            AudioServiceRepeatMode.one => 'Repeat one',
            _ => 'Repeat all',
          },
          isSelected: repeat != AudioServiceRepeatMode.none,
          onPressed: controller.cycleRepeat,
          icon: Icon(
            repeat == AudioServiceRepeatMode.one
                ? Icons.repeat_one_rounded
                : Icons.repeat_rounded,
            color: repeat == AudioServiceRepeatMode.none
                ? AppColors.textSecondary
                : AppColors.accent,
          ),
        ),
      ],
    );
  }
}

/// Skip back, sleep timer, skip forward. Kept separate so the once-a-second
/// timer tick rebuilds only this row.
class _Extras extends ConsumerWidget {
  const _Extras();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(playerControllerProvider);
    final skip = ref.watch(settingsProvider.select((s) => s.skipSeconds));
    final timer = ref.watch(sleepTimerProvider);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        TextButton.icon(
          onPressed: () => controller.skipBy(-skip),
          icon: const Icon(Icons.replay_rounded, size: 18),
          label: Text('${skip}s'),
        ),
        TextButton.icon(
          onPressed: () => showSleepTimerSheet(context),
          style: timer.active
              ? TextButton.styleFrom(foregroundColor: AppColors.accent)
              : null,
          icon: const Icon(Icons.bedtime_outlined, size: 18),
          label: Text(
            timer.endOfTrack
                ? 'End of track'
                : timer.remaining != null
                ? formatDuration(timer.remaining!)
                : 'Sleep',
          ),
        ),
        TextButton.icon(
          onPressed: () => controller.skipBy(skip),
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: Text('${skip}s'),
        ),
      ],
    );
  }
}

class _SeekSection extends ConsumerWidget {
  const _SeekSection({super.key, required this.song});
  final Song song;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pos = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
    final dur = ref.watch(durationProvider).valueOrNull ?? song.duration;
    return PlayerSeekBar(
      position: pos,
      duration: dur,
      onSeek: ref.read(playerControllerProvider).seek,
    );
  }
}
