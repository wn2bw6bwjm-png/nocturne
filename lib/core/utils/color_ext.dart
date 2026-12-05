import 'dart:ui';

extension ColorOpacity on Color {
  /// Non-deprecated replacement for `withOpacity`.
  Color o(double opacity) => withAlpha((opacity.clamp(0.0, 1.0) * 255).round());
}
