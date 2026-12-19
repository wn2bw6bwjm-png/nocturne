import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import '../core/theme/app_theme.dart';
import '../core/utils/swipe.dart';

/// Horizontal "swipe to change track" surface, shared by the mini player and
/// the full player artwork.
///
/// One unbounded controller holds the horizontal offset in logical pixels and
/// is the only thing that moves the content: the finger writes to it and the
/// release animations run on it. When [trackKey] changes after a swipe, the
/// old child stays exactly where it is and the new one is placed one screen
/// width behind it, so both move as a single strip with no jump.
///
/// Track changes that did not come from a swipe (buttons, end of track, the
/// notification) are cross-faded instead.
class TrackSwiper extends StatefulWidget {
  const TrackSwiper({
    super.key,
    required this.trackKey,
    required this.child,
    required this.onNext,
    required this.onPrevious,
    this.onTap,
    this.onSwipeUp,
  });

  final Object trackKey;
  final Widget child;
  final Future<void> Function() onNext;
  final Future<void> Function() onPrevious;
  final VoidCallback? onTap;
  final VoidCallback? onSwipeUp;

  /// How long to wait for the next track before sliding back (for example
  /// when the queue holds a single track).
  static const noChangeTimeout = Duration(milliseconds: 450);

  @override
  State<TrackSwiper> createState() => _TrackSwiperState();
}

class _TrackSwiperState extends State<TrackSwiper>
    with TickerProviderStateMixin {
  late final AnimationController _offset = AnimationController.unbounded(
    vsync: this,
  );
  late final AnimationController _fade = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
    value: 1,
  );

  /// Critically damped: no bounce, and it takes over the current speed.
  static final _spring = SpringDescription.withDampingRatio(
    mass: 1,
    stiffness: 500,
    ratio: 1,
  );

  Widget? _outgoing;
  Object? _outgoingKey;

  /// Position of the outgoing child relative to the incoming one.
  double _outgoingShift = 0;

  /// Committed swipes still waiting for their track change.
  int _awaiting = 0;
  int _direction = 0;
  Timer? _noChange;

  bool _dragging = false;
  double _dragDistance = 0;
  double _travel = 0;

  @override
  void didUpdateWidget(TrackSwiper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trackKey == widget.trackKey) return;

    _outgoing = oldWidget.child;
    _outgoingKey = oldWidget.trackKey;

    if (_awaiting > 0) {
      _awaiting--;
      if (_awaiting == 0) _noChange?.cancel();
      _fade.value = 1;
      _outgoingShift = _direction * _travel;
      // Read before writing the value, which stops the running animation.
      final velocity = _offset.velocity;
      _offset.value -= _outgoingShift;
      // While a finger is down it stays in charge; release will settle.
      if (!_dragging) _settle(velocity);
    } else {
      _outgoingShift = 0;
      _fade.forward(from: 0).then((_) => _dropOutgoing());
    }
  }

  void _dropOutgoing() {
    if (mounted && _outgoing != null) setState(() => _outgoing = null);
  }

  TickerFuture _glide(double target, double velocity) => _offset.animateWith(
    SpringSimulation(
      _spring,
      _offset.value,
      target,
      velocity,
      tolerance: const Tolerance(distance: 0.5, velocity: 10),
    ),
  );

  void _settle(double velocity) {
    _glide(0, velocity).then((_) {
      // The spring stops within half a pixel; land exactly.
      _offset.value = 0;
      _dropOutgoing();
    });
  }

  void _onStart(DragStartDetails details) {
    _offset.stop();
    _dragging = true;
    _dragDistance = 0;
  }

  void _onUpdate(DragUpdateDetails details) {
    _dragDistance += details.delta.dx;
    _offset.value += details.delta.dx;
  }

  void _onEnd(DragEndDetails details) => _release(details.primaryVelocity ?? 0);

  void _onCancel() {
    _dragDistance = 0;
    _release(0);
  }

  void _release(double velocity) {
    if (!_dragging) return;
    _dragging = false;

    final direction = swipeDirection(
      distance: _dragDistance,
      velocity: velocity,
      width: context.size?.width ?? _travel,
    );
    if (direction == 0) {
      _settle(velocity);
      return;
    }

    _direction = direction;
    _awaiting++;
    _noChange?.cancel();
    _noChange = Timer(TrackSwiper.noChangeTimeout, () {
      _awaiting = 0;
      if (mounted && !_dragging) _settle(_offset.velocity);
    });

    _glide(direction * _travel, velocity);

    final change = direction < 0 ? widget.onNext : widget.onPrevious;
    unawaited(change().catchError((Object _) {}));
  }

  @override
  void dispose() {
    _noChange?.cancel();
    _offset.dispose();
    _fade.dispose();
    super.dispose();
  }

  Widget _layer(Object key, Widget child, {required bool outgoing}) {
    // Both roles build the same tree, so an element keeps its state (and its
    // decoded cover) when it turns from current into outgoing.
    return KeyedSubtree(
      key: ValueKey<Object>(key),
      child: AnimatedBuilder(
        animation: _offset,
        builder: (_, content) => Transform.translate(
          offset: Offset(_offset.value + (outgoing ? _outgoingShift : 0), 0),
          child: content,
        ),
        child: IgnorePointer(
          ignoring: outgoing,
          child: ExcludeSemantics(
            excluding: outgoing,
            child: FadeTransition(
              opacity: outgoing ? kAlwaysCompleteAnimation : _fade,
              child: RepaintBoundary(child: child),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    _travel = MediaQuery.sizeOf(context).width;
    final swipeUp = widget.onSwipeUp;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onHorizontalDragStart: _onStart,
      onHorizontalDragUpdate: _onUpdate,
      onHorizontalDragEnd: _onEnd,
      onHorizontalDragCancel: _onCancel,
      onVerticalDragEnd: swipeUp == null
          ? null
          : (d) {
              if ((d.primaryVelocity ?? 0) < -250) swipeUp();
            },
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.passthrough,
        children: [
          if (_outgoing != null && _outgoingKey != widget.trackKey)
            _layer(_outgoingKey!, _outgoing!, outgoing: true),
          _layer(widget.trackKey, widget.child, outgoing: false),
        ],
      ),
    );
  }
}
