import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/library_utils.dart';
import '../../providers/app_providers.dart';
import '../../providers/library_provider.dart';
import '../../providers/playlist_provider.dart';
import '../../widgets/album_art.dart';
import '../../widgets/common.dart';

/// Multi-select list used to add tracks to a playlist.
class SongPickerScreen extends ConsumerStatefulWidget {
  const SongPickerScreen({super.key, required this.playlistId});
  final String playlistId;

  @override
  ConsumerState<SongPickerScreen> createState() => _SongPickerScreenState();
}

class _SongPickerScreenState extends ConsumerState<SongPickerScreen> {
  final _selected = <String>{};
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final playlist = ref.watch(playlistByIdProvider(widget.playlistId));
    final already = playlist?.songIds.toSet() ?? const <String>{};
    final all = ref
        .watch(libraryProvider)
        .where((s) => !already.contains(s.id));
    final songs = sortSongs(
      filterSongs(all, _query),
      const SortState(SortMode.title, true),
    );

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                  const Expanded(
                    child: Text(
                      'Add songs',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  FilledButton(
                    onPressed: _selected.isEmpty
                        ? null
                        : () async {
                            final n = await ref
                                .read(playlistProvider.notifier)
                                .addSongs(
                                  widget.playlistId,
                                  _selected.toList(),
                                );
                            ref.read(uiMessageProvider.notifier).state =
                                UiMessage('Added ${plural(n, 'track')}');
                            if (context.mounted) Navigator.of(context).pop();
                          },
                    child: Text(
                      _selected.isEmpty ? 'Add' : 'Add ${_selected.length}',
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: fieldDecoration(
                  'Search your library',
                  icon: Icons.search_rounded,
                ),
              ),
            ),
            Expanded(
              child: songs.isEmpty
                  ? const EmptyState(
                      icon: Icons.check_circle_outline_rounded,
                      title: 'Nothing to add',
                      message:
                          'Every matching track is already in this playlist.',
                    )
                  : ListView.builder(
                      itemCount: songs.length,
                      itemBuilder: (_, i) {
                        final s = songs[i];
                        final on = _selected.contains(s.id);
                        return InkWell(
                          onTap: () => setState(() {
                            on ? _selected.remove(s.id) : _selected.add(s.id);
                          }),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 7,
                            ),
                            child: Row(
                              children: [
                                AlbumArt(song: s, size: 48, radius: 12),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 16,
                                        ),
                                      ),
                                      Text(
                                        s.artist,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppColors.textMuted,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  on
                                      ? Icons.check_circle_rounded
                                      : Icons.radio_button_unchecked_rounded,
                                  color: on
                                      ? AppColors.accent
                                      : AppColors.textMuted,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
