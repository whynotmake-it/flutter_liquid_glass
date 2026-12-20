import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/src/motion_laws/flex_spec.dart';
import 'package:apple_liquid_glass/src/motion_laws/lens_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/lens_tuning.dart';
import 'package:apple_liquid_glass/src/motion_laws/lens_values.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/onset.dart';
import 'support/trace.dart';

const _dir = 'test/fixtures/ios27/lens';

/// One recorded tap on a segmented control and the lens it moved.
class _Tap(final double down, final double up, final List<TraceFrame> frames) {}

/// Splits a recording into taps on [control], keeping the lens frames of
/// each tap until the next touch-down.
List<_Tap> _taps(Trace trace, String control) {
  final downs = [
    for (final touch in trace.touches)
      if (touch.phase == TraceTouch.began) touch,
  ];
  final taps = <_Tap>[];
  for (var i = 0; i < downs.length; i++) {
    final start = downs[i].t;
    final end = i + 1 < downs.length ? downs[i + 1].t : double.infinity;
    final up = trace.touches.firstWhere(
      (t) => t.t >= start && t.phase == TraceTouch.ended,
      orElse: () => downs[i],
    );
    final frames = [
      for (final f in trace.frames)
        if (f.raw['ctl'] == control &&
            f.cls == 'lens' &&
            f.t >= start - 0.05 &&
            f.t < end)
          f,
    ];
    if (frames.length > 20 && (frames.first.x - frames.last.x).abs() > 5) {
      taps.add(_Tap(start, up.t, frames));
    }
  }
  return taps;
}

/// Replays [tap] through the model and returns the errors per frame.
({double center, double width, double height, double sx, double sy}) _replay(
  _Tap tap, [
  LensTuning tuning = LensTuning.segmented,
  double frameRate = 60,
]) {
  final clean = [
    for (final f in tap.frames)
      if ((f.y - tap.frames.first.y).abs() < 10) f,
  ];
  final rest = clean.first;
  final settled = clean.last;
  // The simulator delivers touches 4 to 36 ms before the motion, and the
  // recorder logs only changed frames, so the start is solved from the
  // first moving frame: the travel step response must reach its offset.
  final moved = clean.firstWhere((f) => (f.x - rest.x).abs() > 0.05);
  final progress = (moved.x - rest.x) / (settled.x - rest.x);
  final start = moved.t - segmentedTravelTime(progress);
  // Anchor the model on the real touch: the delay to the first moving
  // frame is input latency, and the landing counts from the touch.
  final touch = tuning.selectsOnPointerDown ? tap.down : tap.up;
  final delay = math.max<double>(0, start - touch);
  final trigger = start - delay;
  final motion = LensMotionInternal.create(
    tuning: tuning,
    clock: ManualMotionClock(frameRate: frameRate),
    startDelay: delay,
    slots: [
      LensSlot(center: rest.x, width: rest.bw),
      LensSlot(center: settled.x, width: settled.bw),
    ],
    selected: 0,
    height: rest.bh,
  );
  final release = tuning.selectsOnPointerDown
      ? trigger + (tap.up - tap.down)
      : trigger;
  motion.advance(trigger - 0.2);
  motion.pointerDown(
    tuning.selectsOnPointerDown ? trigger : trigger - 0.05,
    settled.x,
  );
  motion.pointerUp(release, settled.x);
  final frames = clean;
  final center = <double>[];
  final width = <double>[];
  final height = <double>[];
  final sx = <double>[];
  final sy = <double>[];
  TraceFrame? previous;
  for (final f in frames) {
    final stale = previous != null && previous.x == f.x && previous.bw == f.bw;
    previous = f;
    if (f.t < trigger || f.t > trigger + 1.5) continue;
    motion.advance(f.t);
    // On a 120 Hz iPhone UIKit refreshes the lens geometry about every
    // other frame; a repeated sample is that hold, not motion to match.
    if (stale) continue;
    final size = motion.size;
    center.add(motion.center - f.x);
    width.add(size.width * motion.scaleX - f.w);
    height.add(size.height * motion.scaleY - f.h);
    sx.add(motion.scaleX - f.sx);
    sy.add(motion.scaleY - f.sy);
  }
  return (
    center: rms(center),
    width: rms(width),
    height: rms(height),
    sx: rms(sx),
    sy: rms(sy),
  );
}

