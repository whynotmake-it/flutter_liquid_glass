import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/src/motion_laws/slider_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/small_lens_motion.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/controls.dart';
import 'support/onset.dart';
import 'support/slider_feed.dart';
import 'support/trace.dart';

({
  SliderMotion motion,
  double left,
  Trace trace,
  StampCursor<TraceTouch> touches,
  Map<TraceTouch, bool> waits,
})
_slider(
  String file, {
  double width = 300,
  double value = 0.3,
  bool device = false,
}) {
  final capture = device ? ControlsCapture.device : ControlsCapture.simulator;
  final trace = capture.load(file);
  final motion = SliderMotion(
    width: width,
    value: value,
    clock: ManualMotionClock(frameRate: 60),
  );
  motion.advance(trace.touches.first.t - 1);
  final lag = device ? deviceDeliveryLag : 0.0;
  return (
    motion: motion,
    left: capture.controlX - width / 2,
    trace: trace,
    touches: trace.cursor(lag: lag),
    waits: waitedBegins(trace, width, value, lag),
  );
}

/// The model's value at every recorded valueChanged event during the
/// drag, as errors in pixels of thumb travel.
({double drag, int n}) _sliderValues(
  String file, {
  double width = 300,
  double value = 0.3,
  bool device = false,
}) {
  final s = _slider(file, width: width, value: value, device: device);
  final feed = feedSlider(s.motion, s.left, s.waits);
  final up = s.trace.touches.lastWhere((t) => t.phase == TraceTouch.ended).t;
  final drag = <double>[];
  for (final e in s.trace.events) {
    if (e['e'] != 'valueChanged') continue;
    final t = (e['t']! as num).toDouble();
    if (t >= up) break;
    s.touches.until(device ? t : t - 0.002, feed);
    s.motion.advance(t);
    drag.add((s.motion.value - (e['v']! as num).toDouble()) * width);
  }
  return (drag: rms(drag), n: drag.length);
}

/// The lens of [file] against the small lens model: lift progress and
/// size, with the lift and landing starts solved from the first moving
/// frames because the simulator delivers touches 16 to 45 ms late.
({double progress, double width, double height}) _liftReplay(String file) {
  final trace = ControlsCapture.simulator.load(file);
  final frames = trace.track('lens');
  final lifting = frames.indexWhere((f) => f.opt('lpp')! > 0.5);
  final first = frames[lifting];
  final liftDt = timeToReach(
    (dt) {
      final lens = _lens();
      lens.lift(0);
      return lens.progress(dt);
    },
    first.opt('lpp')!,
    span: 0.1,
  );
  final liftAt = first.t - liftDt;
  final landing = frames.indexWhere(
    (f) => f.t > liftAt + 0.5 && f.opt('lpp')! < 0.999,
  );
  final drop = frames[landing];
  final landDt = timeToReach(
    (dt) {
      final lens = _lens();
      lens.lift(-5);
      lens.unlift(0);
      lens.advance(dt);
      return lens.progress(dt);
    },
    drop.opt('lpp')!,
    span: 0.1,
  );
  final landAt = drop.t - landDt;
  final lens = _lens();
  lens.lift(liftAt);
  var landed = false;
  final progress = <double>[];
  final width = <double>[];
  final height = <double>[];
  double? previous;
  for (final f in frames.skip(lifting)) {
    if (!landed && f.t >= landAt) {
      lens.unlift(landAt);
      landed = true;
    }
    final lpp = f.opt('lpp')!;
    final stale = lpp == previous && lpp != 0 && lpp != 1;
    previous = lpp;
    if (stale) continue;
    lens.advance(f.t);
    progress.add(lens.progress(f.t) - f.opt('lpp')!);
    final size = lens.size(f.t);
    width.add(size.width - f.bw);
    height.add(size.height - f.bh);
  }
  return (progress: rms(progress), width: rms(width), height: rms(height));
}

SmallLensMotion _lens() => SmallLensMotion(
  restSize: GlassSliderMetrics.ios.thumbSize,
  liftedSize: GlassSliderMetrics.ios.liftedThumbSize,
  clock: ManualMotionClock(frameRate: 60),
);

