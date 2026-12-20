import 'dart:convert';
import 'dart:math' as math;

import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/navigation_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/zoom_frame.dart';
import 'package:apple_liquid_glass/src/motion_laws/zoom_page_motion.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';
import 'support/onset.dart';
import 'support/seen_at.dart';
import 'support/trace.dart';

ZoomPageMotion _opened(
  double t,
  Rect source,
  Rect page, {
  double sourceRadius = 0,
}) {
  final motion = ZoomPageMotion(page: page);
  motion.sourceMoved(
    t,
    SourceGeometry(
      rect: source,
      borderRadius: BorderRadius.all(Radius.circular(sourceRadius)),
    ),
  );
  motion.open(t);
  motion.start(t);
  return motion;
}

void _close(ZoomPageMotion motion, double t, Rect source) {
  motion.sourceMoved(t, SourceGeometry(rect: source));
  motion.leave(t);
}

Rect _rect(List<Object?> v) => Rect.fromLTRB(
  (v[0]! as num).toDouble(),
  (v[1]! as num).toDouble(),
  (v[2]! as num).toDouble(),
  (v[3]! as num).toDouble(),
);

Map<String, Object?> _fixture() => jsonDecode(
  Fixtures.read('test/fixtures/ios27-device/push_zoom/push_zoom.json'),
) as Map<String, Object?>;

List<Map<String, Object?>> _list(Object? v) =>
    (v! as List<Object?>).cast<Map<String, Object?>>();

/// The [rms] of the edges of each pair's model rect minus its recorded one.
double _edgeRms(Iterable<(Rect, Rect)> pairs) => rms([
  for (final (a, b) in pairs) ...[
    a.left - b.left,
    a.top - b.top,
    a.right - b.right,
    a.bottom - b.bottom,
  ],
]);

const _page = Rect.fromLTWH(0, 0, 402, 874);

const _rowsTrail = 1 / 60;

// Points rms over the film's edges while the finger drags, after it lifts,
// and while it rests (from 0.1 s after its last move to 0.06 s before the
// lift; null for a flick). The rests carry no timing: the drag law holds them
// within 0.3 points, where the earlier fitted rates missed them by 1.3 to 16.
// The film runs ahead of the touches of pd-down-150, pd-down-125, pd-down-140
// and push-zoom-swipe-down, which the recording aligns by the push start: the
// page leaves its rest before the recorded lift (pd-down-125 by 42 ms,
// pd-down-150 by 7) or 15 ms after it (push-zoom-swipe-down), where the iOS
// 27.2 simulator turns it back 55 to 70 ms after the lift, and the tracking
// spring keeps the page 22 ms behind on top. There the law gives
// 3.07, 5.31, 3.05 and 4.56 (the fitted rates 2.14, 4.01, 2.28, 2.45), and
// 1.3, 3.6, 1.3 and 1.2 with those touches 20 ms earlier, a shift the flicks
// refuse (NEAR). The cancel's top edge runs under the back button's glass,
// where the film stalls at 62 and 70.67; its other edges rest within 0.5.
const _dragLimits = <String, (double, double, double?)>{
  'pd-down-150': (3.2, 2.5, 0.3),
  'pd-down-110': (3.0, 2.0, 0.3),
  'pd-down-125': (5.5, 7.5, 0.3),
  'pd-down-140': (3.2, 2.5, 0.3),
  'pd-flick-100': (3.5, 45.0, null),
  'pd-flick': (6.5, 10.0, null),
  'push-zoom-swipe-down': (4.7, 6.0, 0.3),
  'push-zoom-swipe-cancel': (3.5, 1.5, 3.7),
  'pd-right-mid': (6.0, 0.5, 0.3),
  'push-zoom-edge': (5.5, 9.0, 0.3),
};
const _card = Rect.fromLTWH(121.33, 250, 160, 100);

/// A slow drag down a zoomed page on the iOS 27.2 simulator (iPhone 18 Pro
/// Max, 440 x 956), held where it stops: the finger's touches as the app
/// received them, in seconds from the touch, and the page's frame at each
/// display frame, on the same clock.
const _simDrag = 'test/fixtures/ios27/push_zoom/slow-drag.jsonl';
const _simPage = Rect.fromLTWH(0, 0, 440, 956);

