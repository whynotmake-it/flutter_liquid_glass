import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/motion_laws/menu_motion.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_anchor.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

import '../motion_laws/support/onset.dart';

const Size _screen = Size(402, 874);
const EdgeInsets _safe = EdgeInsets.only(top: 62, bottom: 34);

// The scene of the iOS 27.2 simulator runs: a 100 x 44 glass button and a
// lone bar item's 44-point capsule, each with a menu of four rows.
const Rect _button = Rect.fromLTWH(151, 300, 100, 44);
const Rect _capsule = Rect.fromLTWH(342, 62, 44, 44);

MenuMotion _buttonMenu({bool? reduceMotion}) {
  final motion = MenuMotion(
    source: MenuSource(_button),
    bounds: _screen,
    padding: _safe,
    itemCount: 4,
  );
  if (reduceMotion != null) {
    motion.traits = MotionTraits(reduceMotion: reduceMotion);
  }
  return motion;
}

MenuMotion _barMenu({required bool reduceMotion}) => MenuMotion(
  source: MenuCapsuleSource(
    capsule: _capsule,
    item: _capsule.deflate(4),
    height: _capsule.height,
    alone: true,
  ),
  bounds: _screen,
  padding: _safe,
  itemCount: 4,
)..traits = MotionTraits(reduceMotion: reduceMotion);

MenuMotion _contextMenu({required bool reduceMotion}) {
  final held = Rect.fromCenter(
    center: const Offset(201, 300),
    width: 282,
    height: 160,
  );
  final lift = GlassContextMenuInternal.previewScale(held.size);
  return MenuMotion.context(
    source: MenuSource(held),
    bounds: _screen,
    padding: _safe,
    layout: ({required bool reversed}) =>
        MenuLayout.uniform(4, rowHeight: 42, inset: 10, reversed: reversed),
    attachment: MenuAttachment(
      held: held,
      preview: Rect.fromCenter(
        center: held.center,
        width: held.width * lift,
        height: held.height * lift,
      ),
    ),
  )..traits = MotionTraits(reduceMotion: reduceMotion);
}

void _expectRect(Rect actual, Rect expected, {String? reason}) {
  expect(actual.left, closeTo(expected.left, 1e-6), reason: reason);
  expect(actual.top, closeTo(expected.top, 1e-6), reason: reason);
  expect(actual.width, closeTo(expected.width, 1e-6), reason: reason);
  expect(actual.height, closeTo(expected.height, 1e-6), reason: reason);
}

