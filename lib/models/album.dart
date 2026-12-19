import 'song.dart';

class Album {
  const Album({required this.name, required this.artist, required this.songs});

  final String name;
  final String artist;
  final List<Song> songs;

  String get key => '$name\u0000$artist';

  Song get cover =>
      songs.firstWhere((s) => s.coverFile != null, orElse: () => songs.first);

  int get totalDurationMs => songs.fold(0, (a, s) => a + s.durationMs);
}
