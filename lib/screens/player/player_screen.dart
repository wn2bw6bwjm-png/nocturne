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
import '../../widgets/sleep_timer_sheet.dart';
import '../../widgets/seek_bar.dart';

Future<void> openPlayer(BuildContext context) {
  return Navigator.of(context, rootNavigator: true).push(_PlayerRoute());
}

/// Full player page. It slides up from the bottom, fades/rounds while it is
/// moving and can be dragged down with the finger (see [_DragToDismiss]).
class _PlayerRoute extends PageRouteBuilder<void> {
  _PlayerRoute()
    : super(
        // Keep the mini-player visible underneath while the full player
        // expands from it and collapses back into it.
        opaque: false,
        transitionDuration: const Duration(milliseconds: 580),
        reverseTransitionDuration: const Duration(milliseconds: 520),
        pageBuilder: (_, __, ___) => const PlayerScreen(),
        transitionsBuilder: _transition,
      );

  /// Exposed so the drag gesture can drive the transition by hand.
  AnimationController get dragController => controller as AnimationController;

  static Widget _transition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // While a finger is driving the page the motion must be linear so that the
    // page sticks to the finger; otherwise use easing curves.
    final dragging = Navigator.of(context).userGestureInProgress;
    final raw = animation.value;
    final v = dragging
        ? raw
        : (animation.status == AnimationStatus.reverse
              ? Curves.easeInOutCubic.transform(raw)
              : Curves.easeInOutCubic.transform(raw));

    // Opening: rise from the mini-player. Closing: gently shrink and settle
    // toward the bottom while the underlying mini-player remains visible.
    final closing = animation.status == AnimationStatus.reverse;
    final eased = dragging
        ? v
        : (closing
              ? Curves.easeInOutCubic.transform(v)
              : Curves.easeInOutCubic.transform(v));

    Widget page = ClipRRect(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(30 * (1 - eased)),
      ),
      child: child,
    );

    final fade = Curves.easeOut.transform((eased / 0.72).clamp(0.0, 1.0));
    page = Opacity(opacity: fade, child: page);

    // Collapse like a music-app mini player: the full sheet follows the
    // downward gesture and slides out toward the persistent mini-player.
    // During collapse the full player continuously scales down toward the
    // persistent mini-player, while its bottom edge tracks the gesture.
    final scale = closing ? 0.72 + (0.28 * eased) : 0.985 + (0.015 * eased);
    final verticalOffset = closing ? 0.88 * (1 - eased) : 1 - eased;
    return FractionalTranslation(
      translation: Offset(0, verticalOffset),
      child: Transform.scale(
        scale: scale,
        alignment: Alignment.bottomCenter,
        child: page,
      ),
    );
  }
}

/// Lets the user pull the player down; the page follows the finger and then
/// either settles back open or collapses into the mini player.
class _DragToDismiss extends StatefulWidget {
  const _DragToDismiss({required this.child});
  final Widget child;

  @override
  State<_DragToDismiss> createState() => _DragToDismissState();
}

class _DragToDismissState extends State<_DragToDismiss> {
  AnimationController? _controller;
  NavigatorState? _navigator;
  bool _active = false;

  void _onStart(DragStartDetails details) {
    final route = ModalRoute.of(context);
    if (route is! _PlayerRoute || !route.isCurrent) return;
    final c = route.dragController;
    // Ignore drags while the open/close animation is still running.
    if (c.status != AnimationStatus.completed) return;
    _controller = c;
    _navigator = Navigator.of(context);
    _navigator!.didStartUserGesture();
    _active = true;
  }

  void _onUpdate(DragUpdateDetails details) {
    final c = _controller;
    if (!_active || c == null) return;
    final height = context.size?.height ?? MediaQuery.sizeOf(context).height;
    if (height <= 0) return;
    c.value = (c.value - details.delta.dy / height).clamp(0.0, 1.0);
  }

  void _onEnd(DragEndDetails details) =>
      _settle(details.velocity.pixelsPerSecond.dy);

  void _onCancel() => _settle(0);

