import 'dart:math';
import 'dart:ui' show lerpDouble;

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
  const AlbumArt({super.key, required this.song, this.size, this.radius = 14});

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
            errorBuilder: (_, __, ___) => fallback,
          );
    child = ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: child,
    );
    if (size == null) return child;
    return SizedBox(width: size, height: size, child: child);
  }
}

/// Hero flight used for the cover between the mini player and the full
/// player. The corner radius is interpolated so the cover morphs smoothly
/// instead of keeping the big player's radius while it shrinks.
HeroFlightShuttleBuilder coverShuttleBuilder(
  Song song, {
  required double miniRadius,
  required double fullRadius,
}) {
  return (flightContext, animation, direction, fromContext, toContext) {
    return AnimatedBuilder(
      animation: animation,
      builder: (_, __) {
        final t = direction == HeroFlightDirection.push
            ? animation.value
            : 1 - animation.value;
        return AlbumArt(
          song: song,
          radius: lerpDouble(miniRadius, fullRadius, t.clamp(0.0, 1.0))!,
        );
      },
    );
  };
}

/// Deterministic abstract artwork used when a file has no embedded cover.
class GenerativeArt extends StatelessWidget {
  const GenerativeArt({super.key, required this.seed, this.showNote = true});
  final String seed;
  final bool showNote;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final side = c.hasBoundedWidth ? c.maxWidth : 100.0;
        return Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _ArtPainter(seed)),
            if (showNote)
              Center(
                child: Icon(
                  Icons.music_note_rounded,
                  size: side * 0.34,
                  color: Colors.white.o(0.28),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ArtPainter extends CustomPainter {
  _ArtPainter(this.seed);
  final String seed;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = Random(stableHash(seed));
    final hue = hueFor(seed);
    final c1 = HSLColor.fromAHSL(1, hue, 0.52, 0.30).toColor();
    final c2 = HSLColor.fromAHSL(1, (hue + 38) % 360, 0.60, 0.12).toColor();
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c1, c2],
        ).createShader(rect),
    );
    final s = size.shortestSide;
    for (var i = 0; i < 4; i++) {
      final center = Offset(
        rnd.nextDouble() * size.width,
        rnd.nextDouble() * size.height,
      );
      final radius = s * (0.18 + rnd.nextDouble() * 0.45);
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * 0.018
          ..color = Colors.white.o(0.07 + rnd.nextDouble() * 0.08),
      );
    }
    canvas.drawCircle(
      Offset(size.width * (0.2 + rnd.nextDouble() * 0.6), size.height * 0.25),
      s * 0.35,
      Paint()
        ..shader =
            RadialGradient(
              colors: [AppColors.accent.o(0.30), Colors.transparent],
            ).createShader(
              Rect.fromCircle(
                center: Offset(size.width * 0.5, size.height * 0.25),
                radius: s * 0.35,
              ),
            ),
    );
  }

  @override
  bool shouldRepaint(covariant _ArtPainter old) => old.seed != seed;
}
