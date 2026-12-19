import 'dart:async';
import 'dart:math';

import 'package:audio_service/audio_service.dart';
import 'package:just_audio/just_audio.dart';

import '../models/song.dart';
import 'storage_service.dart';

/// Bridges just_audio (decoding/playback) and audio_service (lock screen,
/// notification, Control Center, headset and Bluetooth buttons).
class NocturneAudioHandler extends BaseAudioHandler with SeekHandler {
  NocturneAudioHandler({required StorageService storage}) : _storage = storage {
    _init();
  }

  final StorageService _storage;
  final AudioPlayer _player = AudioPlayer();
  ConcatenatingAudioSource? _source;
  List<Song> _songs = <Song>[];
  final StreamController<Song> _errors = StreamController<Song>.broadcast();

  // ---- read-only accessors used by the UI layer ----

  bool get playing => _player.playing;
  Duration get position => _player.position;
  Duration? get duration => _player.duration;
  int? get currentIndex => _player.currentIndex;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  List<Song> get queueSongs => List.unmodifiable(_songs);
  List<String> get queueIds => _songs.map((s) => s.id).toList();
  Stream<Song> get trackErrors => _errors.stream;

  String? get currentSongId {
    final i = _player.currentIndex;
    if (i == null || i < 0 || i >= _songs.length) return null;
    return _songs[i].id;
  }

  // ---- setup ----

  void _init() {
    _player.playbackEventStream.listen(
      (event) => playbackState.add(_transformEvent(event)),
      onError: (Object e, StackTrace st) => _onPlayerError(),
    );

    _player.currentIndexStream.listen((i) {
      if (i != null && i >= 0 && i < _songs.length) {
        mediaItem.add(_toItem(_songs[i]));
      }
    });

    // Prefer the decoder-reported duration when tags had none.
    _player.durationStream.listen((d) {
      final item = mediaItem.value;
      if (d != null && item != null && item.duration != d) {
        mediaItem.add(item.copyWith(duration: d));
      }
    });

    // When the whole queue has finished, rewind and stay paused so that the
    // UI never shows a "playing" state with nothing playing.
    _player.processingStateStream.listen((state) async {
      if (state == ProcessingState.completed) {
        await _player.pause();
        await _player.seek(Duration.zero, index: 0);
      }
    });
  }

