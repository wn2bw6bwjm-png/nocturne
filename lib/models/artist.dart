import 'song.dart';

class Artist {
  const Artist({
    required this.name,
    required this.songs,
    required this.albumCount,
  });

  final String name;
  final List<Song> songs;
  final int albumCount;

  Song get cover =>
      songs.firstWhere((s) => s.coverFile != null, orElse: () => songs.first);
}
