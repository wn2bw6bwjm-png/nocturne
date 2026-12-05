class AppConstants {
  static const appName = 'Nocturne Music';
  static const shortName = 'Nocturne';
  static const version = '1.0.0';
  static const license = 'MIT License';

  /// Audio formats the importer accepts (lower-case, without dot).
  static const supportedExtensions = <String>[
    'mp3',
    'flac',
    'wav',
    'aac',
    'm4a',
    'ogg',
    'opus',
  ];

  static const unknownArtist = 'Unknown Artist';
  static const unknownAlbum = 'Unknown Album';

  static const sleepPresetsMinutes = <int>[5, 10, 15, 30, 45, 60, 90];
  static const skipOptionsSeconds = <int>[5, 10, 15, 30];

  static const notificationChannelId = 'dev.nocturne.music.playback';
  static const notificationChannelName = 'Nocturne playback';
}
