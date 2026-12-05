import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:audio_metadata_reader/audio_metadata_reader.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path/path.dart' as p;

import '../core/constants/app_constants.dart';

class ParsedMetadata {
  const ParsedMetadata({
    required this.title,
    required this.artist,
    required this.album,
    required this.durationMs,
    this.coverBytes,
    this.coverExt = 'jpg',
  });

  final String title;
  final String artist;
  final String album;
  final int durationMs;
  final Uint8List? coverBytes;
  final String coverExt;
}

class _RawMeta {
  const _RawMeta({
    this.title,
    this.artist,
    this.album,
    this.durationMs = 0,
    this.cover,
  });

  final String? title;
  final String? artist;
  final String? album;
  final int durationMs;
  final Uint8List? cover;
}

/// Runs in a background isolate. Pure Dart, no platform channels.
_RawMeta _readRaw(String path) {
  try {
    final md = readMetadata(File(path), getImage: true);
    final pics = md.pictures;
    return _RawMeta(
      title: md.title,
      artist: md.artist,
      album: md.album,
      durationMs: md.duration?.inMilliseconds ?? 0,
      cover: pics.isNotEmpty ? pics.first.bytes : null,
    );
  } catch (_) {
    // Unsupported container (e.g. raw ADTS .aac) or broken tags.
    return const _RawMeta();
  }
}

typedef DurationProbe = Future<int> Function(String path);

Future<int> _probeWithPlayer(String path) async {
  final player = AudioPlayer();
  try {
    final d = await player.setFilePath(path);
    return d?.inMilliseconds ?? 0;
  } catch (_) {
    return 0;
  } finally {
    await player.dispose();
  }
}

class MetadataService {
  MetadataService({DurationProbe? durationProbe})
    : _probe = durationProbe ?? _probeWithPlayer;

  final DurationProbe _probe;

  /// Reads tags and falls back to the file name when they are missing.
  Future<ParsedMetadata> read(String path, {String? fallbackName}) async {
    final raw = await Isolate.run(() => _readRaw(path));

    String clean(String? v) => (v ?? '').trim();
    final nameFallback = (fallbackName ?? p.basenameWithoutExtension(path))
        .trim();

    final title = clean(raw.title).isNotEmpty ? clean(raw.title) : nameFallback;
    final artist = clean(raw.artist).isNotEmpty
        ? clean(raw.artist)
        : AppConstants.unknownArtist;
    final album = clean(raw.album).isNotEmpty
        ? clean(raw.album)
        : AppConstants.unknownAlbum;

    var durationMs = raw.durationMs;
    if (durationMs <= 0) durationMs = await _probe(path);

    return ParsedMetadata(
      title: title.isEmpty ? 'Untitled' : title,
      artist: artist,
      album: album,
      durationMs: durationMs,
      coverBytes: raw.cover,
      coverExt: _sniffImageExt(raw.cover),
    );
  }

  static String _sniffImageExt(Uint8List? b) {
    if (b != null && b.length > 4 && b[0] == 0x89 && b[1] == 0x50) return 'png';
    return 'jpg';
  }
}