/// Replays [tap] and returns rms errors of the undeformed frame: the
/// travel center against the native center minus its drift, and the
/// lifted bounds.
({double center, double width, double height}) _replayFrame(
  _Tap tap,
  LensTuning tuning,
) {
  final clean = _deglitch(tap.frames);
  final rest = clean.first;
  final settled = clean.last;
  double base(TraceFrame f) => f.x - (f.opt('p_driftX') ?? 0);
  final motion = LensMotionInternal.create(
    tuning: tuning,
    clock: ManualMotionClock(frameRate: 60),
    slots: [
      LensSlot(center: base(rest), width: rest.bw),
      LensSlot(center: base(settled), width: settled.bw),
    ],
    selected: 0,
    height: rest.bh,
  );
  final from = base(rest);
  final to = base(settled);
  final moved = clean.firstWhere((f) => (base(f) - from).abs() > 0.3);
  final progress = (base(moved) - from) / (to - from);
  final trigger = moved.t - segmentedTravelTime(progress) - tuning.startDelay;
  motion.advance(trigger - 0.2);
  motion.pointerDown(trigger, to);
  final release = trigger + (tap.up - tap.down);
  var released = false;
  final center = <double>[];
  final width = <double>[];
  final height = <double>[];
  for (final f in clean) {
    if (f.t < trigger || f.t > trigger + 1.5) continue;
    if (!released && f.t >= release) {
      motion.pointerUp(release, to);
      released = true;
    }
    motion.advance(f.t);
    center.add(motion.travelCenter - base(f));
    width.add(motion.size.width - f.bw);
    height.add(motion.size.height - f.bh);
  }
  return (center: rms(center), width: rms(width), height: rms(height));
}

/// Drops UIKit's tab bar glitch frames: rows reported in bar-local
/// coordinates, either far above the bar or isolated horizontal jumps.
List<TraceFrame> _deglitch(List<TraceFrame> frames) {
  final ys = [for (final f in frames) f.y];
  ys.sort();
  final y = ys[ys.length ~/ 2];
  final level = [
    for (final f in frames)
      if ((f.y - y).abs() < 10) f,
  ];
  return [
    for (var i = 0; i < level.length; i++)
      if (i == 0 ||
          i == level.length - 1 ||
          (level[i].x - (level[i - 1].x + level[i + 1].x) / 2).abs() < 15 ||
          (level[i - 1].x - level[i + 1].x).abs() >= 15)
        level[i],
  ];
}

/// A segmented control's lens over two slots [distance] apart.
LensMotion _segmentedLens({double distance = 120}) => LensMotionInternal.create(
  tuning: LensTuning.segmented,
  slots: [
    const LensSlot(center: 60, width: 116),
    LensSlot(center: 60 + distance, width: 116),
  ],
  selected: 0,
  height: 28,
  clock: ManualMotionClock(frameRate: 120),
);

