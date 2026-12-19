import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/format.dart';

/// A conventional, finger-friendly seek slider for the full player.
/// The displayed value is held locally while dragging so playback position
/// stream updates cannot pull the thumb away from the user's finger.
class PlayerSeekBar extends StatefulWidget {
  const PlayerSeekBar({
    super.key,
    required this.position,
    required this.duration,
    required this.onSeek,
  });

  final Duration position;
  final Duration duration;
  final Future<void> Function(Duration) onSeek;

  @override
  State<PlayerSeekBar> createState() => _PlayerSeekBarState();
}

class _PlayerSeekBarState extends State<PlayerSeekBar> {
  double? _dragValue;

  double get _fraction {
    if (_dragValue != null) return _dragValue!;
    final totalMs = widget.duration.inMilliseconds;
    if (totalMs <= 0) return 0;
    return (widget.position.inMilliseconds / totalMs).clamp(0.0, 1.0);
  }

  Duration get _displayPosition {
    if (_dragValue == null) return widget.position;
    return Duration(
      milliseconds: (widget.duration.inMilliseconds * _dragValue!).round(),
    );
  }

  Future<void> _commit(double value) async {
    final totalMs = widget.duration.inMilliseconds;
    if (totalMs <= 0) return;
    final target = Duration(
      milliseconds: (totalMs * value.clamp(0.0, 1.0)).round(),
    );
    // Keep the thumb at the chosen location until the audio handler confirms
    // the seek, avoiding a brief snap back to the old streamed position.
    setState(() => _dragValue = value);
    try {
      await widget.onSeek(target);
    } finally {
      if (mounted) setState(() => _dragValue = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.duration > Duration.zero;
    final value = _fraction;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 32,
          child: Center(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 3,
                activeTrackColor: AppColors.accent,
                inactiveTrackColor: AppColors.divider,
                thumbColor: AppColors.accent,
                overlayColor: Colors.transparent,
                overlayShape: SliderComponentShape.noOverlay,
                thumbShape: const RoundSliderThumbShape(
                  enabledThumbRadius: 6,
                  elevation: 0,
                  pressedElevation: 0,
                ),
                trackShape: const RoundedRectSliderTrackShape(),
              ),
              child: Slider(
                value: value,
                min: 0,
                max: 1,
                onChangeStart: enabled
                    ? (v) => setState(() => _dragValue = v)
                    : null,
                onChanged: enabled
                    ? (v) => setState(() => _dragValue = v)
                    : null,
                onChangeEnd: enabled ? _commit : null,
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(formatDuration(_displayPosition), style: AppType.meta),
              Text(formatDuration(widget.duration), style: AppType.meta),
            ],
          ),
        ),
      ],
    );
  }
}
