import 'dart:math' as math;

import 'package:apple_liquid_glass/src/motion_laws/page_control_motion.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/onset.dart';
import 'support/trace.dart';

const _pages = 'test/fixtures/ios27/page_control';

void main() {
  group('PageControlMotion', () {
    test("a control of more pages than it shows glides its window on the "
        "shown page's spring, its edge dots scaling on the way ", () {
      final m = PageControlMotion(count: 12, page: 5);
      const pitch = 9.67 + 8;
      final from = m.center(6);
      expect(m.scaleOf(6), 0.7588);
      m.setPage(1, 6);
      m.advance(1.05);
      final mid = m.center(6);
      expect(mid, lessThan(from - 0.2 * pitch));
      expect(mid, greaterThan(from - 0.9 * pitch));
      expect(m.scaleOf(6), inExclusiveRange(0.7588, 1));
      m.advance(2);
      expect(m.center(6), closeTo(from - pitch, 0.01));
      expect(m.scaleOf(6), 1);
    });

    test('replays the simulator: a timer page advance', () {
      final rows = Trace.load('$_pages/pc-timer.jsonl').rows;
      final indicators = <int, List<TraceRow>>{};
      final fill = <TraceRow>[];
      for (final r in rows) {
        if (r.kind != 'V') continue;
        if (r['cls'] == 'pageIndicator') {
          (indicators[r['id']! as int] ??= []).add(r);
        } else {
          fill.add(r);
        }
      }
      final ids = indicators.keys.toList()..sort();
      final first = indicators[ids[0]]!;
      final leave = first.firstWhere((r) => r.d('w') < 27.2);
      ({double widths, double fade}) score(double start) {
        PageControlMotion started() {
          final m = PageControlMotion(
            count: 5,
            page: 0,
            showsProgress: true,
          );
          m.setPage(start, 1);
          return m;
        }

        final e = <double>[];
        for (final id in ids.take(2)) {
          final i = ids.indexOf(id);
          final m = started();
          for (final r in indicators[id]!) {
            final t = r.t + 1 / 60;
            if (t < start - 0.1) continue;
            m.advance(t);
            e.add(m.width(i) - r.d('w'));
          }
        }
        final f = started();
        final fade = <double>[];
        for (final r in fill) {
          final t = r.t + 1 / 60;
          if (t < start - 0.1) continue;
          f.advance(t);
          fade.add(f.fillOpacity(0) - r.d('a'));
        }
        return (widths: rms(e), fade: rms(fade));
      }

      ({double widths, double fade})? best;
      for (var lag = -0.08; lag <= 0.02; lag += 0.002) {
        final s = score(leave.t + lag);
        if (best == null || s.widths < best.widths) best = s;
      }
      expect(best!.widths, lessThan(0.25));
      // The fill of the page it leaves fades out at the same moment.
      expect(best.fade, lessThan(0.02));
    });
  });

  // The platter timing is the device's (120 Hz rows resolve its 25 ms
  // fades); on the 60 Hz simulator it lands within a frame, which is up to
  // 0.3 of opacity on the two or three samples of each fade.
  for (final (source, dir, shift, holdTolerance, scrubTolerance) in [
    ('the simulator', _pages, 1 / 60, 0.12, 0.18),
    (
      'an iPhone 16 Pro',
      'test/fixtures/ios27-device/page_control',
      1 / 120,
      0.03,
      0.03,
    ),
  ]) {
    group('PageControlMotion touches, replayed against $source', () {
      /// The first dot's center in the probe's window.
      const firstDot = 166.0;

      ({List<int> model, List<int> recorded, double platter}) replay(
        String name,
      ) {
        final rows = Trace.load('$dir/$name.jsonl').rows;
        final model = <int>[];
        final motion = PageControlMotion(
          count: 5,
          page: 0,
          onEvent: (event) {
            if (event is PageControlPicked) model.add(event.page);
          },
        );

        final recorded = [
          for (final r in rows)
            if (r.kind == 'evt' && r['e'] == 'valueChanged') r['v']! as int,
        ];
        final events = [
          for (final r in rows)
            if (r.kind == 'touch' ||
                (r.kind == 'V' && r['cls'] == 'UIVisualEffectView'))
              r,
        ];
        final errors = <double>[];
        for (final r in events) {
          final t = r.t;
          if (r.kind == 'touch') {
            final x = r.d('x') - firstDot + 9.67 / 2;
            switch (r['phase']) {
              case TraceTouch.began:
                motion.pointerDown(t, x);
              case TraceTouch.ended:
                motion.pointerUp(t, x);
              default:
                motion.pointerMove(t, x);
            }
          } else if (t > events.first.t + 1) {
            final shown = t + shift;
            motion.advance(shown);
            errors.add(motion.platter - r.d('a'));
          }
        }
        return (
          model: model,
          recorded: recorded,
          platter: errors.isEmpty
              ? 0
              : math.sqrt(
                  errors.fold<double>(0, (a, b) => a + b * b) / errors.length,
                ),
        );
      }

      test('taps step to the side they land on', () {
        final r = replay('pc-tap-right');
        expect(r.model, r.recorded);
      });

      test(
        'a held touch shows the platter after 0.2 s and hides it on lift',
        () {
          final r = replay('pc-hold');
          expect(r.model, isEmpty);
          expect(r.platter, lessThan(holdTolerance));
        },
      );

      test('a scrub follows the nearest dot both ways', () {
        final r = replay('pc-scrub');
        expect(r.model, r.recorded);
        expect(r.platter, lessThan(scrubTolerance));
      });
    });
  }
}
