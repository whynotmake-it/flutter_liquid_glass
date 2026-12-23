import 'dart:convert';

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/popover_motion.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';
import 'support/onset.dart';
import 'support/seen_at.dart';
import 'support/trace.dart';

void main() {
  const simulator = 'test/fixtures/ios27/alert';
  const device = 'test/fixtures/ios27-device/alert';

  group('popover motion replays', () {
    for (final (source, dir, frame, size) in [
      ('the simulator', simulator, 1 / 60, const Size(440, 956)),
      ('an iPhone 16 Pro', device, 1 / 120, const Size(402, 874)),
    ]) {
      test('present and dismiss about the arrow tip on $source', () {
        final rows = Trace.load('$dir/actionsheet-present-dismiss.jsonl').rows;
        final dismiss = rows.event('dismiss');
        final popover = [
          for (final r in rows)
            if (r['cls'] == 'popover') r,
        ];
        final first = popover.firstWhere((r) => r.d('sx') < 1);
        final firstT = first.t;
        List<double> presentErrors(double start) {
          final motion = PopoverMotion();
          motion.open(start);
          return [
            for (final r in popover)
              if (r.t >= firstT && r.t < dismiss)
                motion.seenAt(r.t + frame).pose.scale - r.d('sx'),
          ];
        }

        final (start, presentRms) = bestStart(
          firstT - 0.05,
          0.1,
          presentErrors,
        );
        expect(presentRms, lessThan(0.007));
        List<double> dismissErrors(double end) {
          final motion = PopoverMotion();
          motion.open(start);
          motion.leave(end);
          return [
            for (final r in popover)
              if (r.t > dismiss + 0.01)
                motion.seenAt(r.t + frame).pose.scale - r.d('sx'),
          ];
        }

        final (end, dismissRms) = bestStart(dismiss, 0.1, dismissErrors);
        expect(dismissRms, lessThan(0.006));
        final placement = placePopover(
          size: const Size(240, 208.33),
          source: Rect.fromLTWH(size.width / 2 - 60, 576, 120, 48),
          screen: size,
          padding: const EdgeInsets.only(top: 62, bottom: 34),
        );
        expect(placement.arrowDirection, GlassPopoverArrowDirection.down);
        final motion = PopoverMotion();
        motion.open(start);
        final yErrors = [
          for (final r in popover)
            if (r.t >= firstT && r.t < dismiss)
              () {
                final s = motion.seenAt(r.t + frame).pose.scale;
                final full = placement.bounds;
                final anchor = placement.anchor;
                return anchor.dy + s * (full.center.dy - anchor.dy) - r.d('y');
              }(),
        ];
        expect(rms(yErrors), lessThan(1.5));
        final shown = PopoverMotion();
        shown.open(start);
        final leaving = PopoverMotion();
        leaving.open(start);
        leaving.leave(end);
        final aErrors = [
          for (final r in popover)
            if (r.t >= firstT)
              (r.t + frame < end ? shown : leaving)
                      .seenAt(r.t + frame)
                      .progress -
                  r.d('a'),
        ];
        expect(rms(aErrors), lessThan(0.01));
      });
    }

    for (final (source, dir, file, frame) in [
      ('the simulator', simulator, 'actionsheet-tap-out.jsonl', 1 / 60),
      ('an iPhone 16 Pro', device, 'ash-tap-out.jsonl', 0.0),
    ]) {
      test('a tap outside dismisses on the dismiss spring on $source', () {
        final rows = Trace.load('$dir/$file').rows;
        final up = rows.lastWhere((r) => r.kind == 'touch').t;
        final popover = [
          for (final r in rows)
            if (r['cls'] == 'popover' && r.t > up) r,
        ];
        List<double> errors(double start) {
          final motion = PopoverMotion();
          motion.open(start - 5);
          motion.leave(start);
          return [
            for (final r in popover)
              motion.seenAt(r.t + frame).pose.scale - r.d('sx'),
          ];
        }

        final (start, rms) = bestStart(up, 0.08, errors);
        expect(rms, lessThan(0.006));
        expect(start - up, lessThan(0.06));
      });
    }

    test('placement matches UIKit for every captured source', () {
      final data = (jsonDecode(
        Fixtures.read('$simulator/placements.json'),
      ) as Map).cast<String, Object?>();
      final cases = (data['cases']! as List).cast<Map<String, Object?>>();
      expect(cases.length, greaterThanOrEqualTo(15));
      for (final c in cases) {
        final s = (c['source']! as List).cast<num>();
        final m = (c['content']! as List).cast<num>();
        final placement = placePopover(
          size: Size(m[2].toDouble(), m[3].toDouble()),
          source: Rect.fromLTWH(
            s[0].toDouble(),
            s[1].toDouble(),
            s[2].toDouble(),
            s[3].toDouble(),
          ),
          screen: const Size(440, 956),
          padding: const EdgeInsets.only(top: 62, bottom: 34),
        );
        expect(
          placement.content.left,
          closeTo(m[0].toDouble(), 0.5),
          reason: '${c['name']}',
        );
        expect(
          placement.content.top,
          closeTo(m[1].toDouble(), 0.5),
          reason: '${c['name']}',
        );
      }
    });

    test(
      "the iPhone probe's eight placements: 10 points from the screen's "
      'sides, the safe area exactly top and bottom; where no side holds '
      'the popover it goes where it keeps most of itself, squeezed into '
      'the room beside the source or below it, or at its own size over '
      'the source when it may overlap it (popover passport, runtime check)',
      () {
        const left = GlassPopoverArrowDirection.left;
        const up = GlassPopoverArrowDirection.up;
        const down = GlassPopoverArrowDirection.down;
        for (final (name, size, source, overlap, content, arrow) in [
          (
            'p1default',
            PopoverMotion.defaultContentSize,
            188.0,
            false,
            const Rect.fromLTWH(41, 245, 320, 480),
            up,
          ),
          (
            'p2tall',
            const Size(300, 700),
            428.0,
            false,
            const Rect.fromLTWH(214, 100, 178, 700),
            left,
          ),
          (
            'p3tallOverlap',
            const Size(300, 700),
            428.0,
            true,
            const Rect.fromLTWH(92, 100, 300, 700),
            left,
          ),
          (
            'p4_375x667',
            const Size(375, 667),
            188.0,
            false,
            const Rect.fromLTWH(14, 245, 375, 595),
            up,
          ),
          (
            'p9bottom',
            const Size(250, 300),
            778.0,
            false,
            const Rect.fromLTWH(76, 465, 250, 300),
            down,
          ),
          (
            'p10 tall',
            const Size(300, 900),
            428.0,
            false,
            const Rect.fromLTWH(214, 62, 178, 778),
            left,
          ),
          (
            'p11overlapMid',
            const Size(300, 500),
            415.0,
            true,
            const Rect.fromLTWH(51, 340, 300, 500),
            up,
          ),
          (
            'p12noOverlapMid',
            const Size(300, 500),
            415.0,
            false,
            const Rect.fromLTWH(51, 472, 300, 368),
            up,
          ),
        ]) {
          final placement = placePopover(
            size: size,
            source: Rect.fromLTWH(179, source, 44, 44),
            screen: const Size(402, 874),
            padding: const EdgeInsets.only(top: 62, bottom: 34),
            canOverlapSource: overlap,
          );
          expect(placement.arrowDirection, arrow, reason: name);
          final shown = placement.content;
          // UIKit stands the 375 wide one at 14 where its centre is 13.5.
          for (final (got, want) in [
            (shown.left, content.left),
            (shown.top, content.top),
            (shown.width, content.width),
            (shown.height, content.height),
          ]) {
            expect(got, closeTo(want, 0.5), reason: '$name $shown');
          }
        }
      },
    );

    test('a popover sits only on the sides it is permitted, and falls back '
        'to a permitted one where none fits', () {
      GlassPopoverArrowDirection side(
        Set<GlassPopoverArrowDirection> permitted, {
        Rect source = const Rect.fromLTWH(180, 400, 80, 44),
      }) => placePopover(
        size: const Size(240, 200),
        source: source,
        screen: const Size(440, 956),
        padding: const EdgeInsets.only(top: 62, bottom: 34),
        permittedArrowDirections: permitted,
      ).arrowDirection;

      expect(
        side(GlassPopoverArrowDirection.any),
        GlassPopoverArrowDirection.down,
      );
      expect(
        side(const {GlassPopoverArrowDirection.up}),
        GlassPopoverArrowDirection.up,
      );
      expect(
        side(
          const {
            GlassPopoverArrowDirection.left,
            GlassPopoverArrowDirection.right,
          },
          source: const Rect.fromLTWH(20, 400, 44, 44),
        ),
        GlassPopoverArrowDirection.left,
      );
      expect(
        side(
          const {GlassPopoverArrowDirection.right},
          source: const Rect.fromLTWH(12, 400, 44, 44),
        ),
        GlassPopoverArrowDirection.right,
      );
    });

    test('Reduce Motion keeps the size and only fades', () {
      final motion = PopoverMotion();
      MotionTraits.debugPlatformOverride = const MotionTraits(
        reduceMotion: true,
      );
      addTearDown(() => MotionTraits.debugPlatformOverride = null);
      motion.open(0);
      motion.advance(0.05);
      expect(motion.pose.scale, 1);
      expect(motion.opacity, inExclusiveRange(0, 1));
    });
  });

  group('predictive back', () {
    test('the gesture runs the dismissal by its progress', () {
      final motion = PopoverMotion();
      motion.open(0);
      motion.advance(2);
      final shownScale = motion.pose.scale;
      motion.backStarted(2);
      motion.backMoved(2, 0);
      expect(motion.opacity, 1);
      motion.backMoved(2.1, 0.4);
      expect(motion.seenAt(2.1).opacity, closeTo(0.6, 1e-9));
      expect(motion.pose.scale, lessThanOrEqualTo(shownScale));
      expect(motion.presence, isNot(PresenceStatus.leaving));
    });

    test('a commit leaves from the gesture with its velocity', () {
      final motion = PopoverMotion();
      motion.open(0);
      motion.advance(2);
      motion.backStarted(2);
      motion.backMoved(2.1, 0.4);
      motion.backEnded(2.1, commits: true, velocity: 3);
      expect(motion.leave(2.1), isTrue);
      final early = motion.seenAt(2.12).opacity;
      expect(early, lessThan(0.6 - 3 * 0.02 * 0.5));
      expect(motion.seenAt(4).presence, PresenceStatus.hidden);
    });

    test('a cancel springs back to shown', () {
      final motion = PopoverMotion();
      motion.open(0);
      motion.advance(2);
      motion.backStarted(2);
      motion.backMoved(2.1, 0.5);
      motion.backEnded(2.1, commits: false, velocity: -1);
      expect(motion.seenAt(2.15).opacity, greaterThan(0.5));
      expect(motion.seenAt(4).presence, PresenceStatus.shown);
      expect(motion.opacity, closeTo(1, 1e-3));
    });
  });
}
