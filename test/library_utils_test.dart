import 'package:flutter_test/flutter_test.dart';
import 'package:nocturne_music/core/utils/format.dart';
import 'package:nocturne_music/core/utils/library_utils.dart';
import 'package:nocturne_music/models/song.dart';

Song s(
  String id,
  String title,
  String artist,
  String album,
  int ms,
  int added,
) => Song(
  id: id,
  title: title,
  artist: artist,
  album: album,
  durationMs: ms,
  fileName: '$id.mp3',
  originalName: '$id.mp3',
  addedAt: DateTime.fromMillisecondsSinceEpoch(added),
);

void main() {
  final songs = [
    s('1', 'Charlie', 'Zed', 'Night', 200000, 3),
    s('2', 'alpha', 'Yan', 'Night', 100000, 1),
    s('3', 'Bravo', 'Zed', 'Unknown Album', 300000, 2),
  ];

  List<String> ids(List<Song> l) => l.map((e) => e.id).toList();

  test('sort alphabetical is case-insensitive', () {
    expect(ids(sortSongs(songs, const SortState(SortMode.title, true))), [
      '2',
      '3',
      '1',
    ]);
    expect(ids(sortSongs(songs, const SortState(SortMode.title, false))), [
      '1',
      '3',
      '2',
    ]);
  });

  test('sort by artist then title', () {
    expect(ids(sortSongs(songs, const SortState(SortMode.artist, true))), [
      '2',
      '3',
      '1',
    ]);
  });

  test('sort by duration and date added', () {
    expect(ids(sortSongs(songs, const SortState(SortMode.duration, true))), [
      '2',
      '1',
      '3',
    ]);
    expect(ids(sortSongs(songs, const SortState(SortMode.dateAdded, false))), [
      '1',
      '3',
      '2',
    ]);
  });

  test('search matches title and artist, all words required, ignores album', () {
    expect(ids(filterSongs(songs, 'alpha')), ['2']);
    expect(ids(filterSongs(songs, 'zed')), ['1', '3']);
    expect(ids(filterSongs(songs, 'zed charlie')), ['1']);
    expect(ids(filterSongs(songs, '   ')), ['1', '2', '3']);
    expect(filterSongs(songs, 'nothing'), isEmpty);
    // 'Night' is only an album name, so it must not match.
    expect(filterSongs(songs, 'night'), isEmpty);
  });

  test('reorderList follows ReorderableListView semantics', () {
    expect(reorderList([1, 2, 3, 4], 0, 3), [2, 3, 1, 4]);
    expect(reorderList([1, 2, 3, 4], 3, 0), [4, 1, 2, 3]);
    expect(reorderList([1, 2, 3, 4], 1, 4), [1, 3, 4, 2]);
    expect(reorderList([1, 2], 5, 0), [1, 2]);
  });

  test('albums group by album name; unknown albums group per artist', () {
    final albums = buildAlbums(songs);
    expect(albums.length, 2);
    final night = albums.firstWhere((a) => a.name == 'Night');
    expect(night.songs.length, 2);
    expect(night.artist, 'Various Artists');
    final unknown = albums.firstWhere((a) => a.name == 'Unknown Album');
    expect(unknown.artist, 'Zed');
  });

  test('artists are grouped and sorted', () {
    final artists = buildArtists(songs);
    expect(artists.map((a) => a.name), ['Yan', 'Zed']);
    expect(artists.last.songs.length, 2);
    expect(artists.last.albumCount, 2);
  });

  test('formatters', () {
    expect(formatMs(0), '0:00');
    expect(formatMs(65000), '1:05');
    expect(formatMs(3725000), '1:02:05');
    expect(formatBytes(512), '512 B');
    expect(formatBytes(1536), '1.5 KB');
    expect(formatBytes(5 * 1024 * 1024), '5.0 MB');
    expect(formatTotal(90 * 60000), '1 h 30 min');
    expect(plural(1, 'track'), '1 track');
    expect(plural(2, 'track'), '2 tracks');
    expect(stableHash('abc'), stableHash('abc'));
    expect(stableHash('abc') == stableHash('abd'), isFalse);
  });
}
