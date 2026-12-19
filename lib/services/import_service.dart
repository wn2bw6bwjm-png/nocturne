import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:permission_handler/permission_handler.dart';

import '../core/constants/app_constants.dart';
import '../models/song.dart';
import 'metadata_service.dart';
import 'storage_service.dart';

class ImportException implements Exception {
  const ImportException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ImportResult {
  int added = 0;
  int duplicates = 0;
  int restored = 0;
  final List<String> failed = [];
  final List<Song> songs = [];

  int get total => added + duplicates + restored + failed.length;
}

class ImportService {
  ImportService(this._storage, this._meta);

  final StorageService _storage;
  final MetadataService _meta;

  static bool isSupported(String path) {
    final ext = p.extension(path).replaceFirst('.', '').toLowerCase();
    return AppConstants.supportedExtensions.contains(ext);
  }

  // ---- picking ----

  /// Opens the system file picker. Returns null when the user cancels.
  Future<List<String>?> pickFilePaths() async {
    final result = await FilePicker.platform.pickFiles(
      allowMultiple: true,
      type: FileType.custom,
      allowedExtensions: AppConstants.supportedExtensions,
      withData: false,
    );
    if (result == null) return null;
    return result.files.map((f) => f.path).whereType<String>().toList();
  }

  Future<String?> pickFolderPath() => FilePicker.platform.getDirectoryPath();

  /// Android needs a runtime permission to read audio outside the app.
  Future<bool> ensureReadPermission() async {
    if (!Platform.isAndroid) return true;
    var status = await Permission.audio.request();
    if (status.isGranted) return true;
    status = await Permission.storage.request();
    return status.isGranted;
  }

  List<String> listAudioInFolder(String dir) {
    final out = <String>[];
    try {
      for (final e in Directory(
        dir,
      ).listSync(recursive: true, followLinks: false)) {
        if (e is File && isSupported(e.path)) out.add(e.path);
      }
    } on FileSystemException {
      throw const ImportException(
        'This folder cannot be read. Pick the audio files directly instead.',
      );
    }
    out.sort();
    return out;
  }

  Future<void> clearPickerCache() async {
    try {
      await FilePicker.platform.clearTemporaryFiles();
    } catch (_) {}
  }

  // ---- importing ----

  /// Copies every supported file into the app's storage, reads its tags and
  /// registers it in the library. Duplicates (same content) are skipped.
  Future<ImportResult> importPaths(
    List<String> paths, {
    void Function(int done, int total)? onProgress,
  }) async {
    final result = ImportResult();
    for (var i = 0; i < paths.length; i++) {
      final path = paths[i];
      final name = p.basename(path);
      File? dest;
      var createdRecord = false;
      try {
        if (!isSupported(path)) {
          result.failed.add(name);
          continue;
        }
        final src = File(path);
        if (!await src.exists()) {
          result.failed.add(name);
          continue;
        }

        final id = await _fingerprint(src);
        final existing = _storage.getSong(id);
        if (existing != null) {
          final f = _storage.audioFile(existing);
          if (await f.exists()) {
            result.duplicates++;
          } else {
            // Re-import of a track whose file went missing: restore it.
            await src.copy(f.path);
            result.restored++;
            result.songs.add(existing);
          }
          continue;
        }

        final ext = p.extension(path).toLowerCase();
        dest = File(p.join(_storage.musicDir.path, '$id$ext'));
        await src.copy(dest.path);

        final meta = await _meta.read(
          dest.path,
          fallbackName: p.basenameWithoutExtension(name),
        );

        String? coverName;
        if (meta.coverBytes != null && meta.coverBytes!.isNotEmpty) {
          final cover = await _storage.writeCover(
            id,
            meta.coverBytes!,
            meta.coverExt,
          );
          coverName = p.basename(cover.path);
        }

        final song = Song(
          id: id,
          title: meta.title,
          artist: meta.artist,
          album: meta.album,
          durationMs: meta.durationMs,
          fileName: p.basename(dest.path),
          coverFile: coverName,
          originalName: name,
          sizeBytes: await dest.length(),
          addedAt: DateTime.now(),
        );
        await _storage.putSong(song);
        createdRecord = true;
        result.added++;
        result.songs.add(song);
      } catch (_) {
        result.failed.add(name);
        if (!createdRecord && dest != null) {
          try {
            if (await dest.exists()) await dest.delete();
          } catch (_) {}
        }
      } finally {
        onProgress?.call(i + 1, paths.length);
      }
    }
    return result;
  }

  /// Fast content fingerprint: size + first and last 256 KB.
  Future<String> _fingerprint(File f) async {
    const chunk = 256 * 1024;
    final raf = await f.open();
    try {
      final length = await raf.length();
      final b = BytesBuilder()..add(utf8.encode('$length:'));
      b.add(await raf.read(min(length, chunk)));
      if (length > chunk) {
        final tailStart = max(chunk, length - chunk);
        await raf.setPosition(tailStart);
        b.add(await raf.read(length - tailStart));
      }
      return sha1.convert(Uint8List.fromList(b.toBytes())).toString();
    } finally {
      await raf.close();
    }
  }
}
