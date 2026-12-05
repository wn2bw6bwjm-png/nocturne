import '../constants/app_constants.dart';
import '../../models/album.dart';
import '../../models/artist.dart';
import '../../models/song.dart';

enum SortMode { title, artist, duration, dateAdded }

extension SortModeLabel on SortMode {
  String get label => switch (this) {
    SortMode.title => 'Alphabetical',
    SortMode.artist => 'Artist',
    SortMode.duration => 'Duration',
    SortMode.dateAdded => 'Date added',
  };
}

class SortState {
  const SortState(this.mode, this.ascending);
  final SortMode mode;
  final bool ascending;
}

int _cmpText(String a, String b) => a.toLowerCase().compareTo(b.toLowerCase());

List<Song> sortSongs(Iterable<Song> songs, SortState sort) {
  final list = songs.toList();
  int cmp(Song a, Song b) {
    switch (sort.mode) {
      case SortMode.title:
        return _cmpText(a.title, b.title);
      case SortMode.artist:
        final c = _cmpText(a.artist, b.artist);
        return c != 0 ? c : _cmpText(a.title, b.title);
      case SortMode.duration:
        return a.durationMs.compareTo(b.durationMs);
      case SortMode.dateAdded:
        return a.addedAt.compareTo(b.addedAt);
    }
  }

  list.sort((a, b) => sort.ascending ? cmp(a, b) : cmp(b, a));
  return list;
}

/// Matches title and artist. Every whitespace-separated word must match.
List<Song> filterSongs(Iterable<Song> songs, String query) {
  final words = query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList();
  if (words.isEmpty) return songs.toList();
  return songs.where((s) {
    final key = s.searchKey;
    return words.every(key.contains);
  }).toList();
}

/// Reorders with the semantics of Flutter's ReorderableListView.onReorder.
List<T> reorderList<T>(List<T> list, int oldIndex, int newIndex) {
  final out = List<T>.of(list);
  if (oldIndex < 0 || oldIndex >= out.length) return out;
  var target = newIndex;
  if (target > oldIndex) target -= 1;
  target = target.clamp(0, out.length - 1);
  final item = out.removeAt(oldIndex);
  out.insert(target, item);
  return out;
}

List<Album> buildAlbums(Iterable<Song> songs) {
  final groups = <String, List<Song>>{};
  for (final s in songs) {
    final unknown = s.album == AppConstants.unknownAlbum;
    final key = unknown
        ? 'unknown:${s.artist.toLowerCase()}'
        : s.album.toLowerCase();
    groups.putIfAbsent(key, () => []).add(s);
  }
  final albums = <Album>[];
  for (final list in groups.values) {
    list.sort(
      (a, b) => _cmpText(
        a.originalName.isEmpty ? a.title : a.originalName,
        b.originalName.isEmpty ? b.title : b.originalName,
      ),
    );
    final artists = list.map((s) => s.artist.toLowerCase()).toSet();
    albums.add(
      Album(
        name: list.first.album,
        artist: artists.length == 1 ? list.first.artist : 'Various Artists',
        songs: list,
      ),
    );
  }
  albums.sort((a, b) => _cmpText(a.name, b.name));
  return albums;
}

List<Artist> buildArtists(Iterable<Song> songs) {
  final groups = <String, List<Song>>{};
  for (final s in songs) {
    groups.putIfAbsent(s.artist.toLowerCase(), () => []).add(s);
  }
  final artists = <Artist>[];
  for (final list in groups.values) {
    list.sort((a, b) => _cmpText(a.title, b.title));
    artists.add(
      Artist(
        name: list.first.artist,
        songs: list,
        albumCount: list.map((s) => s.album.toLowerCase()).toSet().length,
      ),
    );
  }
  artists.sort((a, b) => _cmpText(a.name, b.name));
  return artists;
}
