import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:hive/hive.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/playlist.dart';
import '../models/song.dart';

/// Local persistence: Hive boxes (JSON strings, no code generation) plus the
/// app's private music and covers directories. Everything stays on the device.
class StorageService {
  StorageService._(
    this._songs,
    this._playlists,
    this._state,
    this.musicDir,
    this.coversDir,
  );

  final Box<String> _songs;
  final Box<String> _playlists;
  final Box<String> _state;
  final Directory musicDir;
  final Directory coversDir;

  /// [baseDir] is only overridden by tests.
  static Future<StorageService> open({Directory? baseDir}) async {
    final base = baseDir ?? await getApplicationDocumentsDirectory();
    final hiveDir = Directory(p.join(base.path, 'nocturne_db'))
      ..createSync(recursive: true);
    Hive.init(hiveDir.path);
    final songs = await Hive.openBox<String>('songs');
    final playlists = await Hive.openBox<String>('playlists');
    final state = await Hive.openBox<String>('state');
    final music = Directory(p.join(base.path, 'music'))
      ..createSync(recursive: true);
    final covers = Directory(p.join(base.path, 'covers'))
      ..createSync(recursive: true);
    return StorageService._(songs, playlists, state, music, covers);
  }

  Future<void> close() => Hive.close();

  // ---- songs ----

  List<Song> loadSongs() {
    final out = <Song>[];
    for (final raw in _songs.values) {
      try {
        out.add(Song.fromJson(jsonDecode(raw) as Map<String, dynamic>));
      } catch (_) {
        // Skip corrupted record instead of crashing on startup.
      }
    }
    return out;
  }

  Song? getSong(String id) {
    final raw = _songs.get(id);
    if (raw == null) return null;
    try {
      return Song.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> putSong(Song song) =>
      _songs.put(song.id, jsonEncode(song.toJson()));

  Future<void> putSongs(Iterable<Song> songs) =>
      _songs.putAll({for (final s in songs) s.id: jsonEncode(s.toJson())});

  /// Removes the record and (optionally) the copied audio file and cover.
  Future<void> deleteSong(String id, {bool deleteFiles = true}) async {
    final song = getSong(id);
    await _songs.delete(id);
    if (deleteFiles && song != null) {
      await _safeDelete(audioFile(song));
      final cover = coverFile(song);
      if (cover != null) await _safeDelete(cover);
    }
  }

  File audioFile(Song song) => File(p.join(musicDir.path, song.fileName));

  File? coverFile(Song song) => song.coverFile == null
      ? null
      : File(p.join(coversDir.path, song.coverFile!));

  Future<File> writeCover(String id, Uint8List bytes, String ext) async {
    final file = File(p.join(coversDir.path, '$id.$ext'));
    return file.writeAsBytes(bytes, flush: true);
  }

  Future<void> _safeDelete(File f) async {
    try {
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  // ---- playlists ----

  List<Playlist> loadPlaylists() {
    final out = <Playlist>[];
    for (final raw in _playlists.values) {
      try {
        out.add(Playlist.fromJson(jsonDecode(raw) as Map<String, dynamic>));
      } catch (_) {}
    }
    out.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return out;
  }

  Future<void> putPlaylist(Playlist pl) =>
      _playlists.put(pl.id, jsonEncode(pl.toJson()));

  Future<void> deletePlaylist(String id) => _playlists.delete(id);

  // ---- last playback ----

  static const _lastPlaybackKey = 'last_playback';

  Future<void> saveLastPlayback(Map<String, dynamic> snapshot) =>
      _state.put(_lastPlaybackKey, jsonEncode(snapshot));

  Map<String, dynamic>? loadLastPlayback() {
    final raw = _state.get(_lastPlaybackKey);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> clearLastPlayback() => _state.delete(_lastPlaybackKey);

  // ---- stats ----

  /// Bytes used by imported audio and cached covers.
  Future<int> usedBytes() async {
    var total = 0;
    for (final dir in [musicDir, coversDir]) {
      if (!await dir.exists()) continue;
      await for (final e in dir.list(recursive: true, followLinks: false)) {
        if (e is File) {
          try {
            total += await e.length();
          } catch (_) {}
        }
      }
    }
    return total;
  }
}