void main() {
  group('device replay', () {
    for (final segment in _list(_fixture()['segments'])) {
      final name = segment['name']! as String;
      final way = segment['way']! as String;
      test('$name follows the recording', () {
        final from = _rect(segment['from']! as List<Object?>);
        final to = _rect(segment['to']! as List<Object?>);
        final page = way == 'open' ? to : from;
        final ZoomPageMotion motion;
        if (way == 'open') {
          motion = _opened(0, from, to);
        } else {
          motion = _opened(-10, to, from);
          motion.advance(0);
          _close(motion, 0, to);
        }
        final pairs = <(Rect, Rect)>[];
        var fadeError = 0.0;
        for (final f in _list(segment['frames'])) {
          final t = (f['t']! as num).toDouble();
          if (t < 0) continue;
          motion.advance(t);
          pairs.add((
            motion.seenAt(t).rect.shift(page.topLeft),
            _rect(f['rect']! as List<Object?>),
          ));
          final fade = f['fade'] as num?;
          if (fade != null) {
            fadeError = math.max(
              fadeError,
              (motion.seenAt(t).fade - fade.toDouble()).abs(),
            );
          }
        }
        expect(_edgeRms(pairs), lessThan(way == 'open' ? 1.6 : 1.0));
        expect(fadeError, lessThan(0.12));
      });
    }
  });

  group('device drags', () {
    for (final drag in _list(_fixture()['drags'])) {
      final name = drag['name']! as String;
      test('$name follows the finger and ends as UIKit did', () {
        final touches = [
          for (final v in (drag['touches']! as List<Object?>))
            [for (final x in (v! as List<Object?>)) (x! as num).toDouble()],
        ];
        final lift = (drag['lift']! as num).toDouble() - _rowsTrail;
        final motion = _opened(-10, _card, _page);
        motion.advance(0);
        final first = Offset(touches.first[1], touches.first[2]);
        // A touch on the leading edge is the edge pan, measured from the
        // touch before the one 15 points in.
        final edge = first.dx <= NavigationPopMotion.edgeWidth(402, phone: true)
            ? touches[touches.indexWhere((p) => p[1] - first.dx > 15) - 1]
            : null;
        if (edge == null) {
          motion.dragStart(0, first);
        } else {
          motion.edgePanStart(
            0,
            first,
            from: Offset(edge[1], edge[2]),
            textDirection: TextDirection.ltr,
          );
        }
        var stop = 0.0;
        for (var i = 1; i < touches.length; i++) {
          final [t, x, y] = touches[i];
          if (t < lift && (x != touches[i - 1][1] || y != touches[i - 1][2])) {
            stop = t;
          }
        }
        var next = 1;
        bool? dismissed;
        final dragErrors = <double>[];
        final endErrors = <double>[];
        final restErrors = <double>[];
        for (final f in _list(drag['frames'])) {
          final t = (f['t']! as num).toDouble();
          while (next < touches.length && touches[next][0] <= t) {
            final p = touches[next];
            if (p[0] < lift) {
              motion.dragUpdate(p[0], Offset(p[1], p[2]));
            }
            next++;
          }
          if (dismissed == null && t >= lift) {
            final last = touches.last;
            motion.dragUpdate(lift, Offset(last[1], last[2]));
            dismissed = motion.dragEnd(lift);
            if (dismissed) _close(motion, lift, _card);
          }
          motion.advance(t);
          // The film shows only what is on the screen: a page larger than
          // the screen, as a drag back past its start holds it, is cut at
          // the screen's edges.
          final r = motion.seenAt(t).rect.intersect(_page);
          final want = f['rect']! as List<Object?>;
          final got = [r.left, r.top, r.right, r.bottom];
          for (var i = 0; i < 4; i++) {
            final w = want[i] as num?;
            if (w == null) continue;
            final d = got[i] - w.toDouble();
            if (t > stop + 0.1 && t < lift - 0.06) restErrors.add(d);
            (t < lift ? dragErrors : endErrors).add(d);
          }
        }
        final (dragLimit, endLimit, restLimit) = _dragLimits[name]!;
        expect(dismissed, drag['outcome'] == 'dismiss');
        expect(rms(dragErrors), lessThan(dragLimit));
        expect(rms(endErrors), lessThan(endLimit));
        if (restLimit != null) {
          expect(restErrors, isNotEmpty);
          expect(rms(restErrors), lessThan(restLimit));
        }
      });
    }
  });

  group('motion', () {
    test('a pop asked before the zoom starts waits for it: the page zooms '
        'out in full, then back into the source from rest', () {
      final motion = ZoomPageMotion(page: _page);
      double? deferred;
      motion
        ..onDeferredLeave = ((t) => deferred = t)
        ..sourceMoved(0, const SourceGeometry(rect: _card))
        ..open(0);
      expect(motion.leave(0), isTrue);
      expect(motion.presence, PresenceStatus.leaving);
      motion.advance(0.01);
      expect(motion.presence, PresenceStatus.leaving);
      motion.start(0.02);
      var t = 0.02;
      var reach = 0.0;
      while (deferred == null && t < 3) {
        t += 1 / 120;
        motion.advance(t);
        reach = math.max(reach, motion.reach);
        expect(motion.presence, PresenceStatus.leaving);
      }
      expect(deferred, isNotNull);
      expect(reach, moreOrLessEquals(1, epsilon: 1e-2));
      motion.advance(t + 3);
      expect(motion.reach, moreOrLessEquals(0, epsilon: 1e-2));
      expect(motion.presence, PresenceStatus.hidden);
    });

    test("a release pops the page when its travel less 10 plus 0.099 s of "
        'the pan velocity passes 150', () {
      bool releases(List<(double, double)> moves) {
        final motion = _opened(-10, _card, _page);
        motion.advance(0);
        motion.dragStart(0, const Offset(200, 300));
        for (final (t, y) in moves) {
          motion.advance(t);
          motion.dragUpdate(t, Offset(200, 300 + y));
        }
        final end = moves.last.$1 + 0.5;
        motion.advance(end);
        return motion.dragEnd(end);
      }

      List<(double, double)> steady(double to, double speed) => [
        for (var y = 10.0; y <= to; y += 10) (y / speed, y),
      ];
      expect(releases(steady(150, 260)), isTrue, reason: '140 + 25.7');
      expect(releases([...steady(148, 260), (1, 149), (1.25, 150)]), isFalse);
      expect(releases(steady(100, 800)), isTrue, reason: '90 + 79');
      expect(releases(steady(70, 670)), isFalse, reason: '60 + 66');
    });

    test('a drag holds the page as the iOS 27.2 simulator draws it: 82.66 '
        'points down from 347.67 on a 440 x 956 page shrinks it to 0.9424 '
        'about the touch and cuts it to 905.5 points, its bottom 1.5 above '
        "the screen's", () {
      final motion = ZoomPageMotion(page: _simPage);
      final held = motion.dragFrame(
        _simPage,
        const Offset(220, 347.67),
        const Offset(0, 82.66),
      );
      expect(held.left, closeTo(12.68, 0.01));
      expect(held.top, closeTo(101.25, 0.01));
      expect(held.width, closeTo(414.64, 0.01));
      expect(held.height, closeTo(853.29, 0.01));
    });

    test('a drag begins once the finger is over 10 points from its touch, '
        'takes 10 points out of each axis and counts along the axis it '
        'leans on most, the other from 0 on a rubber band; the move that '
        'begins it leaves the page, the next sends it on the critically '
        'damped 0.2 s spring', () {
      final motion = _opened(-10, _card, _page);
      motion.advance(0);
      motion.dragStart(0, const Offset(200, 300));
      motion.dragUpdate(0.01, const Offset(206, 308));
      motion.dragUpdate(0.02, const Offset(208, 320));
      motion.advance(0.1);
      expect(motion.seenAt(0.1).rect, rectMoreOrLessEquals(_page));
      motion.dragUpdate(0.1, const Offset(230, 360));
      final held = motion.dragFrame(
        _page,
        const Offset(208, 320),
        const Offset(22, 50),
      );
      final scale = held.width / _page.width;
      expect(scale, closeTo(1 - 0.4 * 50 / (0.6 * 874), 1e-9));
      const across = 22 * 402 * 0.55 / (402 + 0.55 * 22);
      expect(
        held.center.dx,
        closeTo(_page.center.dx + across + (1 - scale) * (208 - 201), 1e-9),
      );
      final reached = criticalStep(0.2, 0.05);
      motion.advance(0.15);
      expect(
        motion.seenAt(0.15).rect.width,
        closeTo(402 + (held.width - 402) * reached, 1e-6),
      );
      motion.advance(2);
      expect(
        motion.seenAt(2).rect,
        rectMoreOrLessEquals(held, epsilon: 1e-3),
      );
    });

    test('a drag toward the left edge mirrors one toward the right, and a '
        'drag back past its start grows the page on the rubber band', () {
      final motion = ZoomPageMotion(page: _page);
      final right = motion.dragFrame(
        _page,
        const Offset(150, 400),
        const Offset(120, 30),
        direction: AxisDirection.right,
      );
      final left = motion.dragFrame(
        _page,
        const Offset(402 - 150, 400),
        const Offset(-120, 30),
        direction: AxisDirection.left,
      );
      expect(left.width, closeTo(right.width, 1e-9));
      expect(left.height, closeTo(right.height, 1e-9));
      expect(left.top, closeTo(right.top, 1e-9));
      expect(left.left, closeTo(402 - right.right, 1e-9));
      final back = motion.dragFrame(
        _page,
        const Offset(150, 400),
        const Offset(-30, 0),
        direction: AxisDirection.right,
      );
      expect(back.width, greaterThan(402));
    });

    test('a slow drag on the iOS 27.2 simulator: the page follows on the '
        'tracking spring, 0.85 / 0.08, from the touches as the app gets '
        'them, and settles where the finger stops', () {
      final motion = _opened(
        -10,
        const Rect.fromLTWH(40, 382, 120, 90),
        _simPage,
      );
      final trace = Trace.load(_simDrag);
      final first = trace.touches.first;
      // The drag began late, at the first touch over 12 points down (13),
      // its translation from 0.
      final begin = trace.touches.indexWhere((t) => t.y - first.y > 12);
      final begun = trace.touches[begin];
      motion.advance(begun.t);
      motion.dragStart(begun.t, Offset(first.x, first.y));
      motion.dragUpdate(begun.t, Offset(begun.x, begun.y), begin: true);
      final touches = StampCursor(
        trace.touches.sublist(begin + 1),
        (touch) => touch.t,
      );
      final errors = <double>[];
      for (final f in trace.frames) {
        final t = f.t;
        touches.until(
          t,
          (touch) => motion.dragUpdate(touch.t, Offset(touch.x, touch.y)),
        );
        motion.advance(t);
        final r = motion.seenAt(t).rect;
        errors.addAll([
          r.left - (f.x - f.w / 2),
          r.top - (f.y - f.h / 2),
          r.width - f.w,
          r.height - f.h,
        ]);
      }
      expect(rms(errors), lessThan(0.5));
    });

    test("a committed preview grows as UIKit's commit runs: the size on "
        "UIKit's solved 0.5 / 0.7 spring with a kick, the center and the page "
        'on a critically '
        'damped 0.35, the preview out over 0.14 s, the backdrop covered from '
        '0.105 to 0.245 s, both filling the container', () {
      final motion = ZoomPageMotion(page: _page, commits: true);
      motion.sourceMoved(
        0,
        const SourceGeometry(rect: _card),
      );
      motion.open(0);
      motion.start(0);
      final center = Spring.settling(duration: 0.35, dampingRatio: 1);
      motion.advance(0.07);
      final mid = motion.seenAt(0.07);
      expect(mid.lookOpacity, closeTo(0.5, 0.02));
      expect(mid.dimming, 0);
      final travel =
          (mid.rect.center.dy - _card.center.dy) /
          (_page.center.dy - _card.center.dy);
      final w = 2 * math.pi / center.response;
      final left = (1 + w * 0.07) * math.exp(-w * 0.07);
      expect(travel, closeTo(1 - left, 0.03));
      final size = SpringSimulation(
        const SpringDescription(mass: 1, stiffness: 387.2746, damping: 27.551),
        0,
        1,
        15,
      );
      expect(
        mid.rect.width,
        closeTo(_card.width + (_page.width - _card.width) * size.x(0.07), 1e-6),
      );
      motion.advance(0.175);
      expect(motion.seenAt(0.175).dimming, closeTo(0.5, 0.02));
      expect(motion.seenAt(0.175).lookOpacity, 0);
      final ZoomPlacement(:scale, :shift) = motion
          .seenAt(0.175)
          .contentPlacement;
      final rect = motion.seenAt(0.175).rect;
      expect(
        scale,
        closeTo(math.max(rect.width / 402, rect.height / 874), 1e-9),
      );
      expect(shift.dx, closeTo((rect.width - 402 * scale) / 2, 1e-9));
      var widest = 0.0;
      for (var t = 0.0; t < 1.5; t += 1 / 120) {
        motion.advance(t);
        widest = math.max(widest, motion.seenAt(t).rect.width);
      }
      expect(widest, greaterThan(402), reason: 'the 0.7 spring overshoots');
      expect(
        motion.seenAt(1.5).rect,
        rectMoreOrLessEquals(_page, epsilon: 1e-3),
      );
      expect(motion.seenAt(1.5).fade, closeTo(1, 1e-3));
      expect(motion.seenAt(1.5).dimming, 1);
    });

    test('a drag moves the page within 22.5 degrees of down or of the '
        'trailing edge, and one outside gives up 15 points past the slop', () {
      final motion = ZoomPageMotion(page: _page);
      Offset at(double degreesOffDown, double distance) {
        final a = degreesOffDown * math.pi / 180;
        return Offset(math.sin(a), math.cos(a)) * distance;
      }

      expect(motion.allowsDrag(at(20, 20)), isTrue);
      expect(motion.allowsDrag(at(25, 20)), isNull);
      expect(motion.allowsDrag(at(25, 30)), isFalse);
      expect(motion.allowsDrag(at(80, 20)), isTrue, reason: 'sideways');
      expect(motion.allowsDrag(at(90, 20)), isTrue, reason: 'level');
      expect(
        motion.allowsDrag(at(100, 20)),
        isNull,
        reason: 'up and toward the trailing edge never moves the page',
      );
      expect(motion.allowsDrag(at(100, 30)), isFalse);
      expect(motion.allowsDrag(const Offset(0, -20)), isNull);
      expect(motion.allowsDrag(const Offset(0, -30)), isFalse);
    });

    test('the back swipe takes the leading 10 percent of the portrait '
        'width, 9 on phones 390 points wide or less', () {
      expect(
        NavigationPopMotion.edgeWidth(402, phone: true),
        moreOrLessEquals(40.2),
      );
      expect(
        NavigationPopMotion.edgeWidth(390, phone: true),
        moreOrLessEquals(35.1),
      );
      expect(NavigationPopMotion.edgeWidth(402, phone: false), 13);
    });

    test('a pop mid-open turns around with the velocity it had', () {
      final motion = _opened(0, _card, _page);
      final opening = _opened(0, _card, _page);
      final ahead = opening.seenAt(0.081).rect;
      final before = motion.seenAt(0.08).rect;
      _close(motion, 0.08, _card);
      expect(motion.rect, before);
      final after = motion.seenAt(0.081).rect;
      expect((after.width - ahead.width).abs(), lessThan(0.5));
    });

    test('the corner radius runs from the source to the display', () {
      final motion = _opened(0, _card, _page, sourceRadius: 16);
      motion.displayRadius = 62;
      expect(motion.seenAt(0).radius, closeTo(16, 1e-9));
      motion.advance(3);
      expect(motion.seenAt(3).radius, closeTo(62, 0.1));
      expect(motion.presence, PresenceStatus.shown);
    });

    test('a page zooming back into a source that moves is drawn moved along '
        'with it as far as it has shrunk into it, and lands on it', () {
      List<(Offset, double)> close(Offset Function(double t) moved) {
        final motion = _opened(0, _card, _page);
        motion.advance(2);
        _close(motion, 2, _card);
        final frames = <(Offset, double)>[];
        for (var t = 2 + 1 / 120; t < 3.5; t += 1 / 120) {
          final source = _card.shift(moved(t));
          motion.sourceMoved(t, SourceGeometry(rect: source));
          motion.advance(t);
          final at = motion.seenAt(t);
          frames.add((at.rect.center - source.center, at.reach));
        }
        expect(motion.presence, PresenceStatus.hidden);
        return frames;
      }

      final still = close((_) => Offset.zero);
      Offset sway(double t) =>
          Offset(0, 40 * math.sin(2 * math.pi * 3 * math.min(t - 2, 0.6)));
      final frames = close(sway);
      for (var i = 0; i < frames.length; i++) {
        final (place, reach) = frames[i];
        final t = 2 + (i + 1) / 120;
        expect(
          place - still[i].$1,
          offsetMoreOrLessEquals(-sway(t) * reach, epsilon: 1e-6),
        );
      }
      expect(frames.last.$1.distance, lessThan(0.1));
    });

    test('a close rests on the source', () {
      final motion = _opened(0, _card, _page);
      motion.advance(2);
      _close(motion, 2, _card);
      motion.advance(4);
      expect(motion.presence, PresenceStatus.hidden);
      final r = motion.seenAt(4).rect;
      expect(r.left, closeTo(_card.left, 0.1));
      expect(r.height, closeTo(_card.height, 0.1));
    });
  });
}
