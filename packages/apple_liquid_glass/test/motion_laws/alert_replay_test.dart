import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/alert_motion.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/onset.dart';
import 'support/seen_at.dart';
import 'support/trace.dart';

void main() {
  for (final (source, dir, frame) in [
    ('the simulator', 'test/fixtures/ios27/alert', 1 / 60),
    ('an iPhone 16 Pro', 'test/fixtures/ios27-device/alert', 1 / 120),
  ]) {
    group('alert motion replays $source', () {
      final rows = Trace.load('$dir/alert-present-dismiss.jsonl').rows;
      final present = rows.event('present');
      final dismiss = rows.event('dismiss');
      final alert = [
        for (final r in rows)
          if (r['cls'] == 'alert' && r.t > present) r,
      ];
      final dim = [
        for (final r in rows)
          if (r['cls'] == 'UIView' && r.t > present) r,
      ];

      test('present: the scale and the dimming on one spring', () {
        List<double> scaleErrors(double start) {
          final motion = AlertMotion();
          motion.open(start);
          return [
            for (final r in alert)
              if (r.t < dismiss)
                motion.seenAt(r.t + frame).pose.scale - r.d('w') / r.d('bw'),
          ];
        }

        final (start, scaleRms) = bestStart(present, 0.15, scaleErrors);
        final motion = AlertMotion();
        motion.open(start);
        final dimErr = [
          for (final r in dim)
            if (r.t < dismiss) motion.seenAt(r.t + frame).dimming - r.d('a'),
        ];
        expect(scaleRms, lessThan(0.0015));
        expect(rms(dimErr), lessThan(0.012));
      });

      test(
        'dismiss: the dimming fades on the same spring, the scale stays',
        () {
          List<double> errors(double start) {
            final motion = AlertMotion();
            motion.open(present);
            motion.leave(start);
            return [
              for (final r in dim)
                if (r.t > dismiss)
                  motion.seenAt(r.t + frame).dimming - r.d('a'),
            ];
          }

          final (start, rms) = bestStart(dismiss, 0.15, errors);
          expect(rms, lessThan(0.012));
          final motion = AlertMotion();
          motion.open(present);
          motion.leave(start);
          expect(motion.seenAt(start + 0.2).pose.scale, closeTo(1, 1e-3));
        },
      );
    });
  }

  group('AlertMotion', () {
    test('presents from the measured scale, transparent', () {
      final motion = AlertMotion();
      motion.open(0);
      expect(motion.pose.scale, AlertTuning.presentScale);
      expect(motion.opacity, 0);
      motion.advance(1);
      expect(motion.pose.scale, closeTo(1, 1e-3));
      expect(motion.opacity, closeTo(1, 1e-3));
    });

    test('a dismissal mid-present reverses with the velocity', () {
      final motion = AlertMotion();
      motion.open(0);
      final before = motion.seenAt(0.05).opacity;
      motion.leave(0.05);
      expect(motion.seenAt(0.06).opacity, greaterThan(before));
    });

    test('under Reduce Motion it presents at its size', () {
      final motion = AlertMotion();
      MotionTraits.debugPlatformOverride = const MotionTraits(
        reduceMotion: true,
      );
      addTearDown(() => MotionTraits.debugPlatformOverride = null);
      motion.open(0);
      expect(motion.pose.scale, 1);
    });
  });

  group('predictive back', () {
    test('the gesture runs the dismissal by its progress', () {
      final motion = AlertMotion();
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
      final motion = AlertMotion();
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
      final motion = AlertMotion();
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
