import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/src/surfaces/ground.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

// The presented view's top in an 874 point window at the frames the
// iOS 27.2 simulator logged, in seconds after `present` and after
// `dismiss` (presentation-api passport, "Full-screen slide, frame by
// frame", scene `cover`). UIKit's spring starts 0.018 s after `present`
// and 0.0136 s after `dismiss`, where the critically damped spring through
// the points starts; ours starts at the frame of the push and of the pop.
// UIKit cuts the slide at 0.5 s, a point short of its end, where ours runs
// on to rest: the last row of each leg reads that point.
const _present = [
  (0.031, 852.9),
  (0.114, 415.2),
  (0.231, 87.2),
  (0.347, 14.9),
  (0.514, 1.02),
];
const _presentStart = 0.018;
const _dismiss = [
  (0.030, 31.7),
  (0.113, 474.0),
  (0.246, 808.7),
  (0.513, 873.0),
];
const _dismissStart = 0.0136;

// The spring through the points is response 0.343 at rms 0.8 points; ours
// is the sheet's 0.344, as the passport ports it, which moves the steepest
// frames by up to 1.7 points.
const _tolerance = 2.0;

void main() {
  testWidgets('the full screen slides up and back down through the '
      "simulator's frames", (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    late BuildContext page;
    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) => GlassTestScope(
          child: Navigator(
            onGenerateRoute: (_) => PageRouteBuilder<void>(
              pageBuilder: (context, _, _) {
                page = context;
                return const SizedBox.expand();
              },
            ),
          ),
        ),
      ),
    );
    double top() => tester
        .getTopLeft(
          find
              .ancestor(
                of: find.text('cover'),
                matching: find.byType(GlassGround),
              )
              .first,
        )
        .dy;
    Future<void> replay(
      List<(double, double)> frames,
      double start, {
      required String leg,
    }) async {
      var elapsed = 0.0;
      for (final (t, expected) in frames) {
        final at = t - start;
        await tester.pump(
          Duration(microseconds: ((at - elapsed) * 1e6).round()),
        );
        elapsed = at;
        expect(
          top(),
          moreOrLessEquals(expected, epsilon: _tolerance),
          reason: '$leg at $t s',
        );
      }
    }

    unawaited(
      showGlassFullScreen<void>(
        context: page,
        builder: (context) => const Center(child: Text('cover')),
      ),
    );
    await tester.pump();
    await replay(_present, _presentStart, leg: 'present');
    await tester.pumpAndSettle();
    expect(top(), 0);

    Navigator.pop(tester.element(find.text('cover')));
    await tester.pump();
    await replay(_dismiss, _dismissStart, leg: 'dismiss');
  });
}
