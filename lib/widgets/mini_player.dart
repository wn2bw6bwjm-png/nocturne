import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/color_ext.dart';
import '../providers/player_provider.dart';
import '../models/song.dart';
import '../screens/player/player_screen.dart';
import 'album_art.dart';

/// Floating capsule with a finger-tracking, circular track carousel.
class MiniPlayer extends ConsumerStatefulWidget {
  const MiniPlayer({super.key});

  @override
  ConsumerState<MiniPlayer> createState() => _MiniPlayerState();
}

class _MiniPlayerState extends ConsumerState<MiniPlayer>
    with SingleTickerProviderStateMixin {
  double _dragOffset = 0;
  double _rowWidth = 1;
  late final AnimationController _settleController;
  Animation<double>? _settleAnimation;
  bool _incomingPhase = false;
  bool _swipeInProgress = false;

  @override
  void initState() {
    super.initState();
    _settleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    )..addListener(() {
        final value = _settleAnimation?.value;
        if (value != null && mounted) setState(() => _dragOffset = value);
      });
  }

  @override
  void dispose() {
    _settleController.dispose();
    super.dispose();
  }

  Future<void> _animateOffset(double target, {int milliseconds = 300}) async {
    _settleController.stop();
    _settleController.duration = Duration(milliseconds: milliseconds);
    _settleAnimation = Tween<double>(begin: _dragOffset, end: target).animate(
      CurvedAnimation(parent: _settleController, curve: Curves.easeOutCubic),
    );
    await _settleController.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final song = ref.watch(currentSongProvider);
    final playing = ref.watch(isPlayingProvider);
    final queue = ref.watch(queueSongsProvider);
    final queueIndex = ref.watch(currentQueueIndexProvider);
    final controller = ref.read(playerControllerProvider);

    return AnimatedSize(
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      child: song == null
          ? const SizedBox(width: double.infinity)
          : GestureDetector(
              onTap: () => openPlayer(context),
              onHorizontalDragStart: (_) {
                if (_swipeInProgress) return;
                _settleController.stop();
              },
              onHorizontalDragUpdate: (details) {
                if (_swipeInProgress) return;
                _settleController.stop();
                setState(() {
                  _incomingPhase = false;
                  _dragOffset = (_dragOffset + details.delta.dx)
                      .clamp(-_rowWidth, _rowWidth);
                });
              },
              onHorizontalDragEnd: (details) async {
                if (_swipeInProgress) return;
                final velocity = details.primaryVelocity ?? 0;
                final goNext = _dragOffset < -42 || velocity < -450;
                final goPrevious = _dragOffset > 42 || velocity > 450;
                if (goNext || goPrevious) {
                  _swipeInProgress = true;
                  final target = goNext ? -_rowWidth : _rowWidth;
                  await _animateOffset(target, milliseconds: 190);
                  if (goNext) {
                    await controller.nextCircular();
                  } else {
                    await controller.previousCircular();
                  }
                  if (!mounted) return;
                  // The outgoing row has left the viewport. Start the new
                  // current row just beyond the opposite edge, then bring it
                  // in with one continuous translation (no cross-fade).
                  setState(() {
                    _incomingPhase = true;
                    _dragOffset = -target;
                  });
                  await _animateOffset(0, milliseconds: 220);
                  if (mounted) {
                    setState(() => _incomingPhase = false);
                    _swipeInProgress = false;
                  }
                } else {
                  await _animateOffset(0, milliseconds: 340);
                }
              },
              onVerticalDragEnd: (d) {
                if (!_swipeInProgress && (d.primaryVelocity ?? 0) < -250) {
                  openPlayer(context);
                }
              },
              child: Container(
                margin: const EdgeInsets.fromLTRB(14, 5, 14, 3),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(19),
                  border: Border.all(color: AppColors.divider.withOpacity(.8)),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      height: 64,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          _rowWidth = constraints.maxWidth;
                          final direction = _dragOffset < 0 ? 1 : -1;
                          final previewIndex = queue.isEmpty
                              ? -1
                              : (queueIndex + direction + queue.length) %
                                    queue.length;
                          final previewSong = previewIndex < 0
                              ? null
                              : queue[previewIndex];
                          return ClipRect(
                            child: Stack(
                              children: [
                                if (!_incomingPhase && previewSong != null && _dragOffset != 0)
                                  Transform.translate(
                                    offset: Offset(
                                      (_dragOffset < 0
                                              ? constraints.maxWidth
                                              : -constraints.maxWidth) +
                                          _dragOffset,
                                      0,
                                    ),
                                    child: _MiniTrackRow(
                                      song: previewSong,
                                      playing: false,
                                      onToggle: () {},
                                      onNext: () {},
                                      useHero: false,
                                    ),
                                  ),
                                Transform.translate(
                                  offset: Offset(_dragOffset, 0),
                                  child: _MiniTrackRow(
                                    key: ValueKey(song.id),
                                    song: song,
                                    playing: playing,
                                    onToggle: controller.togglePlay,
                                    onNext: controller.nextCircular,
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                    _MiniProgress(fallbackMs: song.durationMs),
                  ],
                ),
              ),
            ),
    );
  }
}

class _MiniTrackRow extends StatelessWidget {
  const _MiniTrackRow({
    super.key,
    required this.song,
    required this.playing,
    required this.onToggle,
    required this.onNext,
    this.useHero = true,
  });

  final Song song;
  final bool playing;
  final VoidCallback onToggle;
  final VoidCallback onNext;
  final bool useHero;

  @override
  Widget build(BuildContext context) {
    final artwork = AnimatedSwitcher(
      duration: const Duration(milliseconds: 280),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: .88, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: AlbumArt(
        key: ValueKey('mini-art-${song.id}'),
        song: song,
        size: 48,
        radius: 12,
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 6, 7),
      child: Row(
        children: [
          useHero
              ? Hero(
                  tag: 'player-art',
                  flightShuttleBuilder: coverShuttleBuilder(
                    song,
                    miniRadius: 14,
                    fullRadius: 36,
                  ),
                  child: artwork,
                )
              : artwork,
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, .35),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: Text(
                    song.title,
                    key: ValueKey('title-${song.id}'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600,
                        fontSize: 14, letterSpacing: -.2),
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  child: Text(
                    song.artist,
                    key: ValueKey('artist-${song.id}'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textMuted,
                        fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: playing ? 'Pause' : 'Play',
            onPressed: onToggle,
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
              child: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  key: ValueKey(playing), size: 27),
            ),
          ),
          IconButton(
            tooltip: 'Next',
            onPressed: onNext,
            icon: const Icon(Icons.skip_next_rounded, size: 25),
          ),
        ],
      ),
    );
  }
}

class _MiniProgress extends ConsumerWidget {
  const _MiniProgress({required this.fallbackMs});
  final int fallbackMs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pos = ref.watch(positionProvider).valueOrNull ?? Duration.zero;
    final dur =
        ref.watch(durationProvider).valueOrNull ??
        Duration(milliseconds: fallbackMs);
    final value = dur.inMilliseconds <= 0
        ? 0.0
        : (pos.inMilliseconds / dur.inMilliseconds).clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, _) => LinearProgressIndicator(
        value: animatedValue,
        minHeight: 2,
        backgroundColor: Colors.white.o(0.08),
        valueColor: const AlwaysStoppedAnimation(AppColors.accent),
      ),
    );
  }
}
