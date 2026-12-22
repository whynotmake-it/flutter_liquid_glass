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

/// A context menu motion for a [size] view held at [at], with a menu of
/// four rows [height] points tall in all.
MenuMotion _motion(Size size, {double height = 208, Offset at = _held}) {
  final held = Rect.fromCenter(
    center: at,
    width: size.width,
    height: size.height,
  );
  final preview = MenuAttachment.fitPreview(
    preferred: size * GlassContextMenuInternal.previewScale(size),
    bounds: _screen,
  );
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
        center: at,
        width: preview.width,
        height: preview.height,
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

Map<String, Object?> _simulator(String name) => (jsonDecode(
  Fixtures.read('test/fixtures/ios27/context_menu/$name.json'),
) as Map).cast<String, Object?>();

List<Map<String, Object?>> _cases(Map<String, Object?> json) =>
    (json['cases']! as List).cast<Map<String, Object?>>();

List<double> _numbers(Object? raw) => [
  for (final value in raw! as List) (value! as num).toDouble(),
];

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

  test('the menu starts at 0.4 of the held view, no wider than its own '
      'shorter side, on every recorded size', () {
    final growth = _json('growth');
    var count = 0;
    for (final c in (growth['cases']! as List).cast<Map<String, Object?>>()) {
      final blob = (c['blob'] as List?)?.cast<num>();
      if (blob == null) continue;
      final menu = (c['menu']! as List).cast<num>();
      final size =
          MenuAttachment.originSize(
            _card(c),
            Size(menu[2].toDouble(), menu[3].toDouble()),
          ) *
          MenuAttachment.originScale;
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
      'and starts out of the held view', () {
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

  for (final c in _cases(_simulator('morph'))) {
    test('${c['name']}: the shape and its content follow the simulator at '
        'every progress', () {
      final [x, y, width, height] = _numbers(c['held']);
      final menu = _numbers(c['menu']);
      final frames = _frames(c['frames']);
      final motion = _motion(
        Size(width, height),
        height: menu[3],
        at: Offset(x, y),
      );
      motion.open(0);
      motion.advance(3);
      expect(motion.menuRect.center.dx, closeTo(menu[0], 0.4));
      expect(motion.menuRect.center.dy, closeTo(menu[1], 0.4));
      final drift = motion.menuRect.center - Offset(menu[0], menu[1]);
      motion.close(3);
      var next = frames.length - 1;
      var last = motion.progress;
      var before = motion.menuBlob.rect;
      for (var t = 3.0; next >= 0 && t < 4; t += 0.0005) {
        motion.advance(t);
        final p = motion.progress;
        final rect = motion.menuBlob.rect;
        for (; next >= 0 && frames[next][0] >= p; next--) {
          final [at, x, y, w, h] = frames[next];
          final ours = p == last
              ? rect
              : Rect.lerp(before, rect, (last - at) / (last - p))!;
          expect(ours.width, closeTo(w, 0.05), reason: 'width at $at');
          expect(ours.height, closeTo(h, 0.05), reason: 'height at $at');
          expect(ours.center.dx, closeTo(x + drift.dx * at, 0.05));
          expect(ours.center.dy, closeTo(y + drift.dy * at, 0.05));
          final content = motion.contentRect;
          final fill = math.max(rect.width / 250, rect.height / menu[3]);
          expect(content.topLeft, rect.topLeft, reason: 'content at $at');
          expect(content.width, closeTo(250 * fill, 1e-6));
          expect(content.height, closeTo(menu[3] * fill, 1e-6));
          expect(motion.contentScale, closeTo(fill, 1e-9));
        }
        last = p;
        before = rect;
      }
      expect(next, -1, reason: 'every frame is met');
    });
  }

  test('the glass and the rows leave before the shape is back in the held '
      'view, and come the same way', () {
    final motion = _motion(const Size(120, 80));
    motion.open(0);
    void expectPresence(double t) {
      final p = motion.progress.clamp(0.0, 1.0);
      expect(motion.glassOpacity, closeTo(p * p * p, 1e-9), reason: '$t');
      expect(motion.contentOpacity, closeTo(p * p, 1e-9), reason: '$t');
      expect(
        motion.contentBlur / motion.contentScale,
        closeTo(4 * math.max(0, 1 - motion.progress), 1e-9),
        reason: '$t',
      );
    }

    for (var t = 0.0; t < 2; t += _frame) {
      motion.advance(t);
      expectPresence(t);
    }
    expect(motion.glassOpacity, closeTo(1, 1e-3));
    motion.close(2);
    expect(motion.isClosing, isTrue);
    final held = motion.source.shape;
    var inside = 0;
    for (var t = 2.0; t < 3 && motion.isPresented; t += _frame) {
      motion.advance(t);
      expectPresence(t);
      if (!held.contains(motion.menuBlob.rect.bottomCenter)) continue;
      inside++;
      expect(motion.glassOpacity, lessThan(0.03), reason: '$t');
    }
    expect(inside, greaterThan(5));
  });

  test('the finger that holds the menu open leaves it still and unlit', () {
    final motion = _motion(const Size(120, 80));
    motion.holdOpen(0, _held);
    motion.advance(2);
    final still = motion.menuBlob.rect;
    void expectStill() {
      final rect = motion.menuBlob.rect;
      expect((rect.topLeft - still.topLeft).distance, lessThan(1e-9));
      expect((rect.bottomRight - still.bottomRight).distance, lessThan(1e-9));
      expect(motion.contentStretch, const Offset(1, 1));
      expect(motion.touchGlow, isNull);
    }

    for (var i = 0; i < 240; i++) {
      final t = 2 + i * _frame;
      final angle = i * math.pi / 30;
      motion.pointerMove(
        t,
        _held + Offset(40 * math.cos(angle), 60 * math.sin(angle)),
      );
      expectStill();
    }
    motion.pointerMove(4, motion.menuRect.center);
    motion.advance(4.3);
    expectStill();
    expect(motion.isOpen, isTrue);
  });

  for (final c in _cases(_simulator('preview_drag'))) {
    test('${c['name']}: the preview follows the finger as the simulator '
        'shows', () {
      final [homeX, homeY] = _numbers(c['home']);
      final finger = _frames(c['finger']);
      final device = _frames(c['preview']);
      final motion = _motion(const Size(120, 80), height: 146);
      final ours = <(double, Offset)>[];
      var next = 1;
      if (finger.last[0] > 2) {
        motion.holdOpen(0.8, _held);
      } else {
        motion.open(-2);
        motion.advance(-0.1);
        motion.pointerDown(0, _held);
      }
      for (var i = 0; i < 6.5 / _frame; i++) {
        final t = i * _frame;
        for (; next < finger.length && finger[next][0] <= t; next++) {
          final [at, x, y, phase] = finger[next];
          if (at < motion.now) continue;
          if (phase == 3) {
            motion.pointerUp(at);
          } else {
            motion.pointerMove(at, Offset(x, y));
          }
        }
        if (t >= motion.now) motion.advance(t);
        ours.add((t, motion.previewPull));
      }
      // The recorder sees a touch about two frames before the screen shows
      // what it did.
      var best = double.infinity;
      for (var lag = 0; lag <= 5; lag++) {
        var squares = 0.0;
        for (final [t, x, y] in device) {
          final i = ((t / _frame).round() - lag).clamp(0, ours.length - 1);
          squares +=
              (ours[i].$2 - Offset(x - homeX, y - homeY)).distanceSquared;
        }
        best = math.min(best, math.sqrt(squares / device.length));
      }
      expect(best, lessThan(0.4));
      expect(ours.last.$2.distance, lessThan(0.01));
    });
  }

  test('a finger pulls the preview away from the menu, never toward it, and '
      'a closing menu takes the pull down with it', () {
    for (final (at, away) in [
      (_held, const Offset(0, -1)),
      (const Offset(201, 700), const Offset(0, 1)),
    ]) {
      final motion = _motion(const Size(120, 80), at: at);
      motion.holdOpen(0, at);
      motion.advance(1);
      expect(motion.opensDown, away.dy < 0);
      motion.pointerMove(1, at - away * 20);
      motion.pointerMove(1.1, at - away * 90);
      motion.advance(2);
      expect(motion.previewPull, Offset.zero);
      motion.pointerMove(2, at + away * 90);
      motion.advance(3);
      expect(motion.previewPull.dx, 0);
      expect(motion.previewPull.dy * away.dy, inInclusiveRange(4, 12));
      expect(motion.onPreview(at), isTrue);
      motion.close(3);
      expect(motion.onPreview(at), isFalse);
      var pull = motion.previewPull.distance;
      for (var t = 3.0; t < 4; t += _frame) {
        motion.advance(t);
        expect(motion.previewPull.distance, lessThanOrEqualTo(pull + 0.01));
        pull = motion.previewPull.distance;
      }
      expect(pull, lessThan(1e-9));
      expect(motion.isPresented, isFalse);
    }
  });
}
