import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/format.dart';
import '../core/utils/library_utils.dart';
import '../models/artist.dart';
import '../models/song.dart';
import '../services/import_service.dart';
import 'app_providers.dart';
import 'playlist_provider.dart';

class LibraryNotifier extends Notifier<List<Song>> {
  @override
  List<Song> build() => ref.watch(storageProvider).loadSongs();

  void addAll(Iterable<Song> songs) {
    final map = {for (final s in state) s.id: s};
    for (final s in songs) {
      map[s.id] = s;
    }
    state = map.values.toList();
  }

  Future<void> toggleFavourite(String id) async {
    final i = state.indexWhere((s) => s.id == id);
    if (i < 0) return;
    final updated = state[i].copyWith(isFavourite: !state[i].isFavourite);
    state = [...state]..[i] = updated;
    await ref.read(storageProvider).putSong(updated);
  }

  /// Edits the title and artist shown in the app. The audio file itself is
  /// not modified. An empty artist becomes "Unknown Artist".
  Future<void> updateInfo(
    String id, {
    required String title,
    required String artist,
  }) async {
    final i = state.indexWhere((s) => s.id == id);
    final cleanTitle = title.trim();
    if (i < 0 || cleanTitle.isEmpty) return;
    final cleanArtist = artist.trim().isEmpty
        ? AppConstants.unknownArtist
        : artist.trim();
    final updated = state[i].copyWith(title: cleanTitle, artist: cleanArtist);
    state = [...state]..[i] = updated;
    await ref.read(storageProvider).putSong(updated);
    ref.read(audioHandlerProvider).refreshSong(updated);
  }

  Future<void> updateCover(String id, String coverFile) async {
    final i = state.indexWhere((s) => s.id == id);
    if (i < 0) return;
    final updated = state[i].copyWith(coverFile: coverFile);
    state = [...state]..[i] = updated;
    await ref.read(storageProvider).putSong(updated);
  }

  Future<void> markPlayed(String id) async {
    final i = state.indexWhere((s) => s.id == id);
    if (i < 0) return;
    final updated = state[i].copyWith(
      lastPlayedAt: DateTime.now(),
      playCount: state[i].playCount + 1,
    );
    state = [...state]..[i] = updated;
    await ref.read(storageProvider).putSong(updated);
  }

  Future<void> delete(String id) async {
    await ref.read(audioHandlerProvider).removeSongFromQueue(id);
    await ref.read(storageProvider).deleteSong(id);
    state = state.where((s) => s.id != id).toList();
    await ref.read(playlistProvider.notifier).removeSongEverywhere(id);
    _dropMissing(id);
  }

  Future<void> clearHistory() async {
    final storage = ref.read(storageProvider);
    final next = <Song>[];
    for (final s in state) {
      if (s.lastPlayedAt != null || s.playCount > 0) {
        final c = s.copyWith(clearLastPlayed: true, playCount: 0);
        await storage.putSong(c);
        next.add(c);
      } else {
        next.add(s);
      }
    }
    state = next;
    await storage.clearLastPlayback();
  }

  /// Flags songs whose audio file has disappeared from app storage.
  void checkFiles() {
    final storage = ref.read(storageProvider);
    final missing = <String>{
      for (final s in state)
        if (!storage.audioFile(s).existsSync()) s.id,
    };
    ref.read(missingIdsProvider.notifier).state = missing;
  }

  /// Removes library records for tracks whose file is gone. Returns count.
  Future<int> removeMissing() async {
    final ids = ref.read(missingIdsProvider).toList();
    for (final id in ids) {
      await delete(id);
    }
    return ids.length;
  }

  void _dropMissing(String id) {
    final cur = ref.read(missingIdsProvider);
    if (cur.contains(id)) {
      ref.read(missingIdsProvider.notifier).state = {...cur}..remove(id);
    }
  }
}

final libraryProvider = NotifierProvider<LibraryNotifier, List<Song>>(
  LibraryNotifier.new,
);

final missingIdsProvider = StateProvider<Set<String>>((ref) => <String>{});

