import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/windows.dart';

Widget _app({required VoidCallback onPressed, required bool autorepeat}) =>
    WidgetsApp(
      color: const Color(0xFF000000),
      builder: (context, _) => GlassTestScope(
        child: Center(
          child: GlassButton(
            onPressed: onPressed,
            autorepeat: autorepeat,
            child: const Text('More'),
          ),
        ),
      ),
    );

void main() {
  testWidgets('a held button with autorepeat presses 0.5 s after the touch and '
      'every 0.5 s after, and its release presses nothing more', (
    tester,
  ) async {
    final times = <Duration>[];
    final start = tester.binding.clock.now();
    await tester.pumpWidget(
      _app(
        onPressed: () =>
            times.add(tester.binding.clock.now().difference(start)),
        autorepeat: true,
      ),
    );
    final down = tester.binding.clock.now().difference(start);
    final finger = await tester.startGesture(
      tester.getCenter(find.text('More')),
    );
    await tester.pumpMotionFrames(160);
    await finger.up();
    await tester.pumpMotionFrames(200);
    final seconds = [
      for (final t in times) (t - down).inMicroseconds / 1e6,
    ];
    expect(seconds.length, 5);
    for (final (i, s) in seconds.indexed) {
      expect(s, moreOrLessEquals(0.5 * (i + 1), epsilon: 0.02));
    }
  });

  testWidgets('without autorepeat a held button presses once, at its release', (
    tester,
  ) async {
    var presses = 0;
    await tester.pumpWidget(
      _app(onPressed: () => presses++, autorepeat: false),
    );
    final finger = await tester.startGesture(
      tester.getCenter(find.text('More')),
    );
    await tester.pumpMotionFrames(100);
    expect(presses, 0);
    await finger.up();
    await tester.pump(glassPumpStep);
    expect(presses, 1);
  });

  testWidgets('a subtitle stands 1 point under the title in 13 point type, '
      "inside the medium button's 7 point insets (51 tall with UIKit's "
      'label heights, button passport)', (tester) async {
    iPhoneWithoutSafeArea.apply(tester);
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => GlassTestScope(
          child: Center(
            child: GlassButton.filled(
              onPressed: () {},
              subtitle: const Text('Sub'),
              child: const Text('Title'),
            ),
          ),
        ),
      ),
    );
    final title = tester.getRect(find.text('Title'));
    final subtitle = tester.getRect(find.text('Sub'));
    expect(subtitle.top - title.bottom, moreOrLessEquals(1, epsilon: 0.5));
    expect(
      tester
          .widget<RichText>(
            find.descendant(
              of: find.text('Sub'),
              matching: find.byType(RichText),
            ),
          )
          .text
          .style
          ?.fontSize,
      13,
    );
    expect(
      tester.getSize(find.byType(GlassButton)).height,
      moreOrLessEquals(
        7 + title.height + 1 + subtitle.height + 7,
        epsilon: 0.5,
      ),
    );
  });
}
