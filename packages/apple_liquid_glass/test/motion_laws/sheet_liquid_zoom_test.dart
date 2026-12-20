import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_fusion.dart';
import 'package:apple_liquid_glass/src/motion_laws/sheet_layout.dart';
import 'package:apple_liquid_glass/src/motion_laws/sheet_motion.dart';
import 'package:apple_liquid_glass/src/motion_laws/zoom_frame.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

/// An iPhone 17 Pro's screen, 402 x 874 points with a 62 point top and a
/// 34 point bottom safe area.
const _screen = Size(402, 874);

/// A 44 point glass button in a bottom toolbar.
const _button = Rect.fromLTWH(320, 790, 44, 44);

const _period = 1 / 120;

SheetMotion _sheet({
  Rect source = _button,
  ZoomGlass? glass = const ZoomGlass(),
  GlassSheetDetent detent = GlassSheetDetent.medium,
  List<GlassSheetDetent>? detents,
}) {
  final motion = SheetMotion.presented(
    clock: ManualMotionClock(frameRate: 120),
  );
  motion.glassSource = () => glass;
  motion.sourceMoved(0, SourceGeometry(rect: source));
  motion.layout(
    0,
    SheetLayout(
      size: _screen,
      detents: detents ?? [detent],
      selected: detent,
      padding: const EdgeInsets.only(top: 62, bottom: 34),
    ),
  );
  motion.open(0);
  return motion;
}

// Where the sheet rests, read once every motion of the zoom is at rest.
Rect _rest(SheetMotion motion) {
  motion.advance(5);
  expect(motion.liquid, isNull);
  return motion.visibleRect(_screen.height);
}

final class _Twin(final RectAnimation _animation) extends Motion {
  late final rect = own(MotionRect(Rect.zero, animation: _animation));
}

Matcher _rectNear(Rect want, [double epsilon = 1e-6]) => isA<Rect>()
    .having(
      (r) => r.left,
      'left',
      moreOrLessEquals(want.left, epsilon: epsilon),
    )
    .having((r) => r.top, 'top', moreOrLessEquals(want.top, epsilon: epsilon))
    .having(
      (r) => r.right,
      'right',
      moreOrLessEquals(want.right, epsilon: epsilon),
    )
    .having(
      (r) => r.bottom,
      'bottom',
      moreOrLessEquals(want.bottom, epsilon: epsilon),
    );

