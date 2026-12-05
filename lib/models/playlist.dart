class Playlist {
  const Playlist({
    required this.id,
    required this.name,
    required this.songIds,
    required this.createdAt,
    required this.updatedAt,
    this.coverFile,
  });

  final String id;
  final String name;
  final List<String> songIds;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? coverFile;

  Playlist copyWith({String? name, List<String>? songIds, String? coverFile}) =>
      Playlist(
        id: id,
        name: name ?? this.name,
        songIds: songIds ?? this.songIds,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
        coverFile: coverFile ?? this.coverFile,
      );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'songIds': songIds,
    'createdAt': createdAt.millisecondsSinceEpoch,
    'updatedAt': updatedAt.millisecondsSinceEpoch,
    'coverFile': coverFile,
  };

  factory Playlist.fromJson(Map<String, dynamic> j) => Playlist(
    id: j['id'] as String,
    name: (j['name'] as String?) ?? 'Playlist',
    songIds: ((j['songIds'] as List?) ?? const []).whereType<String>().toList(),
    createdAt: DateTime.fromMillisecondsSinceEpoch(
      (j['createdAt'] as num?)?.toInt() ?? 0,
    ),
    updatedAt: DateTime.fromMillisecondsSinceEpoch(
      (j['updatedAt'] as num?)?.toInt() ?? 0,
    ),
    coverFile: j['coverFile'] as String?,
  );
}
