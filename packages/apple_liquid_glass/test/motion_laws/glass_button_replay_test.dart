import 'dart:ui';

import 'package:apple_liquid_glass/src/motion_laws/glass_press_motion.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/controls.dart';
import 'support/glass_button_replay.dart';
import 'support/onset.dart';
import 'support/trace.dart';

/// The holds of 0.8 s, each the first touch of its recording, on the
/// device and on the simulator.
const _holds = [
  ('button-glass-44x44-hold800.jsonl', Size(44, 44)),
  ('button-glass-60x44-hold800.jsonl', Size(60, 44)),
  ('button-glass-120x44-hold800.jsonl', Size(120, 44)),
  ('button-glass-200x44-hold800.jsonl', Size(200, 44)),
  ('button-glass-300x44-hold800.jsonl', Size(300, 44)),
  ('button-glass-200x100-hold800.jsonl', Size(200, 100)),
  ('button-prominent-120x44-hold800.jsonl', Size(120, 44)),
];

/// Four taps of 83 ms, 1.5 s apart, on the 44 x 44 button.
const _taps = 'button-glass-44x44-taps.jsonl';

/// The rms bound on the lift scale of a hold, from either source.
const double _scaleTolerance = 3e-4;

/// Seconds from the release [up] to the release stamp that best replays
/// the return of that tap of [rows]: each press starts where the recorded
/// one does, and the rms of the return until the next touch is searched
/// over the release stamps within 30 ms of [up].
double _tapReleaseLag(
  List<TraceFrame> rows,
  Size size,
  List<TraceTouch> touches,
  TraceTouch up,
) {
  final center = size.center(Offset.zero);
  final nextDown = touches.firstWhere(
    (t) => t.phase == TraceTouch.began && t.t > up.t,
    orElse: () => TraceTouch(up.t + 1.2, TraceTouch.began, 0, 0),
  );
  double cost(double lag) {
    final events = <GlassTouch>[
      for (final t in touches)
        if (t.phase == TraceTouch.began)
          (
            t: t.t + glassPressLag(rows, size, t.t),
            phase: TraceTouch.began,
            at: center,
          )
        else if (t.phase == TraceTouch.ended)
          (t: t.t + (t == up ? lag : 0), phase: TraceTouch.ended, at: center),
    ];
    return rms([
      for (final e in glassErrors(rows, size, events, nextDown.t))
        if (!e.pressed && e.t > up.t) e.error,
    ]);
  }

  var lo = -0.03;
  var hi = 0.03;
  for (var i = 0; i < 40; i++) {
    final a = hi - 0.618 * (hi - lo);
    final b = lo + 0.618 * (hi - lo);
    if (cost(a) < cost(b)) {
      hi = b;
    } else {
      lo = a;
    }
  }
  return (lo + hi) / 2;
}

/// The lift scale of the button in [file] against the model, with the
/// press and release starts solved from the first moving frames because
/// the simulator delivers touches 16 to 45 ms late; `releaseLag` is the
/// model's release stamp, which the model takes up
/// [GlassPressMotion.touchDelay] later, minus the recorded one.
({double press, double release, double peak, double releaseLag}) _simulatorHold(
  String file,
  Size size,
) {
  final trace = ControlsCapture.simulator.load(file);
  final rows = trace.layer('0.0');
  final up = trace.touches.lastWhere((t) => t.phase == TraceTouch.ended).t;
  final center = Offset(size.width / 2, size.height / 2);
  final moving = rows.indexWhere(
    (f) => f.t > trace.touches.first.t - 0.02 && f.sx > 1.0005,
  );
  final first = rows[moving];
  final pressDt = timeToReach(
    (dt) {
      final m = GlassPressMotion(size: size);
      m.pointerDown(0, center);
      m.advance(dt);
      return m.scale;
    },
    first.sx,
    span: 0.1,
  );
  final plateau = rows.lastWhere((f) => f.t < up - 0.005).sx;
  final dropping = rows.indexWhere(
    (f) => f.t > up - 0.03 && f.sx < plateau - 0.002,
  );
  final drop = rows[dropping];
  final releaseDt = timeToReach(
    (dt) {
      final m = GlassPressMotion(size: size);
      m.pointerDown(-5, center);
      m.pointerUp(0, center);
      m.advance(dt);
      return m.scale;
    },
    drop.sx,
    span: 0.1,
  );
  final releaseAt = drop.t - releaseDt;
  final m = GlassPressMotion(size: size);
  m.advance(first.t - pressDt - 0.1);
  m.pointerDown(first.t - pressDt, center);
  final press = <double>[];
  final release = <double>[];
  var released = false;
  for (final f in rows.skip(moving)) {
    if (!released && f.t >= releaseAt) {
      m.pointerUp(releaseAt, center);
      released = true;
    }
    if (f.t > releaseAt + 1.2) break;
    m.advance(f.t);
    (released ? release : press).add(m.scale - f.sx);
  }
  return (
    press: rms(press),
    release: rms(release),
    peak: m.liftedScale - plateau,
    releaseLag: releaseAt - up,
  );
}

