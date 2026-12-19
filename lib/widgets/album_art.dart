import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/color_ext.dart';
import '../core/utils/format.dart';
import '../models/song.dart';
import '../providers/app_providers.dart';

/// Hue (0-360) used for a seed, limited to a violet/blue/teal/magenta range
/// so generated art always sits well with the accent colour.
double hueFor(String seed) {
  const hues = [250.0, 262.0, 276.0, 292.0, 310.0, 330.0, 215.0, 190.0];
  return hues[stableHash(seed) % hues.length];
}

class AlbumArt extends ConsumerWidget {
  const AlbumArt({
    super.key,
    required this.song,
    this.size,
    this.radius = AppRadius.art,
  });

  final Song song;
  final double? size;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = ref.read(storageProvider).coverFile(song);
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final fallback = GenerativeArt(seed: song.id);
    Widget child = file == null
        ? fallback
        : Image.file(
            file,
            fit: BoxFit.cover,
            cacheWidth: ((size ?? 400) * dpr).round(),
            gaplessPlayback: true,
            // Cached covers show at once; freshly decoded ones fade in.
            frameBuilder: (_, image, frame, synchronous) => synchronous
                ? image
                : AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: AppMotion.fast,
                    curve: AppMotion.enter,
                    child: image,
                  ),
            errorBuilder: (_, __, ___) => fallback,
          );
    child = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      // Holds the place while a cover is still decoding.
      child: ColoredBox(color: AppColors.surface, child: child),
    );
    if (size == null) return child;
    return SizedBox(width: size, height: size, child: child);
  }
}

/// Calm placeholder used when a file has no embedded cover: a flat, muted
/// colour derived from the track, so neighbouring rows stay distinguishable.
class GenerativeArt extends StatelessWidget {
  const GenerativeArt({super.key, required this.seed, this.showNote = true});
  final String seed;
  final bool showNote;

  @override
  Widget build(BuildContext context) {
    final color = HSLColor.fromAHSL(1, hueFor(seed), 0.20, 0.24).toColor();
    return LayoutBuilder(
      builder: (context, c) {
        final side = c.hasBoundedWidth ? c.maxWidth : 100.0;
        return ColoredBox(
          color: color,
          child: showNote
              ? Center(
                  child: Icon(
                    Icons.music_note_rounded,
                    size: side * 0.36,
                    color: Colors.white.o(0.32),
                  ),
                )
              : const SizedBox.expand(),
        );
      },
    );
  }
}
