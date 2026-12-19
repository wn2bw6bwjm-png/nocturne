import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// Nocturne crescent mark, drawn in code so it needs no asset.
class NocturneLogo extends StatelessWidget {
  const NocturneLogo({super.key, this.size = 32});
  final double size;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _LogoPainter());
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final moon = Path()
      ..addOval(Rect.fromCircle(center: Offset(r, r), radius: r * 0.82));
    final cut = Path()
      ..addOval(
        Rect.fromCircle(center: Offset(r * 1.4, r * 0.76), radius: r * 0.7),
      );
    final crescent = Path.combine(PathOperation.difference, moon, cut);
    canvas.drawPath(crescent, Paint()..color = AppColors.accent);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