void main() {
  test('under Reduce Motion a button and its menu cross-fade in place on '
      "UIKit's presentation spring, critically damped at 0.4 s both ways", () {
    final motion = _buttonMenu(reduceMotion: true);
    motion.advance(0);
    motion.open(0);
    expect(motion.fadesInPlace, isTrue);
    expect(motion.hidesSource, isTrue);
    _expectRect(motion.menuRect, const Rect.fromLTWH(76, 300, 250, 188));
    for (final t in [0.016, 0.05, 0.1, 0.2, 0.3, 0.5]) {
      motion.advance(t);
      final p = motion.progress;
      final reason = 'open, t $t';
      expect(p, closeTo(criticalStep(0.4, t), 1e-6), reason: reason);
      _expectRect(motion.menuBlob.rect, motion.menuRect, reason: reason);
      expect(motion.menuBlob.scale, 1, reason: reason);
      _expectRect(motion.buttonBlob.rect, _button, reason: reason);
      expect(motion.glassOpacity, closeTo(p, 1e-9), reason: reason);
      expect(motion.contentOpacity, closeTo(p, 1e-9), reason: reason);
      expect(motion.buttonLookOpacity, closeTo(1 - p, 1e-9), reason: reason);
      expect(motion.contentScale, 1, reason: reason);
      expect(motion.contentBlur, 0, reason: reason);
      expect(motion.buttonLookBlur, 0, reason: reason);
      expect(motion.buttonLookStretch, 1, reason: reason);
      expect(motion.fused, isFalse, reason: reason);
      expect(motion.menuKick, 0, reason: reason);
      expect(motion.rootBody.outline, isNull, reason: reason);
    }
    motion.advance(2);
    expect(motion.progress, closeTo(1, 1e-3));
    motion.close(2);
    for (final dt in [0.016, 0.05, 0.1, 0.2, 0.3]) {
      motion.advance(2 + dt);
      final p = motion.progress;
      final reason = 'close, dt $dt';
      expect(p, closeTo(1 - criticalStep(0.4, dt), 2e-3), reason: reason);
      _expectRect(motion.menuBlob.rect, motion.menuRect, reason: reason);
      _expectRect(motion.buttonBlob.rect, _button, reason: reason);
      expect(motion.glassOpacity, closeTo(p.clamp(0, 1), 1e-9));
      expect(motion.buttonLookOpacity, closeTo(1 - p.clamp(0, 1), 1e-9));
      expect(motion.menuKick, 0, reason: reason);
      expect(motion.buttonKick, 0, reason: reason);
    }
    motion.advance(4);
    expect(motion.isPresented, isFalse);
    expect(motion.glassOpacity, closeTo(0, 1e-3));
    expect(motion.buttonLookOpacity, closeTo(1, 1e-3));
  });

  test('under Reduce Motion a menu chosen from after a finger stretched it '
      'stays faded out while its presentation waits for the stretch to '
      'settle', () {
    final motion = _buttonMenu(reduceMotion: true);
    motion.advance(0);
    motion.open(0);
    motion.advance(1);
    final menu = motion.menuRect;
    var t = 1.0;
    motion.pointerDown(t, menu.topLeft + const Offset(100, 20));
    for (var i = 0; i < 30; i++) {
      t += 1 / 120;
      motion.pointerMove(t, menu.topLeft + Offset(100 + i * 2.0, 20 + i * 5.0));
      motion.advance(t);
    }
    motion.pointerUp(t);
    motion.select(t, 3);
    var opacity = motion.glassOpacity;
    var waited = false;
    while (motion.presence != PresenceStatus.hidden && t < 6) {
      t += 1 / 120;
      motion.advance(t);
      if (!motion.isPresented) waited = true;
      final reason = 't $t';
      expect(motion.fadesInPlace, isTrue, reason: reason);
      expect(
        motion.glassOpacity,
        lessThanOrEqualTo(opacity + 1e-6),
        reason: reason,
      );
      expect(motion.rootBody.outline, isNull, reason: reason);
      _expectRect(motion.buttonBlob.rect, _button, reason: reason);
      opacity = motion.glassOpacity;
    }
    expect(waited, isTrue);
    expect(motion.presence, PresenceStatus.hidden);
    expect(opacity, closeTo(0, 1e-3));
  });

  test('without Reduce Motion the same menu grows out of its button', () {
    final motion = _buttonMenu(reduceMotion: false);
    motion.advance(0);
    motion.open(0);
    motion.advance(0.1);
    expect(motion.fadesInPlace, isFalse);
    expect(motion.menuBlob.scale, lessThan(0.95));
  });

  test('a menu given no preference takes Reduce Motion from its traits '
      'as it opens', () {
    final motion = _buttonMenu()
      ..traits = const MotionTraits(reduceMotion: true);
    motion.advance(0);
    motion.open(0);
    motion.advance(0.1);
    expect(motion.fadesInPlace, isTrue);
    _expectRect(motion.menuBlob.rect, motion.menuRect);
  });

  test("under Reduce Motion a bar item's menu stands on its capsule's edges, "
      'where without it the menu lands past them', () {
    final reduced = _barMenu(reduceMotion: true);
    reduced.advance(0);
    reduced.open(0);
    _expectRect(reduced.menuRect, const Rect.fromLTWH(136, 62, 250, 188));
    reduced.advance(0.2);
    _expectRect(reduced.buttonBlob.rect, _capsule);
    final morphing = _barMenu(reduceMotion: false);
    morphing.advance(0);
    morphing.open(0);
    expect(morphing.menuRect.right, closeTo(_capsule.right + 2, 1e-6));
  });

  test('under Reduce Motion a context menu closed before its open morph '
      'has run closes by the morph, without a jump', () {
    final reduced = _contextMenu(reduceMotion: true);
    final morphing = _contextMenu(reduceMotion: false);
    for (final motion in [reduced, morphing]) {
      motion.advance(0);
      motion.open(0);
      motion.advance(0.05);
    }
    final before = reduced.menuBlob.rect;
    final glass = reduced.glassOpacity;
    for (final motion in [reduced, morphing]) {
      motion.close(0.05);
    }
    expect(reduced.fadesInPlace, isFalse);
    expect(
      (reduced.menuBlob.rect.center - before.center).distance,
      lessThan(0.5),
    );
    expect((reduced.menuBlob.rect.width - before.width).abs(), lessThan(0.5));
    expect(reduced.glassOpacity, glass);
    for (var t = 0.05 + 1 / 60; t < 1.5; t += 1 / 60) {
      reduced.advance(t);
      morphing.advance(t);
      _expectRect(reduced.menuBlob.rect, morphing.menuBlob.rect);
      expect(reduced.glassOpacity, closeTo(morphing.glassOpacity, 1e-9));
    }
    expect(reduced.glassOpacity, lessThan(0.01));
  });

  test('under Reduce Motion a context menu keeps its open morph, leaves the '
      'held view in place, and closes fading and sliding toward its preview '
      'on a critically damped 0.35 s spring', () {
    final reduced = _contextMenu(reduceMotion: true);
    final morphing = _contextMenu(reduceMotion: false);
    for (final motion in [reduced, morphing]) {
      motion.advance(0);
      motion.open(0);
      motion.advance(0.1);
    }
    expect(reduced.hidesSource, isFalse);
    expect(morphing.hidesSource, isTrue);
    expect(reduced.fadesInPlace, isFalse);
    _expectRect(reduced.menuBlob.rect, morphing.menuBlob.rect);
    reduced.advance(2);
    final frame = reduced.menuRect;
    final toward = reduced.opensDown ? -1.0 : 1.0;
    reduced.close(2);
    expect(reduced.fadesInPlace, isTrue);
    for (final dt in [0.016, 0.05, 0.1, 0.2, 0.3]) {
      reduced.advance(2 + dt);
      final p = reduced.progress;
      final reason = 'close, dt $dt';
      expect(p, closeTo(1 - criticalStep(0.35, dt), 2e-3), reason: reason);
      final blob = reduced.menuBlob.rect;
      expect(blob.width, closeTo(frame.width, 1e-6), reason: reason);
      expect(blob.height, closeTo(frame.height, 1e-6), reason: reason);
      expect(blob.left, closeTo(frame.left, 1e-6), reason: reason);
      expect(
        blob.top - frame.top,
        closeTo(toward * 23.4 * (1 - p), 1e-6),
        reason: reason,
      );
      expect(reduced.glassOpacity, closeTo(p, 1e-9), reason: reason);
      expect(reduced.contentOpacity, closeTo(p, 1e-9), reason: reason);
      expect(reduced.contentBlur, 0, reason: reason);
    }
    reduced.advance(4);
    expect(reduced.isPresented, isFalse);
  });
}
