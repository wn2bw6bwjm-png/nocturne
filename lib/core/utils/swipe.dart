/// Release speed (logical px/s) above which a swipe counts as a fling.
const double kSwipeFlingVelocity = 500;

/// Share of the surface width that has to be dragged for a slow swipe.
const double kSwipeDistanceFraction = 0.28;

/// Decides what a finished horizontal drag means: -1 (swiped left), 1 (swiped
/// right) or 0 (return to rest). Flicking back against the drag cancels it.
int swipeDirection({
  required double distance,
  required double velocity,
  required double width,
}) {
  if (velocity.abs() >= kSwipeFlingVelocity) {
    if (distance * velocity < 0) return 0;
    return velocity > 0 ? 1 : -1;
  }
  if (width > 0 && distance.abs() >= width * kSwipeDistanceFraction) {
    return distance > 0 ? 1 : -1;
  }
  return 0;
}
