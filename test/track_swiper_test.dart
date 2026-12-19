import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nocturne_music/widgets/track_swiper.dart';

void main() {
  late ValueNotifier<int> index;
  late int nextCalls;

  setUp(() {
    index = ValueNotifier<int>(0);
    nextCalls = 0;
  });

  Widget host({bool canChange = true}) => MaterialApp(
    home: Scaffold(
      body: ValueListenableBuilder<int>(
        valueListenable: index,
        builder: (_, i, __) => TrackSwiper(
          trackKey: i,
          onNext: () async {
            nextCalls++;
            if (canChange) index.value++;
          },
          onPrevious: () async => index.value--,
          child: SizedBox(
            width: double.infinity,
            height: 80,
            child: Center(child: Text('track $i')),
          ),
        ),
      ),
    ),
  );

  double x(WidgetTester tester, int i) =>
      tester.getCenter(find.text('track $i')).dx;

  testWidgets('content follows the finger one to one', (tester) async {
    await tester.pumpWidget(host());
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(TrackSwiper)),
    );
    await gesture.moveBy(const Offset(-30, 0));
    await tester.pump();
    final before = x(tester, 0);
    await gesture.moveBy(const Offset(-100, 0));
    await tester.pump();
    expect(x(tester, 0), closeTo(before - 100, 0.01));
    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('a weak swipe snaps back without changing', (tester) async {
    await tester.pumpWidget(host());
    final home = x(tester, 0);
    await tester.drag(find.byType(TrackSwiper), const Offset(-80, 0));
    await tester.pumpAndSettle();
    expect(nextCalls, 0);
    expect(x(tester, 0), closeTo(home, 0.01));
  });

  testWidgets('a strong swipe changes once and lands centred', (tester) async {
    await tester.pumpWidget(host());
    final home = x(tester, 0);
    await tester.drag(find.byType(TrackSwiper), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(nextCalls, 1);
    expect(find.text('track 0'), findsNothing);
    expect(x(tester, 1), closeTo(home, 0.01));
  });

  testWidgets('a second swipe can interrupt the first', (tester) async {
    await tester.pumpWidget(host());
    final home = x(tester, 0);
    await tester.drag(find.byType(TrackSwiper), const Offset(-400, 0));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.drag(find.byType(TrackSwiper), const Offset(-400, 0));
    await tester.pumpAndSettle();
    expect(nextCalls, 2);
    expect(find.text('track 1'), findsNothing);
    expect(x(tester, 2), closeTo(home, 0.01));
  });

  testWidgets('returns when there is no other track', (tester) async {
    await tester.pumpWidget(host(canChange: false));
    final home = x(tester, 0);
    await tester.drag(find.byType(TrackSwiper), const Offset(-400, 0));
    await tester.pumpAndSettle();
    await tester.pump(TrackSwiper.noChangeTimeout);
    await tester.pumpAndSettle();
    expect(x(tester, 0), closeTo(home, 0.01));
  });

  testWidgets('a change without a swipe does not slide', (tester) async {
    await tester.pumpWidget(host());
    final home = x(tester, 0);
    index.value = 1;
    await tester.pump();
    expect(x(tester, 1), closeTo(home, 0.01));
    await tester.pumpAndSettle();
    expect(find.text('track 0'), findsNothing);
  });
}