/// The track ends and height of the slider in [file] against the model.
({double left, double right, double height, int n}) _stretchReplay(
  String file, {
  double width = 300,
  double value = 0.3,
  bool device = false,
}) {
  final s = _slider(file, width: width, value: value, device: device);
  final feed = feedSlider(s.motion, s.left, s.waits);
  final left = <double>[];
  final right = <double>[];
  final height = <double>[];
  for (final f in s.trace.layer('0.0.0')) {
    if (f.t < s.trace.touches.first.t) continue;
    s.touches.until(f.t, feed);
    s.motion.advance(f.t);
    final ends = s.motion.trackEnds;
    left.add(s.left + ends.left - (f.x - f.w / 2));
    right.add(s.left + ends.right - (f.x + f.w / 2));
    height.add(s.motion.currentTrackHeight - f.h);
  }
  return (
    left: rms(left),
    right: rms(right),
    height: rms(height),
    n: left.length,
  );
}

/// The thumb center of the device slider in [file] against the model
/// while the finger is down, and the finger's lead over the recorded and
/// the modelled thumb when the value first reaches an end.
({double thumb, double lead, double modelLead, int n}) _thumbReplay(
  String file, {
  required double width,
  required double value,
}) {
  final s = _slider(file, width: width, value: value, device: true);
  final up = s.trace.touches.lastWhere((t) => t.phase == TraceTouch.ended).t;
  final atEnd = s.trace.events.where((e) {
    final v = (e['v']! as num).toDouble();
    return e['e'] == 'valueChanged' && (v == 0 || v == 1);
  }).firstOrNull;
  final endTime = (atEnd?['t'] as num?)?.toDouble() ?? double.infinity;
  final thumb = <double>[];
  var finger = s.trace.touches.first.x;
  var lead = double.nan;
  var modelLead = double.nan;
  for (final f in s.trace.layer('0.0.1')) {
    if (f.t < s.trace.touches.first.t || f.t > up) continue;
    s.touches.until(f.t, (touch) {
      finger = touch.x;
      feedSlider(s.motion, s.left, s.waits)(touch);
    });
    s.motion.advance(f.t);
    final model = s.left + s.motion.thumbCenter;
    thumb.add(model - f.x);
    if (lead.isNaN && f.t >= endTime) {
      lead = (finger - f.x).abs();
      modelLead = (finger - model).abs();
    }
  }
  return (
    thumb: rms(thumb),
    lead: lead,
    modelLead: modelLead,
    n: thumb.length,
  );
}

/// The glide of a device slider capture after its release: the travel
/// since the release, recorded against modelled, as the rms error in
/// pixels of thumb travel and the error of the final value.
///
/// The device reports each value change as it delivers the move behind it,
/// some milliseconds after the touch's own time, and a synthesized lift
/// arrives with the last moves, which then count toward the release speed
/// but never move the value (UIKit's pan drives the value only while it
/// changes, slider passport). So the device's release is its last change
/// before the pause its release spring starts after, the glide is the
/// travel from there, and the lift reaches the device one touch interval
/// after that change, with the move it drops.
({double glide, double end}) _glideReplay(String file) {
  final width = file.contains('w200') ? 200.0 : 300.0;
  final trace = ControlsCapture.device.load(file);
  final left = ControlsCapture.device.controlX - width / 2;
  final start = trace.states.firstWhere((row) => row['v'] != null)['v']!;
  final changes = [
    for (final e in trace.events)
      if (e['e'] == 'valueChanged')
        (t: (e['t']! as num).toDouble(), v: (e['v']! as num).toDouble()),
  ];
  final motion = SliderMotion(
    width: width,
    value: (start as num).toDouble(),
    clock: ManualMotionClock(frameRate: 120),
  );
  final travel = motion.travel;
  final up = trace.touches.lastWhere((t) => t.phase == TraceTouch.ended).t;
  motion.advance(trace.touches.first.t - 0.5);
  for (final touch in trace.touches) {
    if (touch.t > up) break;
    final x = touch.x - left;
    switch (touch.phase) {
      case TraceTouch.began:
        motion.pointerDown(touch.t, x);
      case TraceTouch.ended:
        motion.pointerUp(touch.t, x);
      case _:
        motion.pointerMove(touch.t, x);
    }
  }
  final model = motion.value;
  var release = 0;
  var pause = 0.0;
  for (var i = 0; i + 1 < changes.length; i++) {
    final next = changes[i + 1].t;
    if (next < up - 0.03 || next > up + 0.06) continue;
    if (next - changes[i].t > pause) {
      pause = next - changes[i].t;
      release = i;
    }
  }
  final from = changes[release];
  final moves = trace.touches
      .where((t) => t.phase == TraceTouch.moved && t.t <= up)
      .toList();
  final interval = moves.last.t - moves[moves.length - 2].t;
  final delay = math.max(from.t + interval - up, 0).toDouble();
  final glide = <double>[];
  for (final (:t, :v) in changes.skip(release + 1)) {
    if (t - delay > up + 0.6) break;
    motion.advance(t - delay);
    glide.add((motion.value - model - (v - from.v)) * travel);
  }
  motion.advance(up + 2);
  return (
    glide: rms(glide),
    end: (motion.value - model - (changes.last.v - from.v)) * travel,
  );
}

