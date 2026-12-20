import 'dart:convert';
import 'dart:math' as math;

import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_morph_spec.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_tuning.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_anchor.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fixtures.dart';

const Offset _held = Offset(201, 300);
const Size _screen = Size(402, 874);
const double _frame = 1 / 120;

List<List<double>> _frames(Object? raw) => <List<double>>[
  for (final sample in (raw! as List).cast<List<Object?>>())
    <double>[for (final value in sample) (value! as num).toDouble()],
];

Map<String, Object?> _json(String name) => (jsonDecode(
  Fixtures.read('test/fixtures/ios27-device/context_menu/$name.json'),
) as Map).cast<String, Object?>();

Size _card(Map<String, Object?> c) {
  final size = (c['card']! as List).cast<num>();
  return Size(size[0].toDouble(), size[1].toDouble());
}

/// A context menu motion for a [size] view held at [_held], with a menu of
/// four rows [height] points tall in all.
MenuMotion _motion(Size size, {double height = 208}) {
  final held = Rect.fromCenter(
    center: _held,
    width: size.width,
    height: size.height,
  );
  final lift = GlassContextMenuInternal.previewScale(size);
  return MenuMotionInternal.create(
    source: MenuSource(held),
    bounds: _screen,
    tuning: MenuTuning.context,
    layout: ({required bool reversed}) => MenuLayout.uniform(
      4,
      rowHeight: (height - 20) / 4,
      reversed: reversed,
    ),
    attachment: MenuAttachment(
      held: held,
      preview: Rect.fromCenter(
        center: _held,
        width: size.width * lift,
        height: size.height * lift,
      ),
    ),
  );
}

/// The rms error of [device] samples (`(t, value)`) against [ours] at the
/// best placement of our zero within 0.25 s before the first device
/// sample.
double _replayError(
  List<(double, double)> device,
  List<(double, double)> ours,
) {
  double at(double t) {
    if (t <= ours.first.$1) return ours.first.$2;
    for (var i = 1; i < ours.length; i++) {
      final (t1, v1) = ours[i];
      if (t <= t1) {
        final (t0, v0) = ours[i - 1];
        return v0 + (v1 - v0) * (t - t0) / (t1 - t0);
      }
    }
    return ours.last.$2;
  }

  var best = double.infinity;
  for (var i = 0; i < 500; i++) {
    final zero = device.first.$1 - i / 2000;
    var squares = 0.0;
    for (final (t, value) in device) {
      final error = at(t - zero) - value;
      squares += error * error;
    }
    best = math.min(best, math.sqrt(squares / device.length));
  }
  return best;
}

/// A spring of [response] seconds and [damping] under 1 from 0 toward 1,
/// [t] seconds after it started at rest; 0 before.
double _step(double response, double damping, double t) {
  if (t <= 0) return 0;
  final w = 2 * math.pi / response;
  final wd = w * math.sqrt(1 - damping * damping);
  return 1 -
      math.exp(-damping * w * t) *
          (math.cos(wd * t) + damping * w / wd * math.sin(wd * t));
}