final songsByIdProvider = Provider<Map<String, Song>>(
  (ref) => {for (final s in ref.watch(libraryProvider)) s.id: s},
);

final recentlyAddedProvider = Provider<List<Song>>((ref) {
  final list = [...ref.watch(libraryProvider)]
    ..sort((a, b) => b.addedAt.compareTo(a.addedAt));
  return list;
});

final recentlyPlayedProvider = Provider<List<Song>>((ref) {
  final list =
      ref.watch(libraryProvider).where((s) => s.lastPlayedAt != null).toList()
        ..sort((a, b) => b.lastPlayedAt!.compareTo(a.lastPlayedAt!));
  return list;
});

final favouritesProvider = Provider<List<Song>>((ref) {
  final list = ref.watch(libraryProvider).where((s) => s.isFavourite).toList()
    ..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
  return list;
});

final artistsProvider = Provider<List<Artist>>(
  (ref) => buildArtists(ref.watch(libraryProvider)),
);

// ---- library view state ----

enum LibraryTab {
  allSongs('All Songs'),
  artists('Artists'),
  favourites('Favourites'),
  recentlyPlayed('Recently Played'),
  recentlyAdded('Recently Added');

  const LibraryTab(this.label);
  final String label;
}

final libraryTabProvider = StateProvider<LibraryTab>(
  (ref) => LibraryTab.allSongs,
);
final searchQueryProvider = StateProvider<String>((ref) => '');
final sortProvider = StateProvider<SortState>(
  (ref) => const SortState(SortMode.title, true),
);

// ---- importing ----

class ImportState {
  const ImportState({this.busy = false, this.done = 0, this.total = 0});
  final bool busy;
  final int done;
  final int total;
}

class ImportController extends Notifier<ImportState> {
  @override
  ImportState build() => const ImportState();

  Future<void> importFiles() async {
    if (state.busy) return;
    try {
      final paths = await ref.read(importServiceProvider).pickFilePaths();
      if (paths == null || paths.isEmpty) return;
      await _run(paths);
    } on ImportException catch (e) {
      _say(e.message);
    } catch (_) {
      _say('Import failed. Please try again.');
    }
  }

  Future<void> importFolder() async {
    if (state.busy) return;
    try {
      final service = ref.read(importServiceProvider);
      final dir = await service.pickFolderPath();
      if (dir == null) return;
      if (!await service.ensureReadPermission()) {
        throw const ImportException(
          'Allow access to audio files to import a folder, or pick files instead.',
        );
      }
      final paths = service.listAudioInFolder(dir);
      if (paths.isEmpty) {
        throw const ImportException('No supported audio files in that folder.');
      }
      await _run(paths);
    } on ImportException catch (e) {
      _say(e.message);
    } catch (_) {
      _say('Import failed. Please try again.');
    }
  }

  Future<void> _run(List<String> paths) async {
    final service = ref.read(importServiceProvider);
    state = ImportState(busy: true, done: 0, total: paths.length);
    try {
      final r = await service.importPaths(
        paths,
        onProgress: (d, t) =>
            state = ImportState(busy: true, done: d, total: t),
      );
      ref.read(libraryProvider.notifier)
        ..addAll(r.songs)
        ..checkFiles();
      await service.clearPickerCache();
      _say(_summary(r));
    } finally {
      state = const ImportState();
    }
  }

  String _summary(ImportResult r) {
    final parts = <String>[];
    if (r.added > 0) parts.add('Added ${plural(r.added, 'track')}');
    if (r.restored > 0) parts.add('restored ${r.restored}');
    if (r.duplicates > 0) parts.add('${r.duplicates} already in library');
    if (r.failed.isNotEmpty) parts.add('${r.failed.length} failed');
    if (parts.isEmpty) return 'Nothing to import';
    final text = parts.join(', ');
    return text[0].toUpperCase() + text.substring(1);
  }

  void _say(String text) =>
      ref.read(uiMessageProvider.notifier).state = UiMessage(text);
}

final importControllerProvider =
    NotifierProvider<ImportController, ImportState>(ImportController.new);