/// The fill end the model draws for every value within 0.04 of an end a
/// device slider in [file] showed while its track was at rest, as the
/// largest error in points (mid-track the fill presentation trails a fast
/// value by a frame, and at the ends themselves the stretch rows can lag
/// the fill's).
double _fillReplay(String file, double width) {
  final trace = ControlsCapture.device.load(file);
  final motion = SliderMotion(
    width: width,
    value: 0,
    clock: ManualMotionClock(frameRate: 120),
  );
  var value = 0.0;
  var worst = 0.0;
  var track = width;
  var n = 0;
  final rows = <(double, int, Object)>[
    for (final s in trace.states) ((s['t']! as num).toDouble(), 0, s),
    for (final l in trace.layers) (l.t, 1, l),
  ];
  rows.sort((a, b) => a.$1 == b.$1 ? a.$2 - b.$2 : a.$1.compareTo(b.$1));
  for (final (_, _, row) in rows) {
    if (row is Map<String, Object?>) {
      final v = row['v'] as num?;
      if (v != null) value = v.toDouble();
      continue;
    }
    final layer = row as TraceFrame;
    if (layer.raw['c'] == 'track') track = layer.w;
    if (layer.raw['c'] != 'fill' || (track - width).abs() > 0.01) continue;
    if (value == 0 || value == 1 || (value > 0.04 && value < 0.96)) continue;
    motion.setValue(0, value);
    worst = math.max(worst, (motion.fillEnd - layer.w).abs());
    n++;
  }
  expect(n, greaterThan(15), reason: file);
  return worst;
}

/// How long before its own timestamp a probe layer row was committed: the
/// presentation row of a tick shows the state of the previous frame.
const double _rowLag = 1 / 120;

/// A stepped device slider in [file] replayed into the model: the fill
/// end and thumb center errors in points and the reported stops.
({double fill, double thumb, double stops}) _ticksReplay(String file) {
  final s = _slider(file, value: 0, device: true);
  s.motion.ticks = 5;
  final feed = feedSlider(s.motion, s.left, s.waits);
  final fill = <double>[];
  final thumb = <double>[];
  var stops = 0.0;
  final rows = <(double, int, Object)>[
    for (final st in s.trace.states) ((st['t']! as num).toDouble(), 0, st),
    for (final l in s.trace.layers) (l.t, 1, l),
    for (final f in s.trace.frames) (f.t, 2, f),
  ];
  rows.sort((a, b) => a.$1 == b.$1 ? a.$2 - b.$2 : a.$1.compareTo(b.$1));
  final first = s.trace.touches.first.t;
  for (final (t, _, row) in rows) {
    if (t < first) continue;
    s.touches.until(t - _rowLag, feed);
    s.motion.advance(t - _rowLag);
    if (row is Map<String, Object?>) {
      final v = row['v'] as num?;
      if (v != null) {
        stops = math.max(stops, (s.motion.reportedValue - v).abs());
      }
      continue;
    }
    final f = row as TraceFrame;
    if (f.path == null) {
      thumb.add(s.motion.thumbCenter + s.left - f.x);
    } else if (f.raw['c'] == 'fill') {
      fill.add(s.motion.fillEnd + s.left - (f.x + f.w / 2));
    }
  }
  return (fill: rms(fill), thumb: rms(thumb), stops: stops);
}

