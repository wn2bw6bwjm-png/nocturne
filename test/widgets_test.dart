import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nocturne_music/widgets/bottom_navigation.dart';
import 'package:nocturne_music/widgets/seek_bar.dart';

void main() {
  testWidgets('bottom navigation reports taps', (tester) async {
    var tapped = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: NocturneBottomNav(
            index: 0,
            onChanged: (i) => tapped = i,
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.queue_music_outlined));
    expect(tapped, 2);
  });

  testWidgets('player seek slider can be dragged to seek', (tester) async {
    Duration? sought;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: PlayerSeekBar(
                position: Duration.zero,
                duration: const Duration(seconds: 100),
                onSeek: (d) async { sought = d; },
              ),
            ),
          ),
        ),
      ),
    );

    final slider = find.byType(Slider);
    expect(slider, findsOneWidget);
    final rect = tester.getRect(slider);
    await tester.dragFrom(
      Offset(rect.left + 12, rect.center.dy),
      Offset(rect.width * .72, 0),
    );
    await tester.pumpAndSettle();

    expect(sought, isNotNull);
    expect(sought!.inSeconds, inInclusiveRange(65, 85));
  });
}