  void _settle(double velocityY) {
    final c = _controller;
    final nav = _navigator;
    if (!_active || c == null || nav == null) return;
    _active = false;

    final bool dismiss;
    if (velocityY.abs() > 700) {
      dismiss = velocityY > 0;
    } else {
      dismiss = c.value < 0.7;
    }

    if (dismiss) {
      // Pop first so the route is marked as closing, then continue the
      // animation from wherever the finger left it.
      nav.pop();
      if (c.isAnimating || c.value > 0) {
        c.animateBack(
          0,
          duration: Duration(milliseconds: (80 + 300 * c.value).round()),
          curve: Curves.easeInOutCubic,
        );
      }
    } else {
      c.animateTo(
        1,
        duration: Duration(milliseconds: (80 + 280 * (1 - c.value)).round()),
        curve: Curves.easeInOutCubic,
      );
    }

    if (c.isAnimating) {
      // Keep the "user gesture" flag until the motion has finished so the
      // transition does not switch curves in the middle of the flight.
      late AnimationStatusListener listener;
      listener = (status) {
        if (status == AnimationStatus.completed ||
            status == AnimationStatus.dismissed) {
          c.removeStatusListener(listener);
          nav.didStopUserGesture();
        }
      };
      c.addStatusListener(listener);
    } else {
      nav.didStopUserGesture();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onVerticalDragStart: _onStart,
      onVerticalDragUpdate: _onUpdate,
      onVerticalDragEnd: _onEnd,
      onVerticalDragCancel: _onCancel,
      child: widget.child,
    );
  }
}

class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final song = ref.watch(currentSongProvider);
    final playing = ref.watch(isPlayingProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: _DragToDismiss(
        child: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.surface, AppColors.background],
                    stops: [0, .72],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: song == null
                  ? _Empty(onClose: () => Navigator.of(context).maybePop())
                  : _Body(song: song, playing: playing),
            ),
          ],
        ),
      ),
    );
  }
}

/// YouTube-Music-style horizontal navigation applied only to the artwork.
/// The outgoing cover follows the finger while the adjacent cover enters
/// from the opposite edge; the queue advances only after the swipe commits.
class _TrackSwipe extends StatefulWidget {
  const _TrackSwipe({
    required this.child,
    required this.previewNextSong,
    required this.previewPreviousSong,
    required this.onNext,
    required this.onPrevious,
  });

  final Widget child;
  final Song? previewNextSong;
  final Song? previewPreviousSong;
  final Future<void> Function() onNext;
  final Future<void> Function() onPrevious;

  @override
  State<_TrackSwipe> createState() => _TrackSwipeState();
}

