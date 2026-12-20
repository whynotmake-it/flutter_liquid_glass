import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/src/motion_laws/switch_motion.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/controls.dart';
import 'support/onset.dart';
import 'support/switch_lift.dart';
import 'support/trace.dart';

/// The thumb center x of the off switch in the recorded scene.
const double _offX = 210;

List<TraceFrame> _thumbFrames(Trace trace) => [
  for (final f in trace.frames)
    if (f.cls == 'lens') f,
];

/// Replays a recorded tap and returns rms errors of the thumb center and
/// the thumb's lifted width.
({double center, double width}) _replayTap(String file, {required bool on}) {
  final trace = ControlsCapture.simulator.load(file);
  final frames = _thumbFrames(trace);
  final down = trace.touches.firstWhere((t) => t.phase == TraceTouch.began);
  final up = trace.touches.firstWhere((t) => t.phase == TraceTouch.ended);
  final rest = frames.first;
  final lifting = frames.firstWhere((f) => (f.opt('lpp') ?? 0) > 0.01);
  final liftLag = lifting.t - timeToLift(lifting.opt('lpp')!) - down.t;
  final moved = frames.firstWhere(
    (f) => f.t > up.t && (f.x - rest.x).abs() > 0.3,
  );
  final travelLag = frames[frames.indexOf(moved) - 1].t - up.t;
  final motion = SwitchMotion(
    value: on,
    clock: ManualMotionClock(frameRate: 60),
  );
  motion.advance(down.t - 0.1);
  motion.pointerDown(down.t + liftLag, _offX);
  final release = up.t + travelLag;
  var released = false;
  final center = <double>[];
  final width = <double>[];
  for (final f in frames) {
    if (f.t < down.t + liftLag) continue;
    if (!released && f.t >= release) {
      motion.pointerUp(release, _offX);
      released = true;
    }
    motion.advance(f.t);
    final size = motion.lens.size(f.t);
    center.add(_offX + motion.thumb - f.x);
    width.add(size.width - f.bw);
  }
  return (center: rms(center), width: rms(width));
}

/// Replays every touch of the device capture [file] and returns the
/// model's final value, the recorded one, the error of the settled thumb
/// and the rms error of the thumb while the finger is down.
({bool value, bool recorded, double settled, double drag}) _replayDevice(
  String file,
) {
  final trace = ControlsCapture.device.load(file);
  final frames = _thumbFrames(trace);
  final states = [
    for (final row in trace.states)
      if (row['on'] != null) row['on']! as bool,
  ];
  final first = trace.touches.first;
  final rest = frames.firstWhere((f) => f.t < first.t).x;
  final on = states.first;
  final motion = SwitchMotion(
    value: on,
    clock: ManualMotionClock(frameRate: 120),
  );
  final off = on ? rest - GlassSwitchMetrics.ios.travel : rest;
  motion.advance(first.t - 0.1);
  final cursor = trace.cursor();
  var down = false;
  final drag = <double>[];
  for (final f in frames) {
    cursor.until(f.t, (touch) {
      switch (touch.phase) {
        case TraceTouch.began:
          motion.pointerDown(touch.t, touch.x);
          down = true;
        case TraceTouch.ended:
          motion.pointerUp(touch.t, touch.x);
          down = false;
        case _:
          motion.pointerMove(touch.t, touch.x);
      }
    });
    motion.advance(f.t);
    if (down) drag.add(off + motion.thumb - f.x);
  }
  motion.advance(frames.last.t + 2);
  return (
    value: motion.value,
    recorded: states.last,
    settled: (off + motion.thumb - frames.last.x).abs(),
    drag: rms(drag),
  );
}