  PlaybackState _transformEvent(PlaybackEvent event) {
    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (_player.playing) MediaControl.pause else MediaControl.play,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 2],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[_player.processingState]!,
      playing: _player.playing,
      updatePosition: _player.position,
      bufferedPosition: _player.bufferedPosition,
      speed: _player.speed,
      queueIndex: event.currentIndex,
      repeatMode: switch (_player.loopMode) {
        LoopMode.off => AudioServiceRepeatMode.none,
        LoopMode.one => AudioServiceRepeatMode.one,
        LoopMode.all => AudioServiceRepeatMode.all,
      },
      shuffleMode: _player.shuffleModeEnabled
          ? AudioServiceShuffleMode.all
          : AudioServiceShuffleMode.none,
    );
  }

  Future<void> _onPlayerError() async {
    final i = _player.currentIndex;
    if (i != null && i >= 0 && i < _songs.length) _errors.add(_songs[i]);
    try {
      if (_player.hasNext) await _player.seekToNext();
    } catch (_) {}
  }

  MediaItem _toItem(Song s) {
    final cover = _storage.coverFile(s);
    return MediaItem(
      id: s.id,
      title: s.title,
      artist: s.artist,
      album: s.album,
      duration: s.durationMs > 0 ? Duration(milliseconds: s.durationMs) : null,
      artUri: (cover != null && cover.existsSync())
          ? Uri.file(cover.path)
          : null,
    );
  }

  AudioSource _toSource(Song s) =>
      AudioSource.uri(Uri.file(_storage.audioFile(s).path));

  bool _exists(Song s) => _storage.audioFile(s).existsSync();

  void _publishQueue() => queue.add(_songs.map(_toItem).toList());

  // ---- queue loading ----

  /// Replaces the queue. Songs whose file is missing are skipped.
  /// Returns how many songs were skipped.
  Future<int> loadQueue(
    List<Song> songs, {
    int index = 0,
    Duration position = Duration.zero,
    bool play = true,
    bool? shuffle,
    AudioServiceRepeatMode? repeat,
  }) async {
    if (songs.isEmpty) return 0;
    final targetId = songs[index.clamp(0, songs.length - 1)].id;
    final playable = songs.where(_exists).toList();
    final skipped = songs.length - playable.length;
    if (playable.isEmpty) return skipped;

    var start = playable.indexWhere((s) => s.id == targetId);
    if (start < 0) start = 0;

    _songs = playable;
    _publishQueue();
    mediaItem.add(_toItem(playable[start]));

    final source = ConcatenatingAudioSource(
      children: playable.map(_toSource).toList(),
    );
    _source = source;
    try {
      await _player.setAudioSource(
        source,
        initialIndex: start,
        initialPosition: position,
      );
    } catch (_) {
      _errors.add(playable[start]);
      return skipped;
    }

    if (repeat != null) await setRepeatMode(repeat);
    if (shuffle != null)
      await setShuffleMode(
        shuffle ? AudioServiceShuffleMode.all : AudioServiceShuffleMode.none,
      );
    if (play) unawaited(_player.play());
    return skipped;
  }

  Future<void> addToQueue(List<Song> songs) async {
    final src = _source;
    final playable = songs.where(_exists).toList();
    if (src == null || _songs.isEmpty || playable.isEmpty) return;
    await src.addAll(playable.map(_toSource).toList());
    _songs = [..._songs, ...playable];
    _publishQueue();
  }

  Future<void> playNext(Song song) async {
    final src = _source;
    if (src == null || _songs.isEmpty || !_exists(song)) return;
    final at = min((_player.currentIndex ?? -1) + 1, _songs.length);
    await src.insert(at, _toSource(song));
    _songs = [..._songs]..insert(at, song);
    _publishQueue();
  }

  Future<void> removeAt(int index) async {
    final src = _source;
    if (src == null || index < 0 || index >= _songs.length) return;
    if (_songs.length == 1) {
      await _player.stop();
      _songs = [];
      _source = null;
      queue.add(const []);
      mediaItem.add(null);
      return;
    }
    await src.removeAt(index);
    _songs = [..._songs]..removeAt(index);
    _publishQueue();
  }

  Future<void> removeSongFromQueue(String songId) async {
    final i = _songs.indexWhere((s) => s.id == songId);
    if (i >= 0) await removeAt(i);
  }

  Future<void> moveItem(int from, int to) async {
    final src = _source;
    if (src == null || from == to) return;
    if (from < 0 || from >= _songs.length || to < 0 || to >= _songs.length) {
      return;
    }
    await src.move(from, to);
    final list = [..._songs];
    list.insert(to, list.removeAt(from));
    _songs = list;
    _publishQueue();
  }

  /// Replaces a song's info (e.g. after the user edited title/artist) in the
  /// queue and in the lock-screen / notification metadata.
  void refreshSong(Song updated) {
    final index = _songs.indexWhere((s) => s.id == updated.id);
    if (index < 0) return;
    _songs = [..._songs]..[index] = updated;
    _publishQueue();
    if (currentSongId == updated.id) mediaItem.add(_toItem(updated));
  }

  Future<void> setVolume(double v) => _player.setVolume(v.clamp(0.0, 1.0));

  // ---- AudioHandler overrides (called by system controls too) ----

  @override
  Future<void> play() => _player.play();

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
    await _player.stop();
    return super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() async {
    // LoopMode.one is for automatic end-of-track repetition. It must not
    // intercept an explicit Next command (UI, swipe, headset or system UI).
    // Temporarily disable it while resolving the next queue item, then
    // restore the user's repeat setting without changing that setting.
    final repeatCurrent = _player.loopMode == LoopMode.one;
    if (repeatCurrent) await _player.setLoopMode(LoopMode.off);
    try {
      await _player.seekToNext();
    } finally {
      if (repeatCurrent) await _player.setLoopMode(LoopMode.one);
    }
  }

  @override
  Future<void> skipToPrevious() => _player.seekToPrevious();

  @override
  Future<void> skipToQueueItem(int index) async {
    if (index < 0 || index >= _songs.length) return;
    await _player.seek(Duration.zero, index: index);
  }

  @override
  Future<void> setRepeatMode(AudioServiceRepeatMode repeatMode) async {
    await _player.setLoopMode(switch (repeatMode) {
      AudioServiceRepeatMode.none => LoopMode.off,
      AudioServiceRepeatMode.one => LoopMode.one,
      AudioServiceRepeatMode.all ||
      AudioServiceRepeatMode.group => LoopMode.all,
    });
    playbackState.add(playbackState.value.copyWith(repeatMode: repeatMode));
  }

  @override
  Future<void> setShuffleMode(AudioServiceShuffleMode shuffleMode) async {
    final enabled = shuffleMode != AudioServiceShuffleMode.none;
    if (enabled) await _player.shuffle();
    await _player.setShuffleModeEnabled(enabled);
    playbackState.add(playbackState.value.copyWith(shuffleMode: shuffleMode));
  }

  /// Keep playing when the task is swiped away (music player behaviour).
  @override
  Future<void> onTaskRemoved() async {}
}
