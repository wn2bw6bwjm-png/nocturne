import 'package:flutter_test/flutter_test.dart';
import 'package:nocturne_music/core/utils/swipe.dart';

int decide(double distance, double velocity) =>
    swipeDirection(distance: distance, velocity: velocity, width: 400);

void main() {
  test('a short slow drag returns to rest', () {
    expect(decide(-60, 0), 0);
    expect(decide(60, -200), 0);
  });

  test('a long drag commits in its direction', () {
    expect(decide(-150, 0), -1);
    expect(decide(150, 0), 1);
  });

  test('a fling commits even when short', () {
    expect(decide(-30, -900), -1);
    expect(decide(30, 900), 1);
  });

  test('flicking back cancels a long drag', () {
    expect(decide(-200, 900), 0);
    expect(decide(200, -900), 0);
  });
}
