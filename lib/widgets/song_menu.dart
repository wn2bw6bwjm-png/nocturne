import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/format.dart';
import '../models/song.dart';
import '../providers/app_providers.dart';
import '../providers/library_provider.dart';
import '../providers/player_provider.dart';
import '../providers/playlist_provider.dart';
import 'album_art.dart';
import 'common.dart';

Future<void> showSongMenu(
  BuildContext context,
  WidgetRef ref,
  Song song, {
  VoidCallback? onRemoveFromPlaylist,
}) {
  return showNocturneSheet<void>(context, (ctx) {
    return Consumer(
      builder: (ctx, ref, _) {
        // Re-read so the heart reflects the latest state while the sheet is open.
        final current = ref.watch(songsByIdProvider)[song.id] ?? song;
        Widget item(
          IconData icon,
          String label,
          VoidCallback onTap, {
          Color? color,
        }) {
          return ListTile(
            leading: Icon(icon, color: color ?? Colors.white),
            title: Text(label, style: TextStyle(color: color ?? Colors.white)),
            onTap: () {
              Navigator.pop(ctx);
              onTap();
            },
          );
        }

        final controller = ref.read(playerControllerProvider);
        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                  child: Row(
                    children: [
                      AlbumArt(song: current, size: 56, radius: 14),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              current.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              current.artist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                item(
                  Icons.skip_next_rounded,
                  'Play next',
                  () => controller.playNext(current),
                ),
                item(
                  Icons.queue_music_rounded,
                  'Add to queue',
                  () => controller.addToQueue([current]),
                ),
                item(
                  current.isFavourite
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  current.isFavourite
                      ? 'Remove from favourites'
                      : 'Add to favourites',
                  () => ref
                      .read(libraryProvider.notifier)
                      .toggleFavourite(current.id),
                ),
                item(
                  Icons.playlist_add_rounded,
                  'Add to playlist',
                  () => showPlaylistPicker(context, ref, [current.id]),
                ),
                if (onRemoveFromPlaylist != null)
                  item(
                    Icons.playlist_remove_rounded,
                    'Remove from this playlist',
                    onRemoveFromPlaylist,
                  ),
                item(
                  Icons.image_outlined,
                  'Change cover',
                  () => _pickSongCover(context, ref, current),
                ),
                item(
                  Icons.edit_outlined,
                  'Edit title and artist',
                  () => showEditSongDialog(context, ref, current),
                ),
                item(
                  Icons.delete_outline_rounded,
                  'Delete from library',
                  () => _confirmDelete(context, ref, current),
                  color: AppColors.danger,
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  });
}


Future<void> _pickSongCover(BuildContext context, WidgetRef ref, Song song) async {
  final library = ref.read(libraryProvider.notifier);
  final storage = ref.read(storageProvider);
  final messages = ref.read(uiMessageProvider.notifier);
  final result = await FilePicker.platform.pickFiles(
    type: FileType.image,
    allowMultiple: false,
    withData: true,
  );
  if (result == null || result.files.isEmpty) return;
  final picked = result.files.single;
  final bytes = picked.bytes;
  if (bytes == null || bytes.isEmpty) {
    messages.state = UiMessage('Could not read the selected image');
    return;
  }
  final ext = (picked.extension ?? 'jpg').toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  final file = await storage.writeCover('${song.id}_custom', bytes, ext.isEmpty ? 'jpg' : ext);
  await library.updateCover(song.id, file.uri.pathSegments.last);
  messages.state = UiMessage('Track cover updated');
}

Future<void> _confirmDelete(
  BuildContext context,
  WidgetRef ref,
  Song song,
) async {
  // Same reason as in showEditSongDialog: read before awaiting.
  final library = ref.read(libraryProvider.notifier);
  final messages = ref.read(uiMessageProvider.notifier);
  final ok = await confirmDialog(
    context,
    title: 'Delete track?',
    message:
        '"${song.title}" will be removed from your library, playlists and this device\'s app storage. Your original file is not touched.',
    action: 'Delete',
    destructive: true,
  );
  if (!ok) return;
  await library.delete(song.id);
  messages.state = UiMessage('Track deleted');
}

/// Lets the user pick a playlist (or create one) for the given songs.
Future<void> showPlaylistPicker(
  BuildContext context,
  WidgetRef ref,
  List<String> songIds,
) {
  return showNocturneSheet<void>(context, (ctx) {
    return Consumer(
      builder: (ctx, ref, _) {
        final playlists = ref.watch(playlistProvider);
        final notifier = ref.read(playlistProvider.notifier);
        void say(String t) =>
            ref.read(uiMessageProvider.notifier).state = UiMessage(t);
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.7,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 22, 20, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Add to playlist',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.onAccent,
                    child: Icon(Icons.add_rounded),
                  ),
                  title: const Text('New playlist'),
                  onTap: () async {
                    final name = await promptText(
                      ctx,
                      title: 'New playlist',
                      hint: 'Playlist name',
                      action: 'Create',
                    );
                    if (name == null || name.isEmpty) return;
                    await notifier.create(name, songIds: songIds);
                    if (ctx.mounted) Navigator.pop(ctx);
                    say('Added to "$name"');
                  },
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final pl in playlists)
                        ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: AppColors.card,
                            child: Icon(
                              Icons.queue_music_rounded,
                              color: AppColors.accent,
                            ),
                          ),
                          title: Text(pl.name),
                          subtitle: Text(
                            plural(pl.songIds.length, 'track'),
                            style: const TextStyle(color: AppColors.textMuted),
                          ),
                          onTap: () async {
                            final added = await notifier.addSongs(
                              pl.id,
                              songIds,
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                            say(
                              added == 0
                                  ? 'Already in "${pl.name}"'
                                  : 'Added to "${pl.name}"',
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  });
}

/// Lets the user rename a track and change its artist.
Future<void> showEditSongDialog(
  BuildContext context,
  WidgetRef ref,
  Song song,
) async {
  // Grab everything we need from `ref` BEFORE awaiting. The bottom sheet that
  // opened this dialog is already closed by the time the user taps Save, and
  // the `ref` it handed us is disposed, so using it afterwards throws.
  final library = ref.read(libraryProvider.notifier);
  final messages = ref.read(uiMessageProvider.notifier);
  final result = await showDialog<({String title, String artist})>(
    context: context,
    builder: (_) => _EditSongDialog(song: song),
  );
  if (result == null) return;
  await library.updateInfo(
    song.id,
    title: result.title,
    artist: result.artist,
  );
  messages.state = UiMessage('Track updated');
}

class _EditSongDialog extends StatefulWidget {
  const _EditSongDialog({required this.song});
  final Song song;

  @override
  State<_EditSongDialog> createState() => _EditSongDialogState();
}

class _EditSongDialogState extends State<_EditSongDialog> {
  late final TextEditingController _title = TextEditingController(
    text: widget.song.title,
  );
  late final TextEditingController _artist = TextEditingController(
    text: widget.song.artist == AppConstants.unknownArtist
        ? ''
        : widget.song.artist,
  );

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    super.dispose();
  }

  bool get _valid => _title.text.trim().isNotEmpty;

  void _save() {
    if (!_valid) return;
    Navigator.pop(context, (
      title: _title.text.trim(),
      artist: _artist.text.trim(),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: const Text('Edit track'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _title,
            autofocus: true,
            textInputAction: TextInputAction.next,
            decoration: fieldDecoration('Title'),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _artist,
            textInputAction: TextInputAction.done,
            decoration: fieldDecoration('Artist'),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: 10),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Changes the info shown in Nocturne. The audio file is not modified.',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _valid ? _save : null,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
