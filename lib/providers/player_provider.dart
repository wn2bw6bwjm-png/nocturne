import 'dart:async';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/song.dart';
import '../services/audio_service.dart';
import 'app_providers.dart';
import 'library_provider.dart';

// ---------------- streams from the audio handler ----------------

final playbackStateProvider = StreamProvider<PlaybackState>(
  (ref) => ref.watch(audioHandlerProvider).playbackState,
);

final mediaItemProvider = StreamProvider<MediaItem?>(
  (ref) => ref.watch(audioHandlerProvider).mediaItem,
);

final queueStreamProvider = StreamProvider<List<MediaItem>>(
  (ref) => ref.watch(audioHandlerProvider).queue,
);

final positionProvider = StreamProvider.autoDispose<Duration>(
  (ref) => ref.watch(audioHandlerProvider).positionStream,
);

final durationProvider = StreamProvider.autoDispose<Duration?>(
  (ref) => ref.watch(audioHandlerProvider).durationStream,
);

final queueSongsProvider = Provider<List<Song>>((ref) {
  ref.watch(queueStreamProvider);
  return ref.read(audioHandlerProvider).queueSongs;
});

final currentQueueIndexProvider = Provider<int>((ref) {
  return ref.watch(
        playbackStateProvider.select((v) => v.valueOrNull?.queueIndex),
      ) ??
      0;
});

final currentSongProvider = Provider<Song?>((ref) {
  final id = ref.watch(mediaItemProvider.select((v) => v.valueOrNull?.id));
  if (id == null) return null;
  return ref.watch(songsByIdProvider)[id];
});

final isPlayingProvider = Provider<bool>(
  (ref) => ref.watch(playbackStateProvider).valueOrNull?.playing ?? false,
);

final shuffleEnabledProvider = Provider<bool>(
  (ref) =>
      (ref.watch(playbackStateProvider).valueOrNull?.shuffleMode ??
          AudioServiceShuffleMode.none) !=
      AudioServiceShuffleMode.none,
);

final repeatModeProvider = Provider<AudioServiceRepeatMode>(
  (ref) =>
      ref.watch(playbackStateProvider).valueOrNull?.repeatMode ??
      AudioServiceRepeatMode.none,
);

// ---------------- controller ----------------

class PlayerController {
  PlayerController(this._ref);

  final Ref _ref;
  NocturneAudioHandler get _h => _ref.read(audioHandlerProvider);

  StreamSubscription<PlaybackState>? _stateSub;
  StreamSubscription<Song>? _errSub;
  Timer? _persistTimer;
  String? _lastRecorded;
  bool _wasPlaying = false;
  bool _started = false;