void main() {
  const cases = {
    'segmented-seg2-tap01.jsonl': ['seg2'],
    'segmented-seg3-taps-AB-BC-CA.jsonl': ['seg3'],
    'segmented-seg5seg4-taps.jsonl': ['seg5', 'seg4'],
    'segmented-narrow-content-content4-taps.jsonl': [
      'segNarrow',
      'segContent',
      'segContent4',
    ],
  };

  test('tab bar taps travel, lift and land like the native lens', () {
    // UIKit's tab bar feeds one frame of bar-local coordinates into its own
    // deformation loop at each lift, which kicks the native drift and
    // scale; that glitch is deliberately not reproduced, so the tab bar is
    // checked on the undeformed frame: travel center and lifted bounds.
    const files = [
      'tabbar2-taps-01-10.jsonl',
      'tabbar3-taps-02-20-01.jsonl',
      'tabbar4-taps-01-13-30-hold2.jsonl',
      'tabbar5-taps-04-41-12.jsonl',
    ];
    var count = 0;
    final failures = <String>[];
    for (final file in files) {
      final trace = Trace.load('$_dir/$file');
      for (final tap in _taps(trace, 'tabbar')) {
        final e = _replayFrame(tap, LensTuning.tabBar);
        count++;
        final label =
            '$file @${tap.down.toStringAsFixed(2)}: center '
            '${e.center.toStringAsFixed(2)} w ${e.width.toStringAsFixed(2)} '
            'h ${e.height.toStringAsFixed(2)}';
        if (e.center > 1.5 || e.width > 2.5 || e.height > 2.5) {
          failures.add(label);
        }
      }
    }
    expect(count, greaterThan(8));
    expect(failures, isEmpty);
  });

  test('segmented taps follow the native lens on a 120 Hz iPhone', () {
    const device = 'test/fixtures/ios27-device/lens';
    const cases = {
      'segmented-seg2-taps.jsonl': ['seg2'],
      'segmented-seg3-taps.jsonl': ['seg3'],
      'segmented-seg5seg4-taps.jsonl': ['seg5', 'seg4'],
      'segmented-narrow-content-content4-taps.jsonl': [
        'segNarrow',
        'segContent',
        'segContent4',
      ],
    };
    var count = 0;
    final failures = <String>[];
    for (final MapEntry(key: file, value: controls) in cases.entries) {
      final trace = Trace.load('$device/$file');
      for (final control in controls) {
        for (final tap in _taps(trace, control)) {
          final e = _replay(tap, LensTuning.segmented, 120);
          count++;
          final label =
              '$file $control @${tap.up.toStringAsFixed(2)}: '
              'center ${e.center.toStringAsFixed(2)} '
              'w ${e.width.toStringAsFixed(2)} '
              'h ${e.height.toStringAsFixed(2)} '
              'sx ${e.sx.toStringAsFixed(4)} sy ${e.sy.toStringAsFixed(4)}';
          if (e.center > 1.6 ||
              e.width > 1.8 ||
              e.height > 0.85 ||
              e.sx > 0.012 ||
              e.sy > 0.009) {
            failures.add(label);
          }
        }
      }
    }
    expect(count, greaterThan(20));
    expect(failures, isEmpty);
  });

  test('segmented taps follow the recorded native lens', () {
    var count = 0;
    final failures = <String>[];
    for (final MapEntry(key: file, value: controls) in cases.entries) {
      final trace = Trace.load('$_dir/$file');
      for (final control in controls) {
        for (final tap in _taps(trace, control)) {
          final e = _replay(tap);
          count++;
          final label =
              '$file $control @${tap.up.toStringAsFixed(2)}: '
              'center ${e.center.toStringAsFixed(2)} '
              'w ${e.width.toStringAsFixed(2)} '
              'h ${e.height.toStringAsFixed(2)} '
              'sx ${e.sx.toStringAsFixed(4)} sy ${e.sy.toStringAsFixed(4)}';
          if (e.center > 1.0 ||
              e.width > 1.6 ||
              e.height > 0.6 ||
              e.sx > 0.01 ||
              e.sy > 0.011) {
            failures.add(label);
          }
        }
      }
    }
    expect(count, 21);
    expect(failures, isEmpty);
  });

  test('a relayout of the lifted slot fabricates no acceleration', () {
    final motion = _segmentedLens();
    motion.pointerDown(0, 60);
    motion.advance(0.4);
    motion.slots = const [
      LensSlot(center: 260, width: 116),
      LensSlot(center: 380, width: 116),
    ];
    for (var i = 1; i <= 60; i++) {
      motion.advance(0.4 + i / 120);
      expect(motion.center, closeTo(260, 1e-10));
      expect(motion.scaleX, closeTo(1, 1e-10));
      expect(motion.scaleY, closeTo(1, 1e-10));
    }
  });

  test('a pending travel takes the new slot geometry', () {
    final motion = _segmentedLens();
    motion.pointerDown(0, 180);
    motion.pointerUp(0.01, 180);
    motion.slots = const [
      LensSlot(center: 260, width: 116),
      LensSlot(center: 380, width: 116),
    ];
    motion.advance(2);
    expect(motion.center, closeTo(380, 0.01));
    expect(motion.isSettled, isTrue);
  });

  test('an extreme travel saturates the flex without NaN', () {
    // The flex law sends a scale's target at most a third of its bounds'
    // range past them (FlexInteraction.softClamp). The lens's scale spring
    // overshoots that target past its own size's bound, so the scales are
    // held to the widest bound of any loupe size, the large loupe's.
    const loupe = FlexSpec.loupe;
    final margin = (loupe.movementMaxScale - loupe.movementMinScale) / 3;
    final saturated = inInclusiveRange(
      loupe.movementMinScale - margin,
      loupe.movementMaxScale + margin,
    );
    for (final distance in [1e8, -1e8]) {
      final motion = _segmentedLens(distance: distance);
      motion.pointerDown(0, 60 + distance);
      motion.pointerUp(0.05, 60 + distance);
      for (var i = 1; i <= 120; i++) {
        motion.advance(0.05 + i / 120);
        expect(motion.center.isFinite, isTrue);
        expect(motion.scaleX, saturated);
        expect(motion.scaleY, saturated);
      }
    }
  });

  test('empty slots and invalid selections are safe', () {
    final motion = LensMotionInternal.create(
      tuning: LensTuning.segmented,
      slots: const [],
      selected: 30,
      height: 28,
      clock: ManualMotionClock(frameRate: 120),
    );
    motion.pointerDown(0, 50);
    motion.pointerMove(0.1, 100);
    motion.pointerUp(0.2, 100);
    motion.pointerCancel(0.3);
    motion.select(0.4, -5);
    motion.advance(1);
    expect(motion.selected, -1);
    expect(motion.slotAt(0), -1);
    motion.slots = const [LensSlot(center: 60, width: 116)];
    motion.select(1, 30);
    expect(motion.selected, 0);
    motion.slots = const [];
    motion.advance(2);
    expect(motion.selected, -1);
  });
}
