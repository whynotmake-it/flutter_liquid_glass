import 'dart:ui';

import 'package:apple_liquid_glass/src/motion_laws/glass_press_motion.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/glass_button_replay.dart';
import 'support/onset.dart';
import 'support/trace.dart';

const _dir = 'test/fixtures/ios27-device/alert';

/// The rms bound on the platter's size, model minus recording, in points.
const double _liftTolerance = 0.35;

/// The rms bound on the platter's shift toward a dragging finger, model
/// minus recording, in points.
const double _leanTolerance = 0.06;

/// The rows of one recording compared and their errors, in points: `lift`
/// the platter's width and height, `lean` its center's x and y, and
/// `recordedLean` the recorded shift of its center alone.
typedef _Replay = ({
  int rows,
  List<double> lift,
  List<double> lean,
  List<double> recordedLean,
});

/// The alert's platter in [file] against the press it wears, a
/// [GlassPressMotion] of the platter's size fed every touch at its stamp in the
/// platter's box, at each platter row from the touch-down on.
_Replay _replay(String file) {
  final trace = Trace.load('$_dir/$file');
  final platter = [
    for (final r in trace.rows)
      if (r.kind == 'V' && r['cls'] == 'alert') r,
  ];
  final down = trace.touches.firstWhere((t) => t.phase == TraceTouch.began).t;
  final rest = platter.lastWhere((r) => r.t < down);
  final center = Offset(rest.d('x'), rest.d('y'));
  final size = Size(rest.d('bw'), rest.d('bh'));
  final origin = center - size.center(Offset.zero);
  final m = GlassPressMotion(size: size);
  m.advance(down - 1);
  final touches = trace.cursor();
  final lift = <double>[];
  final lean = <double>[];
  final recordedLean = <double>[];
  var rows = 0;
  for (final r in platter) {
    if (r.t < down) continue;
    touches.until(r.t, (touch) {
      feedPress(m, touch.t, touch.phase, Offset(touch.x, touch.y) - origin);
    });
    m.advance(r.t);
    rows++;
    final shift = Offset(r.d('x'), r.d('y')) - center;
    lift.addAll([
      m.scaleX * size.width - r.d('w'),
      m.scaleY * size.height - r.d('h'),
    ]);
    lean.addAll([m.lean.dx - shift.dx, m.lean.dy - shift.dy]);
    recordedLean.addAll([shift.dx, shift.dy]);
  }
  return (rows: rows, lift: lift, lean: lean, recordedLean: recordedLean);
}

void main() {
  test('a press and a tap lift the alert and let it go like the device, '
      'touches at their stamps', () {
    // The whole 320 x 264 platter lifts 4 pt by the glass button's law at
    // its size: 0.31 and 0.28 pt rms, width and height together. The
    // device lifts 12 - 16 ms after the model fed the stamp, within the lag
    // of a glass button's first touch (glass_button_replay_test.dart holds
    // it), so the tap's lift peaks at 322.06 pt where the model reaches
    // 322.52; with the touch-down fitted alone both replay to 0.11.
    expect(
      GlassPressMotion(size: const Size(320, 264)).liftedScale * 320,
      closeTo(324, 1e-6),
    );
    for (final (file, rows) in [
      ('alert-press.jsonl', 24),
      ('alert-tap.jsonl', 12),
    ]) {
      final r = _replay(file);
      expect(r.rows, rows, reason: file);
      expect(rms(r.lift), lessThan(_liftTolerance), reason: file);
    }
  });

  test('a finger that drags leans the alert after it like the device and '
      'keeps it lifted', () {
    // Dragged right, left, down and back, and slid down past the platter's
    // edge, the platter shifts up to 1.3 pt (0.21 and 0.40 pt rms); the
    // model, fed the touches at their stamps, follows within 0.005 and
    // 0.013 pt rms and holds the lift within 0.11 and 0.19 pt.
    for (final (file, rows) in [
      ('alert-lean.jsonl', 221),
      ('alert-slide.jsonl', 121),
    ]) {
      final r = _replay(file);
      expect(r.rows, rows, reason: file);
      expect(
        rms(r.recordedLean),
        greaterThan(3 * _leanTolerance),
        reason: file,
      );
      expect(rms(r.lean), lessThan(_leanTolerance), reason: file);
      expect(rms(r.lift), lessThan(_liftTolerance), reason: file);
    }
  });
}
