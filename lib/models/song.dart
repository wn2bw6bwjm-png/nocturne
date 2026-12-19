import 'package:path/path.dart' as p;

class Song {
  const Song({
    required this.id,
    required this.title,
    required this.artist,
    required this.album,
    required this.durationMs,
    required this.fileName,
    required this.addedAt,
    this.coverFile,
    this.originalName = '',
    this.sizeBytes = 0,
    this.isFavourite = false,
    this.lastPlayedAt,
    this.playCount = 0,
  });

  /// Content fingerprint (sha1). Also used as the stored file's base name.
  final String id;
  final String title;
  final String artist;
  final String album;
  final int durationMs;

  /// File name inside the app's music directory (NOT an absolute path:
  /// iOS changes the container path between launches/updates).
  final String fileName;

  /// File name inside the app's covers directory, if the file has artwork.
  final String? coverFile;
  final String originalName;
  final int sizeBytes;
  final DateTime addedAt;
  final bool isFavourite;
  final DateTime? lastPlayedAt;
  final int playCount;

  Duration get duration => Duration(milliseconds: durationMs);

  String get format =>
      p.extension(fileName).replaceFirst('.', '').toUpperCase();

  /// Lower-cased text used by search (title and artist).
  String get searchKey => '$title $artist'.toLowerCase();

  Song copyWith({
    String? title,
    String? artist,
    String? album,
    int? durationMs,
    String? coverFile,
    bool? isFavourite,
    DateTime? lastPlayedAt,
    bool clearLastPlayed = false,
    int? playCount,
  }) {
    return Song(
      id: id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      album: album ?? this.album,
      durationMs: durationMs ?? this.durationMs,
      fileName: fileName,
      addedAt: addedAt,
      coverFile: coverFile ?? this.coverFile,
      originalName: originalName,
      sizeBytes: sizeBytes,
      isFavourite: isFavourite ?? this.isFavourite,
      lastPlayedAt: clearLastPlayed
          ? null
          : (lastPlayedAt ?? this.lastPlayedAt),
      playCount: playCount ?? this.playCount,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'artist': artist,
    'album': album,
    'durationMs': durationMs,
    'fileName': fileName,
    'coverFile': coverFile,
    'originalName': originalName,
    'sizeBytes': sizeBytes,
    'addedAt': addedAt.millisecondsSinceEpoch,
    'isFavourite': isFavourite,
    'lastPlayedAt': lastPlayedAt?.millisecondsSinceEpoch,
    'playCount': playCount,
  };

  factory Song.fromJson(Map<String, dynamic> j) {
    final played = (j['lastPlayedAt'] as num?)?.toInt();
    return Song(
      id: j['id'] as String,
      title: (j['title'] as String?) ?? 'Untitled',
      artist: (j['artist'] as String?) ?? 'Unknown Artist',
      album: (j['album'] as String?) ?? 'Unknown Album',
      durationMs: (j['durationMs'] as num?)?.toInt() ?? 0,
      fileName: j['fileName'] as String,
      coverFile: j['coverFile'] as String?,
      originalName: (j['originalName'] as String?) ?? '',
      sizeBytes: (j['sizeBytes'] as num?)?.toInt() ?? 0,
      addedAt: DateTime.fromMillisecondsSinceEpoch(
        (j['addedAt'] as num?)?.toInt() ?? 0,
      ),
      isFavourite: (j['isFavourite'] as bool?) ?? false,
      lastPlayedAt: played == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(played),
      playCount: (j['playCount'] as num?)?.toInt() ?? 0,
    );
  }
}