class _TrackSwipeState extends State<_TrackSwipe>
    with SingleTickerProviderStateMixin {
  double _offset = 0;
  double _width = 1;
  late final AnimationController _settle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );
  Animation<double>? _animation;
  bool _changingTrack = false;
  bool _goingNext = true;
  bool _showPreview = true;
  Widget? _outgoingChild;

  @override
  void initState() {
    super.initState();
    _settle.addListener(() {
      final value = _animation?.value;
      if (value != null && mounted) setState(() => _offset = value);
    });
  }

  Future<void> _animateTo(double target, int milliseconds) async {
    _settle.stop();
    _settle.duration = Duration(milliseconds: milliseconds);
    _animation = Tween<double>(begin: _offset, end: target).animate(
      CurvedAnimation(parent: _settle, curve: Curves.easeOutCubic),
    );
    await _settle.forward(from: 0);
  }

  Future<void> _finishSwipe(bool next) async {
    if (_changingTrack ||
        (next ? widget.previewNextSong : widget.previewPreviousSong) == null) {
      return;
    }
    _changingTrack = true;
    // Keep the outgoing artwork mounted while the provider changes tracks.
    // Otherwise the parent rebuild swaps the image mid-transition.
    _outgoingChild = widget.child;
    _goingNext = next;
    final direction = next ? -1.0 : 1.0;
    await _animateTo(direction * _width, 190);
    if (!mounted) return;
    if (next) {
      await widget.onNext();
    } else {
      await widget.onPrevious();
    }
    if (!mounted) return;
    // The provider has now supplied the new song. Place its cover at the
    // edge from which it entered, then settle it into the artwork frame.
    setState(() {
      // Swap to the incoming track and move it to the entering edge in the
      // same frame, avoiding a one-frame jump at the end of the swipe.
      _offset = -direction * _width;
      _outgoingChild = null;
      _showPreview = false;
    });
    await _animateTo(0, 260);
    if (mounted) {
      setState(() => _showPreview = true);
      _changingTrack = false;
    }
  }

  @override
  void dispose() {
    _settle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      _width = constraints.maxWidth;
      final previewFrom = _offset < 0 ? _width : -_width;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onHorizontalDragStart: (_) {
          if (!_changingTrack) _settle.stop();
        },
        onHorizontalDragUpdate: (details) {
          if (_changingTrack) return;
          setState(() {
            _offset = (_offset + details.delta.dx).clamp(-_width, _width);
            if (_offset != 0) _goingNext = _offset < 0;
          });
        },
        onHorizontalDragEnd: (details) {
          if (_changingTrack) return;
          final velocity = details.primaryVelocity ?? 0;
          if (_offset < -52 || velocity < -480) {
            _finishSwipe(true);
          } else if (_offset > 52 || velocity > 480) {
            _finishSwipe(false);
          } else {
            _animateTo(0, 300);
          }
        },
        onHorizontalDragCancel: () {
          if (!_changingTrack) _animateTo(0, 260);
        },
        child: ClipRect(
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (_showPreview &&
                  (_goingNext
                      ? widget.previewNextSong
                      : widget.previewPreviousSong) != null &&
                  _offset != 0)
                Transform.translate(
                  offset: Offset(previewFrom + _offset, 0),
                  child: AlbumArt(
                    song: _goingNext
                        ? widget.previewNextSong!
                        : widget.previewPreviousSong!,
                    radius: 30,
                  ),
                ),
              Transform.translate(
                offset: Offset(_offset, 0),
                child: _changingTrack ? (_outgoingChild ?? widget.child) : widget.child,
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.onClose});
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Align(
        alignment: Alignment.centerLeft,
        child: IconButton(
          onPressed: onClose,
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
        ),
      ),
      const Expanded(
        child: Center(
          child: Text(
            'Nothing is playing',
            style: TextStyle(color: AppColors.textMuted, fontSize: 16),
          ),
        ),
      ),
    ],
  );
}

class _Body extends ConsumerWidget {
  const _Body({required this.song, required this.playing});
  final Song song;
  final bool playing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.read(playerControllerProvider);
    final queue = ref.watch(queueSongsProvider);
    final queueIndex = ref.watch(currentQueueIndexProvider);
    final previewNextSong = queue.isEmpty
        ? null
        : queue[(queueIndex + 1 + queue.length) % queue.length];
    final previewPreviousSong = queue.isEmpty
        ? null
        : queue[(queueIndex - 1 + queue.length) % queue.length];
    final shuffle = ref.watch(shuffleEnabledProvider);
    final repeat = ref.watch(repeatModeProvider);
    final skip = ref.watch(settingsProvider.select((s) => s.skipSeconds));
    final timer = ref.watch(sleepTimerProvider);

