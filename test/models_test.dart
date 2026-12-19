import 'package:flutter_test/flutter_test.dart';
import 'package:nocturne_music/models/playlist.dart';
import 'package:nocturne_music/models/song.dart';

Song _song({String id = 'a'}) => Song(
  id: id,
  title: 'Title',
  artist: 'Artist',
  album: 'Album',
  durationMs: 123456,
  fileName: '$id.flac',
  addedAt: DateTime.fromMillisecondsSinceEpoch(1000),
  coverFile: '$id.jpg',
  originalName: 'orig.flac',
  sizeBytes: 42,
  isFavourite: true,
  lastPlayedAt: DateTime.fromMillisecondsSinceEpoch(2000),
  playCount: 3,
);

void main() {
  test('Song survives a JSON round trip', () {
    final s = _song();
    final r = Song.fromJson(s.toJson());
    expect(r.id, s.id);
    expect(r.title, s.title);
    expect(r.durationMs, 123456);
    expect(r.coverFile, 'a.jpg');
    expect(r.isFavourite, isTrue);
    expect(r.lastPlayedAt, s.lastPlayedAt);
    expect(r.playCount, 3);
    expect(r.format, 'FLAC');
  });

  test('Song.fromJson tolerates missing optional fields', () {
    final s = Song.fromJson({'id': 'x', 'fileName': 'x.mp3'});
    expect(s.title, 'Untitled');
    expect(s.artist, 'Unknown Artist');
    expect(s.lastPlayedAt, isNull);
    expect(s.durationMs, 0);
  });

  test('copyWith can clear play history', () {
    final cleared = _song().copyWith(clearLastPlayed: true, playCount: 0);
    expect(cleared.lastPlayedAt, isNull);
    expect(cleared.playCount, 0);
  });

  test('Playlist JSON round trip keeps order', () {
    final now = DateTime.fromMillisecondsSinceEpoch(5000);
    final p = Playlist(
      id: 'p',
      name: 'Night',
      songIds: ['c', 'a', 'b'],
      createdAt: now,
      updatedAt: now,
    );
    final r = Playlist.fromJson(p.toJson());
    expect(r.songIds, ['c', 'a', 'b']);
    expect(r.name, 'Night');
  });
}
