import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'menu_stage.dart';

// The anchor where the submenu recordings had it.
Widget _anchor(List<GlassMenuEntry> entries) => Stack(
  children: [
    Positioned(
      left: 177,
      top: 126,
      width: 48,
      height: 48,
      child: GlassMenuAnchor(
        menuChildren: entries,
        child: const SizedBox.expand(),
      ),
    ),
  ],
);

void main() {
  testWidgets('a held finger opens the card after the dwell and fires a '
      'sub row, the touches at the device stamps', (tester) async {
    final s = MenuStage(tester);
    final log = <String>[];
    double? fired;
    double? opened;
    await s.show(
      _anchor(
        submenuEntries(
          onPressed: (title) {
            log.add(title);
            fired ??= s.clock.now;
          },
        ),
      ),
    );
    s.onFrame = () {
      if (opened == null && s.shows('Sub one')) opened = s.clock.now;
    };
    final rows = menuRecording('mm-sub-slide2');
    final t0 = rows.first.t;
    final evt = rows.firstWhere((r) => r.kind == 'evt');
    final lift = rows.lastWhere((r) => r.kind == 'touch' && r['phase'] == 3);
    final touch = rows.firstWhere((r) => r.kind == 'touch');
    await s.replay(rows, start: touch.t - t0);
    await s.runTo(s.clock.now + 24 * s.step);
    expect(opened, isNotNull);
    expect((opened! - 6.021).abs(), lessThan(0.06));
    expect(log, ['Sub two']);
    expect(
      fired! - (lift.t - t0),
      moreOrLessEquals(evt.t - lift.t, epsilon: 0.008),
    );
  });

  testWidgets('a loading row turns its spinner on the scope clock, so the '
      'binding schedules no frame for it', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    final clock = ManualMotionClock();
    await tester.pumpWidget(
      MotionClockScope(
        clock: clock,
        child: GlassTestApp(
          home: _anchor([
            GlassMenuDeferred(() => Completer<List<GlassMenuEntry>>().future),
          ]),
        ),
      ),
    );
    final gesture = await tester.startGesture(const Offset(201, 150));
    for (var t = 0.0; t < 1.2; t += 1 / 120) {
      clock.advanceTo(t);
      await tester.pump();
    }
    expect(find.text('Loading...'), findsOneWidget);
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
    await gesture.up();
  });
}