void main() {
  test('a tap toggles off to on like the native switch', () {
    final e = _replayTap('switch-off-tap.jsonl', on: false);
    expect(e.center, lessThan(0.45));
    expect(e.width, lessThan(0.3));
  });

  test('a tap toggles on to off like the native switch', () {
    final e = _replayTap('switch-on-tap.jsonl', on: true);
    expect(e.center, lessThan(0.5));
    expect(e.width, lessThan(0.8));
  });

  test('release rules match the native captures', () {
    for (final (file, expected) in const [
      ('switch-off-drag-right50.jsonl', true),
      ('switch-off-drag-right8.jsonl', true),
      ('switch-off-drag-left50.jsonl', true),
      ('switch-off-drag-there-back.jsonl', false),
      ('switch-off-hold800.jsonl', true),
    ]) {
      final trace = ControlsCapture.simulator.load(file);
      final motion = SwitchMotion(
        value: false,
        clock: ManualMotionClock(frameRate: 60),
      );
      motion.advance(trace.touches.first.t - 0.1);
      for (final touch in trace.touches) {
        switch (touch.phase) {
          case TraceTouch.began:
            motion.pointerDown(touch.t, touch.x);
          case TraceTouch.ended:
            motion.pointerUp(touch.t, touch.x);
          default:
            motion.pointerMove(touch.t, touch.x);
        }
      }
      motion.advance(trace.touches.last.t + 2);
      expect(motion.value, expected, reason: file);
      final settled = _thumbFrames(trace).last;
      expect(_offX + motion.thumb, closeTo(settled.x, 0.5), reason: file);
    }
  });

  test('a drag flips the shown state every 25 pt toward the other one', () {
    const variants = {'a': true, 'b': true, 'c': true, 'd': false, 'e': true};
    final drag = <double>[];
    for (final MapEntry(key: variant, value: expected) in variants.entries) {
      for (final rep in [1, 2, 3]) {
        final file = 'switch-tb-$variant$rep.jsonl';
        final e = _replayDevice(file);
        expect(e.value, expected, reason: file);
        expect(e.recorded, expected, reason: '$file recording');
        expect(e.settled, lessThan(0.5), reason: '$file settled thumb');
        expect(e.drag, lessThan(1.6), reason: '$file drag');
        drag.add(e.drag);
      }
    }
    expect(rms(drag), lessThan(1.2));
  });

  test("a switch of another size travels its own track and scales the "
      "drag's distances with it", () {
    const big = GlassSwitchMetrics(
      trackSize: Size(126, 56),
      inset: 4,
      thumbSize: Size(74, 48),
      liftedThumbSize: Size(116, 76.66),
    );
    expect(big.travel, 44);
    expect(big.scale, 2);
    final shown = <bool>[];
    final motion = SwitchMotion(
      value: false,
      metrics: big,
      clock: ManualMotionClock(),
      onEvent: (event) {
        if (event is SwitchShown) shown.add(event.on);
      },
    );
    motion.pointerDown(0, 10);
    motion.pointerMove(0.2, 10 + 30);
    expect(shown, isEmpty, reason: '30 points is past 25 but short of 50');
    motion.pointerMove(0.3, 10 + 52);
    expect(shown, [true]);
    motion.pointerUp(0.4, 10 + 52);
    motion.advance(2);
    expect(motion.thumb, moreOrLessEquals(44, epsilon: 0.5));
  });

  test('earlier device captures keep their release rules', () {
    for (final file in const [
      'switch-off-drag-left50.jsonl',
      'switch-off-drag-right100.jsonl',
      'switch-off-drag-right15.jsonl',
      'switch-off-drag-right50.jsonl',
      'switch-off-drag-right8.jsonl',
      'switch-off-fling40.jsonl',
      'switch-off-hold800.jsonl',
      'switch-off-tap.jsonl',
      'switch-on-tap.jsonl',
      'switch-taps.jsonl',
    ]) {
      final e = _replayDevice(file);
      expect(e.value, e.recorded, reason: file);
      expect(e.settled, lessThan(0.5), reason: '$file settled thumb');
    }
  });

  test('a drag whose recorded thumb never reached the far end toggles', () {
    // The earliest device there-and-back capture tracked the finger late:
    // its thumb trails the finger by about 20 pixels and even retreats
    // while the finger advances, so its touches cannot be replayed. The
    // release rule still holds on the thumb it recorded.
    final trace = ControlsCapture.device.load(
      'switch-off-drag-there-back.jsonl',
    );
    final up = trace.touches.lastWhere((t) => t.phase == TraceTouch.ended).t;
    final frames = [
      for (final f in _thumbFrames(trace))
        if (f.t <= up) f,
    ];
    final rest = frames.first.x;
    final reach = frames.fold<double>(
      0,
      (m, f) => math.max(m, f.x - rest),
    );
    final on = [
      for (final row in trace.states)
        if (row['on'] != null) row['on']! as bool,
    ];
    expect(reach, lessThan(GlassSwitchMetrics.ios.travel - 4));
    expect(on.first, isFalse);
    expect(on.last, isTrue);
  });

  test('a value the app sets while the finger drags the thumb leaves its '
      'flex where it is', () {
    final motion = SwitchMotion(
      value: false,
      clock: ManualMotionClock(frameRate: 60),
    );
    var t = 0.0;
    motion.advance(t);
    motion.pointerDown(t, _offX);
    for (var i = 1; i <= 30; i++) {
      t = i / 60;
      motion.pointerMove(t, _offX + i);
      motion.advance(t);
    }
    final before = motion.lens.scaleX(t);
    expect(before, isNot(closeTo(1, 1e-3)), reason: 'the drag flexes it');
    motion.setValue(t, value: true);
    expect(motion.lens.scaleX(t), closeTo(before, 1e-9));
  });
}
