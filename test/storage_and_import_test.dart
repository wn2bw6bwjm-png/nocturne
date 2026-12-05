import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:nocturne_music/models/playlist.dart';
import 'package:nocturne_music/models/song.dart';
import 'package:nocturne_music/services/import_service.dart';
import 'package:nocturne_music/services/metadata_service.dart';
import 'package:nocturne_music/services/storage_service.dart';

void main() {
  late Directory tmp;
  late StorageService storage;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('nocturne_test_');
    storage = await StorageService.open(baseDir: tmp);
  });

  tearDown(() async {
    await storage.close();
    await tmp.delete(recursive: true);
  });

  Future<File> fakeAudio(String name, {int seed = 1, int size = 4096}) async {
    final rnd = Random(seed);
    final bytes = Uint8List.fromList(
      List.generate(size, (_) => rnd.nextInt(256)),
    );
    return File('${tmp.path}/$name').writeAsBytes(bytes);
  }

  ImportService makeImporter() =>
      ImportService(storage, MetadataService(durationProbe: (_) async => 0));

  test('playlists, songs and last playback persist across a restart', () async {
    final song = Song(
      id: 'abc',
      title: 'T',
      artist: 'A',
      album: 'B',
      durationMs: 1000,
      fileName: 'abc.mp3',
      addedAt: DateTime.now(),
    );
    await storage.putSong(song);
    final now = DateTime.now();
    await storage.putPlaylist(
      Playlist(
        id: 'p1',
        name: 'Mix',
        songIds: ['abc'],
        createdAt: now,
        updatedAt: now,
      ),
    );
    await storage.saveLastPlayback({
      'ids': ['abc'],
      'positionMs': 1234,
    });

    await storage.close();
    storage = await StorageService.open(baseDir: tmp);

    expect(storage.loadSongs().single.title, 'T');
    expect(storage.loadPlaylists().single.songIds, ['abc']);
    expect(storage.loadLastPlayback()!['positionMs'], 1234);
  });

  test(
    'import copies a file, falls back to the file name, skips duplicates',
    () async {
      final src = await fakeAudio('My Song.mp3');
      final importer = makeImporter();

      final first = await importer.importPaths([src.path]);
      expect(first.added, 1);
      final song = first.songs.single;
      expect(song.title, 'My Song'); // no tags -> file name
      expect(song.artist, 'Unknown Artist');
      expect(storage.audioFile(song).existsSync(), isTrue);

      final second = await importer.importPaths([src.path]);
      expect(second.duplicates, 1);
      expect(second.added, 0);
      expect(storage.loadSongs().length, 1);
    },
  );

  test('delete removes files, and the track can be imported again', () async {
    final src = await fakeAudio('a.flac', seed: 7);
    final importer = makeImporter();
    final r = await importer.importPaths([src.path]);
    final song = r.songs.single;

    await storage.deleteSong(song.id);
    expect(storage.loadSongs(), isEmpty);
    expect(storage.audioFile(song).existsSync(), isFalse);

    final again = await importer.importPaths([src.path]);
    expect(again.added, 1);
  });

  test(
    'a missing file behind an existing record is restored on re-import',
    () async {
      final src = await fakeAudio('b.wav', seed: 9);
      final importer = makeImporter();
      final song = (await importer.importPaths([src.path])).songs.single;

      storage.audioFile(song).deleteSync(); // simulate lost file
      final again = await importer.importPaths([src.path]);
      expect(again.restored, 1);
      expect(storage.audioFile(song).existsSync(), isTrue);
      expect(storage.loadSongs().length, 1);
    },
  );

  test(
    'unsupported extensions and missing sources are reported as failed',
    () async {
      final txt = await fakeAudio('notes.txt');
      final importer = makeImporter();
      final r = await importer.importPaths([txt.path, '${tmp.path}/ghost.mp3']);
      expect(r.added, 0);
      expect(r.failed.length, 2);
      expect(ImportService.isSupported('x.OPUS'), isTrue);
      expect(ImportService.isSupported('x.wma'), isFalse);
    },
  );

  test('importing several files reports progress', () async {
    final files = [
      for (var i = 0; i < 3; i++) await fakeAudio('t$i.ogg', seed: 20 + i),
    ];
    final progress = <int>[];
    final r = await makeImporter().importPaths(
      files.map((f) => f.path).toList(),
      onProgress: (d, t) => progress.add(d),
    );
    expect(r.added, 3);
    expect(progress, [1, 2, 3]);
    expect(await storage.usedBytes(), greaterThan(0));
  });
}