/// The lean of the 120 x 44 button while a finger drags 150 pixels off
/// and back, against the model fed the recorded touches.
({double lean, double stretch}) _leanReplay({bool device = false}) {
  final capture = device ? ControlsCapture.device : ControlsCapture.simulator;
  final trace = capture.load('button-glass-120x44-drag-off-back.jsonl');
  const size = Size(120, 44);
  final origin = Offset(
    capture.controlX - 60,
    400 - 22,
  );
  final m = GlassPressMotion(size: size);
  m.advance(trace.touches.first.t - 1);
  final touches = trace.cursor();
  final up = trace.touches.lastWhere((t) => t.phase == TraceTouch.ended).t;
  final lean = <double>[];
  final stretch = <double>[];
  for (final f in trace.layer('0.0')) {
    if (f.t < trace.touches.first.t + 0.3 || f.t > up) continue;
    touches.until(f.t, (touch) {
      feedPress(m, touch.t, touch.phase, Offset(touch.x, touch.y) - origin);
    });
    m.advance(f.t);
    lean.add(m.lean.dx - f.tx);
    stretch.add((m.scaleX - m.scaleY) - (f.sx - f.sy));
  }
  return (lean: rms(lean), stretch: rms(stretch));
}

void main() {
  test('a glass button lifts and returns when the device does, touches at '
      'their logged stamps', () {
    // The press of every touch but the first of a recording (see the
    // test below) and every release land within UIKit's delivery
    // spread of the model fed the touch at its stamp.
    final taps = ControlsCapture.device.load(_taps);
    const size = Size(44, 44);
    final rows = taps.layer('0.0');
    final downs = [
      for (final t in taps.touches)
        if (t.phase == TraceTouch.began) t.t,
    ];
    expect(downs, hasLength(4));
    final presses = [
      for (final down in downs.skip(1)) glassPressLag(rows, size, down),
    ];
    final releases = [
      for (final up in taps.touches.where((t) => t.phase == TraceTouch.ended))
        _tapReleaseLag(rows, size, taps.touches, up),
      for (final (file, size) in _holds)
        () {
          final trace = ControlsCapture.device.load(file);
          final up = trace.touches
              .lastWhere((t) => t.phase == TraceTouch.ended)
              .t;
          return glassReleaseLag(trace.layer('0.0'), size, up);
        }(),
    ];
    expect(releases, hasLength(11));
    for (final lag in [...presses, ...releases]) {
      expect(lag.abs(), lessThan(deliverySpread));
    }
    expect(median(presses).abs(), lessThan(deviceFrame / 2));
    expect(median(releases).abs(), lessThan(deviceFrame / 2));
  });

  test('a held glass button lifts and returns like the device once it '
      'starts', () {
    // Press and release start where the recorded ones do: the replay
    // checks the lift and the return apart from their onsets, which the
    // test above checks against the delivery spread. A millisecond moves
    // the return by about 1e-3.
    for (final (file, size) in _holds) {
      final trace = ControlsCapture.device.load(file);
      final rows = trace.layer('0.0');
      final center = size.center(Offset.zero);
      final down = trace.touches
          .firstWhere((t) => t.phase == TraceTouch.began)
          .t;
      final up = trace.touches.lastWhere((t) => t.phase == TraceTouch.ended).t;
      final errors = glassErrors(rows, size, [
        (
          t: down + glassPressLag(rows, size, down),
          phase: TraceTouch.began,
          at: center,
        ),
        (
          t: up + glassReleaseLag(rows, size, up),
          phase: TraceTouch.ended,
          at: center,
        ),
      ], up + 1.2);
      final press = [
        for (final e in errors)
          if (e.pressed) e.error,
      ];
      final release = [
        for (final e in errors)
          if (!e.pressed) e.error,
      ];
      expect(rms(press), lessThan(_scaleTolerance), reason: '$file press');
      expect(rms(release), lessThan(_scaleTolerance), reason: '$file release');
    }
  });

  test('the first touch after a glass button appears lifts one setup late, '
      '11.8 - 20.9 ms after the model fed its stamp', () {
    // UIKit sets the button up on that touch: the next display frame comes
    // 20.6 - 21.5 ms after the one before instead of 8.3, so the lift
    // starts 37.8 - 46.9 ms after the stamp, past the 14.6 ms delivery
    // spread. The model does not reproduce this one-time cost; the band
    // holds it, so a change either way shows.
    for (final (file, size) in [..._holds, (_taps, const Size(44, 44))]) {
      final trace = ControlsCapture.device.load(file);
      final down = trace.touches
          .firstWhere((t) => t.phase == TraceTouch.began)
          .t;
      expect(
        glassPressLag(trace.layer('0.0'), size, down),
        inInclusiveRange(0.0115, 0.0215),
        reason: file,
      );
    }
  });

  test('glass buttons lift and land by their size', () {
    for (final (file, size) in _holds) {
      final e = _simulatorHold(file, size);
      expect(e.press, lessThan(_scaleTolerance), reason: '$file press');
      expect(e.release, lessThan(_scaleTolerance), reason: '$file release');
      expect(e.peak.abs(), lessThan(1e-4), reason: '$file lifted scale');
      expect(
        (e.releaseLag + GlassPressMotion.touchDelay).abs(),
        lessThan(0.02),
        reason: '$file release',
      );
    }
  });

  test('a glass button leans after a finger that drags off', () {
    // The flex takes up each touch GlassPressMotion.touchDelay
    // after its stamp, as UIKit's does: the device lean halves (0.065 to
    // 0.026 pt rms) and the stretch, against the touches taken up at
    // once, grows from 0.0015 / 0.0016 to 0.0024 / 0.0026.
    final e = _leanReplay();
    expect(e.lean, lessThan(0.05));
    expect(e.stretch, lessThan(0.003));
    final d = _leanReplay(device: true);
    expect(d.lean, lessThan(0.05));
    expect(d.stretch, lessThan(0.003));
  });
}