void main() {
  test('the sheet grows out of a 20.5 point drop at the center of the '
      "source's glass, which it fuses with", () {
    final motion = _sheet();
    final liquid = motion.liquid!;
    expect(
      liquid.rect,
      _rectNear(
        Rect.fromCenter(center: _button.center, width: 20.5, height: 20.5),
      ),
    );
    expect(
      liquid.drop,
      RRect.fromRectAndRadius(_button, const Radius.circular(22)),
    );
    expect(liquid.radiusFor(38), 10.25);
    expect(liquid.look, 1);
    expect(motion.zoom!.look, 0);
  });

  test("its frame opens on the passport's springs: the center on "
      '0.295 / 0.68, the size on 0.36 / 0.74', () {
    final rest = _rest(_sheet());
    final motion = _sheet();
    final twin = _Twin(LiquidZoomTuning.open);
    twin.rect.snap(
      0,
      Rect.fromCenter(center: _button.center, width: 20.5, height: 20.5),
    );
    twin.rect.retarget(0, rest);
    for (final t in [0.03, 0.1, 0.2, 0.35]) {
      motion.advance(t);
      expect(
        motion.liquid!.rect,
        _rectNear(twin.rect.valueAt(t)),
        reason: '$t',
      );
    }
  });

  test("the source's glass travels a third of the way to the sheet's "
      'center and flattens into a 12 point square inside it', () {
    final rest = _rest(_sheet());
    final motion = _sheet();
    final twin = _Twin(LiquidZoomTuning.sourceOut);
    twin.rect.snap(0, _button);
    final center = _button.center + (rest.center - _button.center) / 3;
    twin.rect.retarget(
      0,
      Rect.fromCenter(center: center, width: 12, height: 12),
    );
    for (final t in [0.03, 0.1, 0.2]) {
      motion.advance(t);
      expect(
        motion.liquid!.drop.outerRect,
        _rectNear(twin.rect.valueAt(t)),
        reason: '$t',
      );
    }
  });

  test('a source above the sheet rests its glass inside the sheet, deep '
      "enough for the sheet's glass to cover it", () {
    const top = Rect.fromLTWH(340, 70, 44, 44);
    final rest = _rest(_sheet(source: top));
    final motion = _sheet(source: top);
    var last = motion.liquid!;
    for (var t = _period; motion.liquid != null; t += _period) {
      last = motion.liquid!;
      motion.advance(t);
    }
    expect(rest.deflate(12).contains(last.drop.outerRect.topLeft), isTrue);
    expect(rest.deflate(12).contains(last.drop.outerRect.bottomRight), isTrue);
  });

  test('its corners stay a capsule while it is small, then round from 500 '
      "toward the sheet's own on 0.40 / 0.80 after 0.028 s", () {
    final motion = _sheet();
    final rounding = MotionValue<double>(0);
    rounding.retarget(
      0,
      1,
      spring: LiquidZoomTuning.openCorners,
      delay: LiquidZoomTuning.openCornersDelay,
    );
    for (final t in [0.02, 0.05, 0.1, 0.2, 0.4]) {
      motion.advance(t);
      final liquid = motion.liquid!;
      final short = math.min(liquid.rect.width, liquid.rect.height) / 2;
      final want = math.min(
        500 + (38 - 500) * rounding.valueAt(t),
        short,
      );
      expect(liquid.radiusFor(38), moreOrLessEquals(want, epsilon: 1e-9));
    }
  });

  test('the last frame of the liquid zoom is the sheet at rest with its '
      "own corners, the source's glass inside it and the fusion gone, so "
      'the sheet alone takes over without a step', () {
    final rest = _rest(_sheet());
    final motion = _sheet();
    LiquidZoom? last;
    var t = 0.0;
    while (motion.liquid != null) {
      last = motion.liquid;
      t += _period;
      motion.advance(t);
    }
    expect(t, lessThan(2));
    expect(last!.rect, _rectNear(rest, 0.5));
    expect(last.radiusFor(38), moreOrLessEquals(38, epsilon: 0.5));
    expect(last.fusion, lessThan(MenuFusion.minimumRadius));
    expect(last.look, lessThan(0.01));
    expect(rest.deflate(12).contains(last.drop.outerRect.center), isTrue);
  });

  test('dismissed, it shrinks back into the drop as the glass travels back '
      'and regains its shape, and it is gone once both rest and the fusion '
      'has fallen', () {
    final motion = _sheet();
    motion.advance(3);
    motion.dismiss(3);
    final close = motion.liquid!;
    expect(close.radiusFor(38), moreOrLessEquals(38, epsilon: 1e-6));
    motion.advance(3.1);
    expect(motion.liquid!.fusion, greaterThan(MenuFusion.minimumRadius));
    var t = 3.0;
    LiquidZoom? last;
    while (!motion.isDismissed) {
      last = motion.liquid;
      t += _period;
      motion.advance(t);
      expect(t, lessThan(6));
    }
    expect(
      last!.rect,
      _rectNear(
        Rect.fromCenter(center: _button.center, width: 20.5, height: 20.5),
        0.5,
      ),
    );
    expect(last.drop.outerRect, _rectNear(_button, 0.5));
    expect(last.look, greaterThan(0.99));
  });

  test("a close's axes wait their delays even as the source takes another "
      'size: the center 0.033 s, the glass 0.006 s and its width 0.017 s', () {
    final motion = _sheet();
    motion.advance(3);
    motion.dismiss(3);
    final start = motion.liquid!;
    motion.sourceMoved(3.002, SourceGeometry(rect: _button.inflate(2)));
    motion.advance(3.004);
    expect(motion.liquid!.drop.outerRect.center, start.drop.outerRect.center);
    motion.advance(3.03);
    final waiting = motion.liquid!;
    expect(
      waiting.rect.center.dx,
      moreOrLessEquals(start.rect.center.dx, epsilon: 1e-9),
    );
    expect(
      waiting.rect.center.dy,
      moreOrLessEquals(start.rect.center.dy, epsilon: 1e-9),
    );
    expect(waiting.rect.width, lessThan(start.rect.width));
    motion.advance(3.05);
    expect(motion.liquid!.rect.center, isNot(start.rect.center));
  });

  test('a source that moves as the sheet closes carries the closing sheet '
      'as far as it has shrunk: from its drop on, the drop stays on the '
      'source as on a still one', () {
    List<(Offset, Offset, double)> close(Offset Function(double t) moved) {
      final motion = _sheet();
      motion.advance(3);
      motion.dismiss(3);
      final frames = <(Offset, Offset, double)>[];
      var t = 3.0;
      while (!motion.isDismissed) {
        t += _period;
        final source = _button.shift(moved(t));
        motion.sourceMoved(t, SourceGeometry(rect: source));
        motion.advance(t);
        final liquid = motion.liquid!;
        frames.add((
          liquid.rect.center - source.center,
          liquid.drop.outerRect.center - source.center,
          liquid.rect.width,
        ));
        expect(t, lessThan(6));
      }
      return frames;
    }

    final still = close((_) => Offset.zero);
    for (final moved in <Offset Function(double)>[
      (t) => Offset(0, -360 * math.min(t - 3, 0.6)),
      (t) => Offset(0, 40 * math.sin(2 * math.pi * 3 * math.min(t - 3, 1))),
    ]) {
      final frames = close(moved);
      var dropped = 0;
      for (var i = 0; i < math.min(frames.length, still.length); i++) {
        final (rect, drop, width) = frames[i];
        if (width > LiquidZoomTuning.drop + 1e-6) continue;
        dropped++;
        expect(rect, offsetMoreOrLessEquals(still[i].$1, epsilon: 1e-6));
        expect(drop, offsetMoreOrLessEquals(still[i].$2, epsilon: 1e-6));
      }
      expect(dropped, greaterThan(10));
      expect(frames.last.$2.distance, lessThan(0.5));
    }
  });

  test('a sheet presented again as it closes into a source that moved goes '
      'on from where it is drawn', () {
    for (final glass in [const ZoomGlass(), null]) {
      final motion = _sheet(glass: glass);
      motion.advance(3);
      motion.dismiss(3);
      motion.advance(3.15);
      motion.sourceMoved(
        3.15,
        SourceGeometry(rect: _button.shift(const Offset(0, -60))),
      );
      motion.advance(3.2);
      final before = (motion.zoom?.rect, motion.liquid?.drop.outerRect);
      expect(before.$1, isNotNull);
      motion.present(3.2);
      expect(motion.zoom?.rect, _rectNear(before.$1!));
      if (before.$2 case final drop?) {
        expect(motion.liquid!.drop.outerRect, _rectNear(drop));
      }
    }
  });

  test('a sheet zooming back into a moving source as a card lands on it as '
      'on a still one, once it is down to its size', () {
    List<(Offset, double)> close(Offset Function(double t) moved) {
      final motion = _sheet(glass: null);
      motion.advance(3);
      motion.dismiss(3);
      final frames = <(Offset, double)>[];
      var t = 3.0;
      while (!motion.isDismissed) {
        t += _period;
        final source = _button.shift(moved(t));
        motion.sourceMoved(t, SourceGeometry(rect: source));
        motion.advance(t);
        final zoom = motion.zoom!;
        frames.add((zoom.rect.center - source.center, zoom.reach));
        expect(t, lessThan(6));
      }
      return frames;
    }

    final still = close((_) => Offset.zero);
    final frames = close(
      (t) => Offset(0, 40 * math.sin(2 * math.pi * 3 * math.min(t - 3, 1))),
    );
    var landed = 0;
    for (var i = 0; i < math.min(frames.length, still.length); i++) {
      final (rect, reach) = frames[i];
      if (reach > 0) continue;
      landed++;
      expect(rect, offsetMoreOrLessEquals(still[i].$1, epsilon: 1e-6));
    }
    expect(landed, greaterThan(5));
  });

  test('a finger that catches the liquid open in flight takes the sheet and '
      "the source's glass on from where they are; let go short of a "
      'dismissal it carries both back to rest, past it it shrinks them into '
      'the source, each without a step', () {
    for (final dismisses in [false, true]) {
      final rest = _rest(_sheet());
      final motion = _sheet();
      const caught = 0.12;
      motion.advance(caught);
      final before = motion.liquid!;
      motion.press(caught);
      motion.dragStart(caught, 600, at: before.rect.center);
      final at = motion.liquid!;
      expect(at.rect, _rectNear(before.rect));
      expect(at.drop.outerRect, _rectNear(before.drop.outerRect));
      expect(at.radiusFor(38), moreOrLessEquals(before.radiusFor(38)));
      expect(at.look, moreOrLessEquals(before.look));

      var t = caught;
      var last = at;
      void stepsLittle(LiquidZoom next, String what) {
        final moved =
            (next.drop.outerRect.center - last.drop.outerRect.center).distance;
        expect(moved, lessThan(10), reason: '$what at $t');
        expect(
          (next.drop.width - last.drop.width).abs(),
          lessThan(4),
          reason: '$what at $t',
        );
        expect(
          (next.radiusFor(38) - last.radiusFor(38)).abs(),
          lessThan(20),
          reason: '$what at $t',
        );
        expect((next.look - last.look).abs(), lessThan(0.1), reason: what);
        last = next;
      }

      final frames = dismisses ? 30 : 8;
      for (var i = 1; i <= frames; i++) {
        t += _period;
        motion.dragUpdate(t, 600 + i * 6.0);
        stepsLittle(motion.liquid!, 'drag');
      }
      t += _period;
      motion.dragEnd(t, dismisses ? 1500 : 0);
      stepsLittle(motion.liquid!, 'release');
      while (motion.liquid != null && !motion.isDismissed) {
        t += _period;
        motion.advance(t);
        final next = motion.liquid;
        if (next != null) stepsLittle(next, 'settle');
        expect(t, lessThan(caught + 4));
      }
      if (dismisses) {
        expect(motion.isDismissed, isTrue);
        expect(last.drop.outerRect, _rectNear(_button, 0.5));
      } else {
        expect(motion.isDismissed, isFalse);
        expect(last.rect, _rectNear(motion.visibleRect(_screen.height), 1));
        expect(last.rect, _rectNear(rest, 2));
        expect(rest.contains(last.drop.outerRect.center), isTrue);
      }
    }
  });

  test('a card zoom caught in flight and let go short of a dismissal lands '
      'where the sheet stands once its lift under the finger relaxes, so the '
      'sheet takes over without a step', () {
    final motion = _sheet(glass: null);
    const caught = 0.12;
    motion.advance(caught);
    motion.press(caught);
    motion.dragStart(caught, 600, at: motion.zoom!.rect.center);
    var t = caught;
    for (var i = 1; i <= 8; i++) {
      t += _period;
      motion.dragUpdate(t, 600 + i * 6.0);
    }
    t += _period;
    motion.dragEnd(t, 0);
    var last = motion.zoom!.rect;
    while (motion.zoom != null) {
      last = motion.zoom!.rect;
      t += _period;
      motion.advance(t);
      expect(t, lessThan(caught + 4));
    }
    expect(motion.isDismissed, isFalse);
    expect(last, _rectNear(motion.visibleRect(_screen.height), 1));
  });

  test('a source of no glass zooms as a card', () {
    expect(_sheet(glass: null).liquid, isNull);
    expect(_sheet(glass: null).zoom, isNotNull);
  });

  test('the glass of a sheet that docks turns to its fill as it grows, and '
      'the fill gives way to glass before the sheet lands in its source', () {
    for (final detents in const [
      [GlassSheetDetent.large],
      [GlassSheetDetent.medium, GlassSheetDetent.large],
    ]) {
      final motion = _sheet(detent: GlassSheetDetent.large, detents: detents);
      expect(motion.fill, 0);
      var t = 0.0;
      var last = 0.0;
      while (motion.liquid != null) {
        t += _period;
        motion.advance(t);
        expect(motion.fill, greaterThanOrEqualTo(last));
        expect(motion.fill - last, lessThan(0.1), reason: '$t');
        last = motion.fill;
      }
      expect(t, lessThan(2));
      expect(motion.fill, 1);

      motion.advance(3);
      t = 3;
      motion.dismiss(t);
      expect(motion.liquid, isNotNull);
      while (!motion.isDismissed) {
        if (motion.liquid!.rect.width < 60) {
          expect(motion.fill, lessThan(0.02), reason: '$t');
        }
        t += _period;
        motion.advance(t);
        expect(motion.fill, lessThanOrEqualTo(last));
        expect(last - motion.fill, lessThan(0.1), reason: '$t');
        last = motion.fill;
        expect(t, lessThan(6));
      }
      expect(motion.fill, 0);
    }
  });

  test('a docked sheet presented again, or laid out again, as it closes '
      'keeps its fill on its way: back to the fill, and on to glass', () {
    final again = _sheet(detent: GlassSheetDetent.large);
    again.advance(3);
    again.dismiss(3);
    again.advance(3.15);
    final held = again.fill;
    expect(held, inExclusiveRange(0, 1));
    again.present(3.15);
    expect(again.fill, held);
    again.advance(6);
    expect(again.fill, 1);

    final turned = _sheet(detent: GlassSheetDetent.large);
    turned.advance(3);
    turned.dismiss(3);
    turned.advance(3.1);
    turned.relayout(3.1, turned.heights, _screen.width);
    turned.advance(6);
    expect(turned.fill, 0);
  });

  test('a sheet dragged down from its large detent past its smallest one '
      'shrinks into the glass of its source, however fast the finger', () {
    const start = 80.0;
    const pull = 520.0;
    for (final seconds in [0.1, 0.4, 1.5, 3.0]) {
      final motion = _sheet(
        detent: GlassSheetDetent.large,
        detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
      );
      motion.advance(3);
      motion.press(3);
      motion.dragStart(3, start, at: const Offset(200, start));
      final frames = (seconds / _period).round();
      var t = 3.0;
      for (var i = 1; i <= frames; i++) {
        t += _period;
        motion.dragUpdate(t, start + pull * i / frames);
        if (motion.zoom != null) {
          expect(motion.liquid, isNotNull, reason: '$seconds s at $t');
        }
      }
      motion.dragEnd(t, pull / seconds);
      expect(motion.isDismissing, isTrue);
      LiquidZoom? last;
      while (!motion.isDismissed) {
        last = motion.liquid;
        expect(last, isNotNull, reason: '$seconds s at $t');
        t += _period;
        motion.advance(t);
        expect(t, lessThan(9));
      }
      expect(last!.drop.outerRect, _rectNear(_button, 0.5));
      expect(last.drop.tlRadiusX, moreOrLessEquals(22, epsilon: 0.5));
      expect(motion.fill, 0);
    }
  });
}
