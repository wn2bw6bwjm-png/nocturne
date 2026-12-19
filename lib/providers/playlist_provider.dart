import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/library_utils.dart';
import '../models/playlist.dart';
import 'app_providers.dart';

class PlaylistNotifier extends Notifier<List<Playlist>> {
  @override
  List<Playlist> build() => ref.watch(storageProvider).loadPlaylists();

  Future<void> _save(Playlist pl) async {
    state = [for (final p in state) p.id == pl.id ? pl : p];
    await ref.read(storageProvider).putPlaylist(pl);
  }

  Playlist? byId(String id) {
    for (final p in state) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<Playlist> create(
    String name, {
    List<String> songIds = const [],
  }) async {
    final now = DateTime.now();
    final pl = Playlist(
      id: now.microsecondsSinceEpoch.toRadixString(36),
      name: name.trim().isEmpty ? 'New playlist' : name.trim(),
      songIds: List.of(songIds),
      createdAt: now,
      updatedAt: now,
    );
    state = [...state, pl];
    await ref.read(storageProvider).putPlaylist(pl);
    return pl;
  }

  Future<void> rename(String id, String name) async {
    final pl = byId(id);
    if (pl == null || name.trim().isEmpty) return;
    await _save(pl.copyWith(name: name.trim()));
  }

  Future<void> updateCover(String id, String coverFile) async {
    final pl = byId(id);
    if (pl == null) return;
    await _save(pl.copyWith(coverFile: coverFile));
  }

  Future<void> delete(String id) async {
    state = state.where((p) => p.id != id).toList();
    await ref.read(storageProvider).deletePlaylist(id);
  }

  /// Appends songs that are not already in the playlist. Returns how many.
  Future<int> addSongs(String id, List<String> songIds) async {
    final pl = byId(id);
    if (pl == null) return 0;
    final existing = pl.songIds.toSet();
    final fresh = <String>[];
    for (final s in songIds) {
      if (existing.add(s)) fresh.add(s);
    }
    if (fresh.isEmpty) return 0;
    await _save(pl.copyWith(songIds: [...pl.songIds, ...fresh]));
    return fresh.length;
  }

  Future<void> removeAt(String id, int index) async {
    final pl = byId(id);
    if (pl == null || index < 0 || index >= pl.songIds.length) return;
    await _save(pl.copyWith(songIds: [...pl.songIds]..removeAt(index)));
  }

  /// [newIndex] follows ReorderableListView semantics.
  Future<void> reorder(String id, int oldIndex, int newIndex) async {
    final pl = byId(id);
    if (pl == null) return;
    await _save(
      pl.copyWith(songIds: reorderList(pl.songIds, oldIndex, newIndex)),
    );
  }

  Future<void> removeSongEverywhere(String songId) async {
    for (final pl in state.where((p) => p.songIds.contains(songId)).toList()) {
      await _save(
        pl.copyWith(songIds: pl.songIds.where((s) => s != songId).toList()),
      );
    }
  }

  /// Drops ids that no longer exist in the library.
  Future<void> pruneMissing(Set<String> validIds) async {
    for (final pl in state.toList()) {
      final kept = pl.songIds.where(validIds.contains).toList();
      if (kept.length != pl.songIds.length) {
        await _save(pl.copyWith(songIds: kept));
      }
    }
  }
}

final playlistProvider = NotifierProvider<PlaylistNotifier, List<Playlist>>(
  PlaylistNotifier.new,
);

final playlistByIdProvider = Provider.family<Playlist?, String>((ref, id) {
  for (final p in ref.watch(playlistProvider)) {
    if (p.id == id) return p;
  }
  return null;
});