void main() {
  test('a fling released just short of an end bounces off it, the track '
      'stretching by the release spring past the end', () {
    final motion = SliderMotion(
      width: 300,
      value: 0.667,
      clock: ManualMotionClock(frameRate: 120),
    );
    motion.advance(0);
    final from = motion.thumbCenter;
    motion.pointerDown(0.1, from);
    var x = from;
    for (var i = 1; i <= 30; i++) {
      x = from + i * 400 / 120;
      motion.pointerMove(0.1 + i / 120, x);
    }
    const up = 0.1 + 30 / 120;
    motion.pointerUp(up, x);
    expect(motion.value, lessThan(0.97));
    expect(motion.stretch, 0);
    var peak = 0.0;
    var peakAt = 0.0;
    for (var i = 1; i <= 120; i++) {
      motion.advance(up + i / 120);
      if (motion.stretch > peak) {
        peak = motion.stretch;
        peakAt = i / 120;
      }
    }
    expect(peak, inInclusiveRange(1, 3));
    expect(peakAt, inInclusiveRange(0.08, 0.16));
    expect(motion.value, 1);
    expect(motion.stretch, closeTo(0, 0.01));
  });

  group('replays of the native recordings', () {
    test('a released slider glides on like the device', () {
      final all = <double>[];
      for (final file in const [
        'slider-w300-glide-v150.jsonl',
        'slider-w300-glide-v250.jsonl',
        'slider-w300-glide-v400.jsonl',
        'slider-w200-glide-v150.jsonl',
        'slider-w200-glide-v250.jsonl',
        'slider-w200-glide-v400.jsonl',
      ]) {
        final e = _glideReplay(file);
        expect(e.glide, lessThan(0.8), reason: '$file glide');
        expect(e.end.abs(), lessThan(0.2), reason: '$file end');
        all.add(e.glide);
      }
      expect(rms(all), lessThan(0.5));

      final stale = _glideReplay('slider-w300-drag-slow.jsonl');
      expect(stale.glide, lessThan(1), reason: 'a release after a stop');
      expect(stale.end.abs(), lessThan(0.1), reason: 'a release after a stop');
    });

    test('the slider thumb lifts and lands like the recorded lens', () {
      final hold = _liftReplay('slider-w300-hold800-thumb.jsonl');
      expect(hold.progress, lessThan(0.002));
      expect(hold.width, lessThan(0.25));
      expect(hold.height, lessThan(0.16));
      final drag = _liftReplay('slider-w300-drag-slow.jsonl');
      expect(drag.progress, lessThan(0.025));
      expect(drag.width, lessThan(0.35));
      expect(drag.height, lessThan(0.25));
    });

    test('the fill runs out to the track ends like the device', () {
      expect(_fillReplay('slider-w300-video-dark.jsonl', 300), lessThan(0.15));
      expect(
        _fillReplay('slider-w200-end-max-fill.jsonl', 200),
        lessThan(0.15),
      );
      expect(
        _fillReplay('slider-w200-end-min-fill.jsonl', 200),
        lessThan(0.15),
      );
    });

    test('a stepped slider follows the device detent curve', () {
      final e = _ticksReplay('slider-ticks5-video-dark.jsonl');
      expect(e.stops, lessThan(1e-6));
      expect(e.fill, lessThan(1.85));
      expect(e.thumb, lessThan(1.55));
    });

    test('device stepped thumbs undo the detent curve onto touch pixels', () {
      for (final file in const [
        'slider-ticks5-video-dark.jsonl',
        'slider-ticks5-drag.jsonl',
      ]) {
        final trace = ControlsCapture.device.load(file);
        final left = ControlsCapture.device.controlX - 150;
        const travel = 300 - 37.0;
        const half = 0.125;
        final off = <double>[];
        for (final f in trace.frames) {
          final place = f.x - ((f.raw['tx'] as num?)?.toDouble() ?? 0);
          final v = (place - left - 18.5) / travel;
          final stop = (v * 4).round().clamp(0, 4) / 4;
          final d = (v - stop) / half;
          if ((d * half * travel).abs() < 0.5 || d.abs() > 0.98) continue;
          final u = math.pow(d.abs(), 1 / SliderMotion.tickExponent);
          final px = (stop + d.sign * u * half) * 300 * 3;
          off.add((px - px.roundToDouble()).abs() / 3);
        }
        off.sort();
        expect(off.length, greaterThan(50), reason: file);
        expect(off[off.length ~/ 2], lessThan(0.01), reason: file);
      }
    });

    test('stepped slider ticks sit where the device draws them', () {
      final trace = ControlsCapture.device.load(
        'slider-ticks5-video-dark.jsonl',
      );
      final recorded = <String, double>{
        for (final l in trace.layers)
          if (l.raw['c'] == 'tick')
            l.path!: l.x - (ControlsCapture.device.controlX - 150),
      };
      final ticks = recorded.values.toList();
      ticks.sort();
      final motion = SliderMotion(
        width: 300,
        value: 0,
        ticks: 5,
        clock: ManualMotionClock(frameRate: 120),
      );
      final model = motion.tickCenters;
      expect(model.length, ticks.length);
      for (var i = 0; i < model.length; i++) {
        expect(model[i], moreOrLessEquals(ticks[i], epsilon: 1e-6));
      }
      final y = trace.layers.firstWhere((l) => l.raw['c'] == 'tick').y;
      expect(y - 400, GlassSliderMetrics.ios.tickOffset);
    });

    test('a slider drag maps the finger by the full track width', () {
      for (final (file, width, value, limit) in [
        ('slider-w300-drag-slow.jsonl', 300.0, 0.3, 0.2),
        ('slider-w200-drag-slow.jsonl', 200.0, 0.3, 0.2),
        ('slider-w300-glide-v150.jsonl', 300.0, 0.1, 0.3),
        ('slider-w300-glide-v250.jsonl', 300.0, 0.1, 0.5),
        ('slider-w300-glide-v400.jsonl', 300.0, 0.1, 1.7),
        ('slider-w200-glide-v150.jsonl', 200.0, 0.1, 0.05),
        ('slider-w200-glide-v250.jsonl', 200.0, 0.1, 0.05),
        ('slider-w200-glide-v400.jsonl', 200.0, 0.1, 0.05),
        ('slider-w200-end-max-slow.jsonl', 200.0, 0.5, 0.1),
        ('slider-w200-end-min-slow.jsonl', 200.0, 0.5, 0.5),
        ('slider-w200-sweep.jsonl', 200.0, 0.0, 0.55),
        ('slider-w260-sweep.jsonl', 260.0, 0.0, 0.1),
        ('slider-w200-nearend-max.jsonl', 200.0, 0.9, 0.05),
        ('slider-w200-offgrab-max.jsonl', 200.0, 0.5, 0.5),
        ('slider-w200-fast-max.jsonl', 200.0, 0.5, 0.05),
        ('slider-w200-fast-min.jsonl', 200.0, 0.5, 0.05),
        ('slider-w200-fling-max.jsonl', 200.0, 0.5, 0.05),
      ]) {
        final e = _sliderValues(file, width: width, value: value, device: true);
        expect(e.n, greaterThan(15), reason: file);
        expect(e.drag, lessThan(limit), reason: '$file drag');
      }
      for (final file in [
        'slider-w300-drag-pastend.jsonl',
        'slider-w300-drag-pastend-small.jsonl',
      ]) {
        final e = _sliderValues(file);
        expect(e.n, greaterThan(15), reason: file);
        expect(e.drag, lessThan(0.01), reason: '$file drag');
      }
    });

    test('a device slider thumb stays behind the finger at its ends', () {
      for (final (file, width, value, limit, leadTolerance) in [
        ('slider-w200-end-max-slow.jsonl', 200.0, 0.5, 0.7, 0.6),
        ('slider-w200-end-min-slow.jsonl', 200.0, 0.5, 0.5, 0.6),
        ('slider-w200-sweep.jsonl', 200.0, 0.0, 0.6, 0.6),
        ('slider-w260-sweep.jsonl', 260.0, 0.0, 0.4, 0.2),
        ('slider-w200-nearend-max.jsonl', 200.0, 0.9, 0.5, 0.6),
        ('slider-w200-atend-max.jsonl', 200.0, 1.0, 0.55, double.nan),
        ('slider-w200-offgrab-max.jsonl', 200.0, 0.5, 0.6, 1.0),
        ('slider-w200-fast-max.jsonl', 200.0, 0.5, 3.4, 6.0),
        ('slider-w200-fast-min.jsonl', 200.0, 0.5, 1.7, 3.5),
      ]) {
        final e = _thumbReplay(file, width: width, value: value);
        expect(e.n, greaterThan(70), reason: file);
        expect(e.thumb, lessThan(limit), reason: '$file thumb');
        if (!leadTolerance.isNaN) {
          expect(e.lead, greaterThan(14), reason: '$file lead');
          expect(
            (e.lead - e.modelLead).abs(),
            lessThan(leadTolerance),
            reason: '$file lead against the model',
          );
        }
        final st = _stretchReplay(
          file,
          width: width,
          value: value,
          device: true,
        );
        expect(st.n, greaterThan(70), reason: file);
        expect(st.left, lessThan(0.65), reason: '$file left end');
        expect(st.right, lessThan(0.65), reason: '$file right end');
        expect(st.height, lessThan(0.2), reason: '$file height');
      }
    });

    test('a slider dragged past an end stretches the track', () {
      for (final (file, limit) in [
        ('slider-w300-drag-pastend.jsonl', 0.25),
        ('slider-w300-drag-paststart.jsonl', 0.25),
        ('slider-w300-drag-pastend-far.jsonl', 0.75),
        ('slider-w300-drag-pastend-small.jsonl', 0.75),
      ]) {
        final e = _stretchReplay(file);
        expect(e.n, greaterThan(20), reason: file);
        expect(e.left, lessThan(limit), reason: '$file left end');
        expect(e.right, lessThan(limit), reason: '$file right end');
        expect(e.height, lessThan(limit / 2), reason: '$file height');
      }
    });
  });
}
