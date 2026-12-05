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
    final paint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFD8CCFF), AppColors.accent, Color(0xFF7C5CE0)],
      ).createShader(Offset.zero & size);
    canvas.drawPath(crescent, paint);
    canvas.drawCircle(
      Offset(size.width * 0.80, size.height * 0.28),
      size.width * 0.055,
      Paint()..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