  Future<void> init() async {
    if (_started) return;
    _started = true;
    _stateSub = _h.playbackState.listen(_onState);
    _errSub = _h.trackErrors.listen(
      (s) => _say('Can\'t play "${s.title}". The file may be damaged.'),
    );
    _persistTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_h.playing) _persist();
    });
    await _restore();
  }

  void dispose() {
    _stateSub?.cancel();
    _errSub?.cancel();
    _persistTimer?.cancel();
  }

  void _say(String text) =>
      _ref.read(uiMessageProvider.notifier).state = UiMessage(text);

  // ---- session persistence ----

  void _onState(PlaybackState s) {
    final id = _h.currentSongId;
    if (s.playing && id != null && id != _lastRecorded) {
      _lastRecorded = id;
      _ref.read(libraryProvider.notifier).markPlayed(id);
      _persist();
    }
    if (_wasPlaying && !s.playing) _persist();
    _wasPlaying = s.playing;
  }

  void _persist() {
    final ids = _h.queueIds;
    if (ids.isEmpty) return;
    _ref.read(storageProvider).saveLastPlayback({
      'ids': ids,
      'currentId': _h.currentSongId,
      'positionMs': _h.position.inMilliseconds,
      'shuffle': _ref.read(shuffleEnabledProvider),
      'repeat': _ref.read(repeatModeProvider).name,
    });
  }

  Future<void> _restore() async {
    if (!_ref.read(settingsProvider).resumeOnLaunch) return;
    final snap = _ref.read(storageProvider).loadLastPlayback();
    if (snap == null) return;
    final ids = ((snap['ids'] as List?) ?? const []).whereType<String>();
    final byId = _ref.read(songsByIdProvider);
    final songs = <Song>[
      for (final id in ids)
        if (byId[id] != null) byId[id]!,
    ];
    if (songs.isEmpty) return;
    final currentId = snap['currentId'] as String?;
    var index = songs.indexWhere((s) => s.id == currentId);
    if (index < 0) index = 0;
    final pos = Duration(
      milliseconds: (snap['positionMs'] as num?)?.toInt() ?? 0,
    );
    final repeat = AudioServiceRepeatMode.values.firstWhere(
      (m) => m.name == snap['repeat'],
      orElse: () => AudioServiceRepeatMode.none,
    );
    _lastRecorded = songs[index].id;
    await _h.loadQueue(
      songs,
      index: index,
      position: pos,
      play: false,
      shuffle: snap['shuffle'] == true,
      repeat: repeat,
    );
  }

  // ---- playback ----

  /// Plays [songs] starting at [index]. With [shuffle] a random start is used.
  Future<void> playSongs(
    List<Song> songs, {
    int index = 0,
    bool shuffle = false,
  }) async {
    if (songs.isEmpty) return;
    final start = shuffle ? Random().nextInt(songs.length) : index;
    final skipped = await _h.loadQueue(
      songs,
      index: start,
      shuffle: shuffle ? true : null,
    );
    if (skipped > 0) {
      _say(
        skipped == 1
            ? '1 track skipped: file not found'
            : '$skipped tracks skipped: files not found',
      );
    }
  }

  Future<void> togglePlay() => _h.playing ? _h.pause() : _h.play();
  Future<void> next() => _h.skipToNext();

  /// Mini-player browsing wraps at both ends of the active queue.
  Future<void> nextCircular() async {
    final songs = _h.queueSongs;
    if (songs.isEmpty) return;
    final index = _h.currentIndex ?? 0;
    if (index >= songs.length - 1) {
      await jumpTo(0);
    } else {
      await next();
    }
  }

  Future<void> previousCircular() async {
    final songs = _h.queueSongs;
    if (songs.isEmpty) return;
    final index = _h.currentIndex ?? 0;
    await jumpTo(index <= 0 ? songs.length - 1 : index - 1);
  }

  Future<void> previous() async {
    final restart = _ref.read(settingsProvider).previousRestartsTrack;
    if (restart && _h.position > const Duration(seconds: 3)) {
      return _h.seek(Duration.zero);
    }
    return _h.skipToPrevious();
  }

  Future<void> seek(Duration position) => _h.seek(position);

  Future<void> skipBy(int seconds) async {
    final dur = _h.duration;
    var target = _h.position + Duration(seconds: seconds);
    if (target < Duration.zero) target = Duration.zero;
    if (dur != null && target > dur) target = dur;
    await _h.seek(target);
  }

  Future<void> toggleShuffle() => _h.setShuffleMode(
    _ref.read(shuffleEnabledProvider)
        ? AudioServiceShuffleMode.none
        : AudioServiceShuffleMode.all,
  );

  Future<void> cycleRepeat() {
    final next = switch (_ref.read(repeatModeProvider)) {
      AudioServiceRepeatMode.none => AudioServiceRepeatMode.all,
      AudioServiceRepeatMode.all => AudioServiceRepeatMode.one,
      _ => AudioServiceRepeatMode.none,
    };
    return _h.setRepeatMode(next);
  }

  // ---- queue ----

  Future<void> jumpTo(int index) async {
    await _h.skipToQueueItem(index);
    unawaited(_h.play());
  }

  Future<void> playNext(Song song) async {
    if (_h.queueSongs.isEmpty) return playSongs([song]);
    await _h.playNext(song);
    _say('Will play next');
  }

  Future<void> addToQueue(List<Song> songs) async {
    if (_h.queueSongs.isEmpty) return playSongs(songs);
    await _h.addToQueue(songs);
    _say(
      songs.length == 1
          ? 'Added to queue'
          : 'Added ${songs.length} tracks to queue',
    );
  }

  Future<void> moveQueueItem(int oldIndex, int newIndex) {
    if (newIndex > oldIndex) newIndex -= 1;
    return _h.moveItem(oldIndex, newIndex);
  }

  Future<void> removeFromQueue(int index) => _h.removeAt(index);
}

final playerControllerProvider = Provider<PlayerController>((ref) {
  final c = PlayerController(ref);
  ref.onDispose(c.dispose);
  return c;
});

// ---------------- sleep timer ----------------

class SleepTimerState {
  const SleepTimerState({this.remaining, this.endOfTrack = false});
  final Duration? remaining;
  final bool endOfTrack;
  bool get active => remaining != null || endOfTrack;
}

class SleepTimerNotifier extends Notifier<SleepTimerState> {
  Timer? _timer;
  StreamSubscription<Duration>? _posSub;

  @override
  SleepTimerState build() {
    ref.onDispose(_stop);
    return const SleepTimerState();
  }

  NocturneAudioHandler get _h => ref.read(audioHandlerProvider);

  void start(Duration d) {
    _stop();
    var left = d;
    state = SleepTimerState(remaining: left);
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      left -= const Duration(seconds: 1);
      if (left <= Duration.zero) {
        _finish();
      } else {
        state = SleepTimerState(remaining: left);
      }
    });
  }

  void startEndOfTrack() {
    _stop();
    state = const SleepTimerState(endOfTrack: true);
    _posSub = _h.positionStream.listen((pos) {
      final dur = _h.duration;
      if (dur != null &&
          dur > const Duration(seconds: 2) &&
          dur - pos < const Duration(milliseconds: 600)) {
        _finishAtTrackEnd();
      }
    });
  }

  void cancel() {
    _stop();
    state = const SleepTimerState();
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _posSub?.cancel();
    _posSub = null;
  }

  Future<void> _finish() async {
    _stop();
    state = const SleepTimerState();
    if (ref.read(settingsProvider).sleepFadeOut) {
      for (var i = 9; i >= 0; i--) {
        await _h.setVolume(i / 10);
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }
    await _h.pause();
    await _h.setVolume(1);
  }

  Future<void> _finishAtTrackEnd() async {
    _stop();
    state = const SleepTimerState();
    await _h.pause();
    // Park on the next track so resuming does not replay the ending.
    await _h.skipToNext();
  }
}

final sleepTimerProvider =
    NotifierProvider<SleepTimerNotifier, SleepTimerState>(
      SleepTimerNotifier.new,
    );