void main() {
  test('the context morph runs on the preview spring both ways, without '
      'kicks or fusion', () {
    const spec = MenuMorphSpec.context;
    expect(spec.absorb, spec.eject);
    expect(spec.speed, 1);
    expect(spec.kicks, isFalse);
    expect(spec.fuses, isFalse);
    expect(MenuTuning.context.openSpring, spec.eject);
    expect(MenuTuning.context.closeSpring, spec.eject);
  });

  test('the blob is 0.4 of the held view at its center on every recorded '
      'size', () {
    final growth = _json('growth');
    var count = 0;
    for (final c in (growth['cases']! as List).cast<Map<String, Object?>>()) {
      final blob = (c['blob'] as List?)?.cast<num>();
      if (blob == null) continue;
      final menu = (c['menu']! as List).cast<num>();
      final size = MenuAttachment.blobSize(_card(c), menu[3].toDouble());
      expect(
        size.width,
        closeTo(blob[0].toDouble(), 0.4),
        reason: '${c['name']}',
      );
      expect(
        size.height,
        closeTo(blob[1].toDouble(), 0.4),
        reason: '${c['name']}',
      );
      count++;
    }
    expect(count, 17);
  });

  test('the menu stands 16 points below the lifted preview, centered on it, '
      'and starts as the blob', () {
    final growth = _json('growth');
    for (final c in (growth['cases']! as List).cast<Map<String, Object?>>()) {
      final blob = (c['blob'] as List?)?.cast<num>();
      if (blob == null) continue;
      final menu = (c['menu']! as List).cast<num>();
      final motion = _motion(_card(c), height: menu[3].toDouble());
      motion.open(0);
      motion.advance(0);
      final start = motion.menuBlob.rect;
      expect(start.center.dx, closeTo(201, 1e-9), reason: '${c['name']}');
      expect(start.center.dy, closeTo(300, 1e-9), reason: '${c['name']}');
      expect(
        start.width,
        closeTo(blob[0].toDouble(), 0.4),
        reason: '${c['name']}',
      );
      expect(start.height, closeTo(blob[1].toDouble(), 0.4));
      expect(motion.drawsSource, isFalse);
      final bounds = motion.silhouette!.path.getBounds();
      expect((bounds.topLeft - start.topLeft).distance, lessThan(1e-3));
      expect(bounds.size.width, closeTo(start.width, 1e-3));
      motion.advance(2);
      final rect = motion.menuBlob.rect;
      expect(rect.center.dx, closeTo(menu[0].toDouble(), 0.01));
      expect(rect.center.dy, closeTo(menu[1].toDouble(), 0.01));
      expect(rect.width, closeTo(menu[2].toDouble(), 0.01));
      expect(rect.height, closeTo(menu[3].toDouble(), 0.01));
      expect(motion.previewShift, Offset.zero);
      expect(motion.opensDown, isTrue);
    }
  });

  final morph = _json('morph');
  final cases = (morph['cases']! as List).cast<Map<String, Object?>>();
  for (final name in <String>['ctxd-m-1', 'ctxd-l-1']) {
    test('$name: the menu replays the device morph, open and close', () {
      final c = cases.firstWhere((Map<String, Object?> c) => c['name'] == name);
      final size = _card(c);
      final rect = (c['menuRect']! as List).cast<num>();
      final menuY = rect[1].toDouble();
      final parts = (c['menu']! as Map).cast<String, Object?>();
      final motion = _motion(size, height: rect[3].toDouble());
      // A few frames at rest before each change: the device's first frames
      // may still be at rest, and the alignment only moves our zero
      // earlier.
      const preRoll = 6;
      final open = <(double, Rect)>[
        for (var i = -preRoll; i < 0; i++) (i * _frame, motion.menuBlob.rect),
      ];
      motion.open(0);
      for (var i = 0; i <= 240; i++) {
        motion.advance(i * _frame);
        open.add((i * _frame, motion.menuBlob.rect));
      }
      expect(motion.isSettled, isTrue);
      const closeAt = 3.0;
      final close = <(double, Rect)>[
        for (var i = -preRoll; i < 0; i++) (i * _frame, motion.menuBlob.rect),
      ];
      motion.close(closeAt);
      for (var i = 0; i <= 120; i++) {
        motion.advance(closeAt + i * _frame);
        close.add((i * _frame, motion.menuBlob.rect));
      }
      final deviceOpen = <(double, double)>[
        for (final f in _frames(parts['open']))
          (f[0], (f[2] - 300) / (menuY - 300)),
      ];
      final deviceClose = <(double, double)>[
        for (final f in _frames(parts['close']))
          if (f[2] > 300 + 0.05 * (menuY - 300))
            (f[0], (menuY - f[2]) / (menuY - 300)),
      ];
      final ourOpen = <(double, double)>[
        for (final (t, r) in open) (t, (r.center.dy - 300) / (menuY - 300)),
      ];
      final ourClose = <(double, double)>[
        for (final (t, r) in close) (t, (menuY - r.center.dy) / (menuY - 300)),
      ];
      final openError = _replayError(deviceOpen, ourOpen);
      final closeError = _replayError(deviceClose, ourClose);
      final sizes = <double>[];
      final peaks = <double>[];
      for (final axis in <int>[3, 4]) {
        final extent = rect[axis - 1].toDouble();
        final blob = _frames(parts['open']).first[axis];
        final device = <(double, double)>[
          for (final f in _frames(parts['open']))
            (f[0], (f[axis] - blob) / (extent - blob)),
        ];
        final ours = <(double, double)>[
          for (final (t, r) in open)
            (t, ((axis == 3 ? r.width : r.height) - blob) / (extent - blob)),
        ];
        sizes.add(_replayError(device, ours));
        peaks.add(ours.map(((double, double) f) => f.$2).reduce(math.max));
      }
      printOnFailure(
        '$name menu replay: open $openError, close $closeError, '
        'width ${sizes[0]}, height ${sizes[1]}, peaks $peaks',
      );
      // Fractions of the travel. The close sits on the measured spring's
      // own floor for these frames (0.75 / 0.76 percent for l / m with the
      // spring released from rest at its best start).
      expect(openError, lessThan(0.005), reason: 'open');
      expect(closeError, lessThan(0.008), reason: 'close');
      expect(sizes[0], lessThan(0.008), reason: 'width');
      expect(sizes[1], lessThan(0.008), reason: 'height');
      for (final peak in peaks) {
        expect(peak, inInclusiveRange(1.01, 1.02));
      }
      expect((close.last.$2.center - _held).distance, lessThan(1e-3));
    });
  }

  test('a menu that does not fit below the preview stands above it, '
      'reversed; one that fits nowhere shifts the preview with it', () {
    final held = Rect.fromCenter(
      center: const Offset(201, 700),
      width: 120,
      height: 80,
    );
    final preview = held.inflate(9);
    final above = MenuMotion.placeAttached(
      attachment: MenuAttachment(held: held, preview: preview),
      size: const Size(250, 208),
      bounds: _screen,
    );
    expect(above.down, isFalse);
    expect(above.shift, Offset.zero);
    expect(above.rect.bottom, preview.top - 16);
    final tall = MenuMotion.placeAttached(
      attachment: MenuAttachment(held: held, preview: preview),
      size: const Size(250, 700),
      bounds: _screen,
    );
    expect(tall.down, isTrue);
    expect(tall.rect.bottom, 874 - MenuTuning.contextMargin);
    expect(tall.rect.top, preview.bottom + tall.shift.dy + 16);
    expect(tall.shift.dx, 0);
    expect(tall.shift.dy, lessThan(0));
  });

  test("a context menu's content closes into its dismissed layout as the "
      "iOS 27.2 simulator's frames show it, on UIKit's dismiss spring, and "
      "opens out of it on UIKit's present spring", () {
    // A 282 x 160 card held at its center, lifted to 308 x 175, its four
    // row menu 16 points above it (the simulator's frames, in points).
    const held = Rect.fromLTWH(60, 420, 282, 160);
    const preview = Rect.fromLTWH(47, 412.6667, 308, 175);
    final motion = MenuMotionInternal.create(
      source: MenuSource(held),
      bounds: _screen,
      tuning: MenuTuning.context,
      padding: const EdgeInsets.only(top: 62, bottom: 100),
      layout: ({required bool reversed}) =>
          MenuLayout.uniform(4, rowHeight: 42, reversed: reversed),
      attachment: const MenuAttachment(held: held, preview: preview),
    );
    void expectRect(Rect actual, Rect expected, double within, String why) {
      expect(actual.left, closeTo(expected.left, within), reason: why);
      expect(actual.top, closeTo(expected.top, within), reason: why);
      expect(actual.width, closeTo(expected.width, within), reason: why);
      expect(actual.height, closeTo(expected.height, within), reason: why);
    }

    const dismissed = Rect.fromLTWH(176, 382.4533, 50, 37.6);
    motion.open(0);
    motion.advance(0);
    expectRect(
      motion.menuRect,
      const Rect.fromLTWH(76, 208.6667, 250, 188),
      0.01,
      'frame',
    );
    expect(motion.contentOpacity, 0);
    expectRect(motion.contentRect, dismissed, 0.1, 'open, start');
    for (final t in [0.05, 0.1, 0.2, 0.3, 0.5]) {
      motion.advance(t);
      final c = _step(0.32, 0.8, t - 0.0145);
      expect(motion.contentOpacity, closeTo(c.clamp(0, 1), 1e-6), reason: '$t');
      expect(motion.contentScale, closeTo(0.2 + 0.8 * c, 1e-6), reason: '$t');
      expect(motion.contentBlur, 0, reason: '$t');
    }
    motion.advance(2);
    expectRect(motion.contentRect, motion.menuRect, 0.01, 'open');
    expect(motion.contentClip.tlRadiusX, closeTo(32, 0.01));
    motion.close(3);
    final samples = <(double, Rect)>[(motion.contentScale, motion.contentRect)];
    for (var i = 1; i <= 120; i++) {
      final dt = i / 120;
      motion.advance(3 + dt);
      final c = 1 - _step(0.35, 0.85, dt - 0.0125);
      expect(
        motion.contentOpacity,
        closeTo(c.clamp(0, 1), 1e-6),
        reason: '$dt',
      );
      expect(motion.contentScale, closeTo(0.2 + 0.8 * c, 1e-6), reason: '$dt');
      samples.add((motion.contentScale, motion.contentRect));
    }
    // The menu view's frames as it closes, by its scale; its scale dips to
    // 0.195 and it ends a fifth of its size touching the held view's top.
    for (final (scale, frame) in <(double, Rect)>[
      (0.8889, const Rect.fromLTWH(89.8822, 232.792, 222.2356, 167.1212)),
      (0.521, const Rect.fromLTWH(135.8785, 312.7274, 130.243, 97.9427)),
      (0.2974, const Rect.fromLTWH(163.8225, 361.2901, 74.3551, 55.915)),
    ]) {
      final i = samples.indexWhere(((double, Rect) s) => s.$1 <= scale);
      expect(i, greaterThan(0), reason: 'scale $scale');
      final (s0, r0) = samples[i - 1];
      final (s1, r1) = samples[i];
      final ours = Rect.lerp(r0, r1, (scale - s0) / (s1 - s0))!;
      expectRect(ours, frame, 0.1, 'scale $scale');
    }
    expect(
      samples.map(((double, Rect) s) => s.$1).reduce(math.min),
      closeTo(0.195, 0.001),
    );
    expectRect(samples.last.$2, dismissed, 0.1, 'closed');
  });

  test("a button menu's content keeps riding its shape", () {
    final motion = MenuMotion(
      source: MenuSource(const Rect.fromLTWH(151, 300, 100, 44)),
      bounds: _screen,
      itemCount: 4,
    );
    motion.open(0);
    for (final t in [0.0, 0.1, 0.3, 2.0]) {
      motion.advance(t);
      expect(motion.contentClip, motion.menuBlob.rrect, reason: '$t');
    }
  });
}