    return LayoutBuilder(
      builder: (context, constraints) {
        final artworkLimit = (constraints.maxHeight * .44)
            .clamp(180.0, 380.0)
            .toDouble();
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
          Row(
            children: [
              IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
              ),
              const Expanded(
                child: Text(
                  'Now playing',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textMuted, fontSize: 14),
                ),
              ),
              IconButton(
                tooltip: 'Queue',
                onPressed: () => showQueueSheet(context),
                icon: const Icon(Icons.queue_music_rounded),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Flexible(
            fit: FlexFit.loose,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: constraints.maxWidth - 48,
                  maxHeight: artworkLimit,
                ),
                child: AspectRatio(
                  aspectRatio: 1,
                  child: Hero(
                  tag: 'player-art',
                  flightShuttleBuilder: coverShuttleBuilder(
                    song,
                    miniRadius: 14,
                    fullRadius: 30,
                  ),
                  child: _TrackSwipe(
                    previewNextSong: previewNextSong,
                    previewPreviousSong: previewPreviousSong,
                    onNext: controller.nextCircular,
                    onPrevious: controller.previousCircular,
                    child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.34),
                          blurRadius: 30,
                          offset: const Offset(0, 16),
                        ),
                      ],
                    ),
                    // Track changes are animated by _TrackSwipe itself.
                    // A second cross-fade here caused the cover to appear to
                    // stutter while it was already moving horizontally.
                    child: SizedBox.expand(
                      child: AlbumArt(song: song, radius: 30),
                    ),
                  ),
                  ),
                ),
              ),
            ),
          ),
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, .22),
                            end: Offset.zero,
                          ).animate(animation),
                          child: child,
                        ),
                      ),
                      child: Text(
                        song.title,
                        key: ValueKey('player-title-${song.id}'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 320),
                      child: Text(
                        song.artist,
                        key: ValueKey('player-artist-${song.id}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: song.isFavourite
                    ? 'Remove from favourites'
                    : 'Add to favourites',
                onPressed: () =>
                    ref.read(libraryProvider.notifier).toggleFavourite(song.id),
                icon: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  transitionBuilder: (c, a) =>
                      ScaleTransition(scale: a, child: c),
                  child: Icon(
                    song.isFavourite
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    key: ValueKey(song.isFavourite),
                    size: 28,
                    color: song.isFavourite ? AppColors.accent : AppColors.text,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _SeekSection(song: song),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                tooltip: 'Shuffle',
                onPressed: controller.toggleShuffle,
                icon: Icon(
                  Icons.shuffle_rounded,
                  color: shuffle ? AppColors.accent : AppColors.textMuted,
                ),
              ),
              IconButton(
                tooltip: 'Previous',
                iconSize: 40,
                onPressed: controller.previous,
                icon: const Icon(Icons.skip_previous_rounded),
              ),
              GestureDetector(
                onTap: controller.togglePlay,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: AppColors.accent,
                    borderRadius: BorderRadius.circular(playing ? 28 : 36),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.22),
                        blurRadius: 16,
                        offset: const Offset(0, 7),
                      ),
                    ],
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    transitionBuilder: (c, a) =>
                        ScaleTransition(scale: a, child: c),
                    child: Icon(
                      playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                      key: ValueKey(playing),
                      size: 40,
                      color: AppColors.onAccent,
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Next',
                iconSize: 40,
                onPressed: controller.next,
                icon: const Icon(Icons.skip_next_rounded),
              ),
              IconButton(
                tooltip: switch (repeat) {
                  AudioServiceRepeatMode.none => 'Repeat off',
                  AudioServiceRepeatMode.one => 'Repeat one',
                  _ => 'Repeat all',
                },
                onPressed: controller.cycleRepeat,
                icon: Icon(
                  repeat == AudioServiceRepeatMode.one
                      ? Icons.repeat_one_rounded
                      : Icons.repeat_rounded,
                  color: repeat == AudioServiceRepeatMode.none
                      ? AppColors.textMuted
                      : AppColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () => controller.skipBy(-skip),
                icon: const Icon(Icons.replay_rounded, size: 20),
                label: Text('${skip}s'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textMuted,
                ),
              ),
              TextButton.icon(
                onPressed: () => showSleepTimerSheet(context),
                icon: Icon(
                  Icons.bedtime_outlined,
                  size: 20,
                  color: timer.active ? AppColors.accent : AppColors.textMuted,
                ),
                label: Text(
                  timer.endOfTrack
                      ? 'End of track'
                      : timer.remaining != null
                      ? formatDuration(timer.remaining!)
                      : 'Sleep',
                  style: TextStyle(
                    color: timer.active
                        ? AppColors.accent
                        : AppColors.textMuted,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: () => controller.skipBy(skip),
                icon: const Icon(Icons.refresh_rounded, size: 20),
                label: Text('${skip}s'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

class _SeekSection extends ConsumerWidget {
  const _SeekSection({required this.song});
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
