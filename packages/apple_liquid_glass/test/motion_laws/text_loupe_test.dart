import 'dart:math' as math;
import 'dart:ui';

import 'package:apple_liquid_glass/motion/testing.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter_test/flutter_test.dart';

// The simulator's text view: an iPhone 17 window 402 wide, line 1 of 22 pt
// text at y 207 - 235, its caret 2 x 28; the loupe's frames at 60 a second.
const _window = Rect.fromLTWH(0, 0, 402, 874);

Rect _caretAt(double x, {double top = 207}) => Rect.fromLTWH(x - 1, top, 2, 28);

TextLoupeMotion _loupe() =>
    TextLoupeMotion(clock: ManualMotionClock(frameRate: 60));

void main() {
  test('the loupe opens out of the caret: alpha replays the simulator '
      "frames to 0.01, and it rises to 75 above the line's centre at "
      '115 x 85, corner 42.5, magnifying 1.25', () {
    final loupe = _loupe()
      ..open(
        0,
        caret: _caretAt(90),
        point: const Offset(90, 221),
        bounds: _window,
      );
    expect(loupe.bodyAt(0), _caretAt(90));
    expect(loupe.opacityAt(0), 0);
    expect(loupe.zoomAt(0), TextLoupeMotion.zoomOut);
    expect(loupe.radiusAt(0), 1);
    // The simulator's first frame of the loupe draws it two frames into
    // its spring.
    const alpha = [0.10, 0.19, 0.29, 0.38, 0.47, 0.55, 0.62, 0.69, 0.74, 0.79];
    for (var i = 0; i < alpha.length; i++) {
      final t = (i + 2) / 60;
      loupe.advance(t);
      expect(loupe.opacityAt(t), closeTo(alpha[i], 0.01), reason: 'frame $i');
    }
    loupe.advance(0.33 + 1 / 60);
    expect(loupe.opacityAt(0.33 + 1 / 60), closeTo(0.97, 0.01));
    loupe.advance(2);
    final body = loupe.bodyAt(2);
    expect(body.center.dx, closeTo(90, 1e-6));
    expect(body.center.dy, closeTo(221 - 75, 0.01));
    expect(body.width, closeTo(115, 0.01));
    expect(body.height, closeTo(85, 0.01));
    expect(loupe.radiusAt(2), closeTo(42.5, 0.01));
    expect(loupe.opacityAt(2), closeTo(1, 0.002));
    expect(loupe.zoomAt(2), closeTo(1.25, 0.01));
    expect(loupe.zoomCenter, const Offset(90, 221));
  });

  test('the rise settles in about 0.35 s and, its glass flexing as it '
      'rises, peaks 2.5 points past the lift, the simulator 2.4', () {
    final loupe = _loupe()
      ..open(
        0,
        caret: _caretAt(90),
        point: const Offset(90, 221),
        bounds: _window,
      );
    var peak = double.infinity;
    for (var k = 1; k <= 60; k++) {
      final t = k / 60;
      loupe.advance(t);
      final y = loupe.bodyAt(t).center.dy;
      if (y < peak) peak = y;
    }
    loupe.advance(0.35);
    expect(loupe.bodyAt(0.35).center.dy, closeTo(146, 1));
    expect(146 - peak, closeTo(2.4, 0.15));
  });

  test('at 60 frames a second the body trails a finger moving 100 points '
      'a second by about 11 points, the simulator 11, and settles within a '
      'point 0.2 s after it stops', () {
    final loupe = _loupe();
    const wide = Rect.fromLTWH(0, 0, 2000, 874);
    var x = 100.0;
    loupe.open(0, caret: _caretAt(x), point: Offset(x, 221), bounds: wide);
    var t = 0.0;
    for (var k = 1; k <= 180; k++) {
      t = k / 60;
      x += 100 / 60;
      loupe
        ..move(t, caret: _caretAt(x), point: Offset(x, 221))
        ..advance(t);
    }
    expect(x - loupe.bodyAt(t).center.dx, inInclusiveRange(9, 12));
    expect(loupe.bodyAt(t).center.dy, closeTo(146, 0.01));
    loupe.advance(t + 0.2);
    expect((x - loupe.bodyAt(t + 0.2).center.dx).abs(), lessThan(1));
    loupe.advance(t + 1);
    expect(loupe.bodyAt(t + 1).center.dx, closeTo(x, 0.1));
  });

  test('a model point within 10 of the caret opens the loupe on the caret, '
      "farther on itself; then it reads the model point's x on the caret's "
      "line, not the caret's steps from character to character; open, it "
      'magnifies about its goal, closing, about the model point', () {
    final far = _loupe()
      ..open(
        0,
        caret: _caretAt(90),
        point: const Offset(105, 230),
        bounds: _window,
      );
    expect(far.zoomCenter, const Offset(105, 221));
    final loupe = _loupe()
      ..open(
        0,
        caret: _caretAt(90),
        point: const Offset(96, 230),
        bounds: _window,
      );
    expect(loupe.zoomCenter, const Offset(90, 221));
    expect(loupe.bodyAt(0).center.dx, 90);
    loupe
      ..advance(1)
      ..move(1, caret: _caretAt(151), point: const Offset(154, 240));
    expect(
      loupe.zoomCenter,
      offsetMoreOrLessEquals(const Offset(90, 221), epsilon: 1e-6),
    );
    loupe.advance(1 + 1 / 60);
    expect(loupe.zoomCenter.dx, closeTo(90 + 0.3 * (154 - 90), 1e-6));
    loupe
      ..move(1.1, caret: _caretAt(151, top: 235), point: const Offset(160, 262))
      ..advance(3);
    expect(
      loupe.zoomCenter,
      offsetMoreOrLessEquals(const Offset(160, 249), epsilon: 1e-6),
    );
    expect(
      loupe.bodyAt(3).center,
      offsetMoreOrLessEquals(const Offset(160, 249 - 75), epsilon: 0.01),
    );
    loupe
      ..move(3, caret: _caretAt(201, top: 235), point: const Offset(203, 262))
      ..close(3);
    expect(loupe.zoomCenter, const Offset(203, 249));
  });

  test('the loupe stays 8 inside the left of its bounds and 16 inside the '
      'right, and there magnifies about the held point, as the simulator at '
      '65.5 and 328.5 of a 402 point window', () {
    final left = _loupe()
      ..open(
        0,
        caret: _caretAt(20),
        point: const Offset(20, 221),
        bounds: _window,
      );
    left.advance(2);
    expect(left.bodyAt(2).left, closeTo(8, 0.01));
    expect(left.zoomCenter, const Offset(65.5, 221));
    expect(
      left.zoomCenterShownAt(2),
      offsetMoreOrLessEquals(const Offset(65.5, 146), epsilon: 0.01),
    );
    final right = _loupe()
      ..open(
        0,
        caret: _caretAt(395),
        point: const Offset(395, 221),
        bounds: _window,
      );
    right.advance(2);
    expect(right.bodyAt(2).right, closeTo(402 - 16, 0.01));
    expect(right.zoomCenter, const Offset(328.5, 221));
  });

  test('the magnified text trails the finger as the goal does, 0.7 of the '
      "way left each sixtieth of a second, as the simulator's zoom point "
      '(6.8, 4.8, 3.3, 2.3, 1.6 short of the finger)', () {
    final loupe = _loupe()
      ..open(
        0,
        caret: _caretAt(100),
        point: const Offset(100, 221),
        bounds: _window,
      );
    loupe
      ..advance(2)
      ..move(2, caret: _caretAt(200), point: const Offset(200, 221));
    for (var k = 1; k <= 5; k++) {
      final t = 2 + k / 60;
      loupe.advance(t);
      expect(
        loupe.zoomCenterShownAt(t),
        offsetMoreOrLessEquals(
          Offset(200 - 100 * math.pow(0.7, k).toDouble(), 146),
          epsilon: 0.01,
        ),
        reason: 'step $k',
      );
    }
    expect(loupe.bodyAt(2 + 5 / 60).center.dx, lessThan(180));
  });

  test('on a 120 Hz display the goal still steps sixty times a second, and '
      'the body springs after it at every frame', () {
    final loupe = TextLoupeMotion(clock: ManualMotionClock(frameRate: 120))
      ..open(
        0,
        caret: _caretAt(100),
        point: const Offset(100, 221),
        bounds: _window,
      );
    loupe
      ..advance(2)
      ..move(2, caret: _caretAt(200), point: const Offset(200, 221))
      ..advance(2 + 1 / 120);
    expect(loupe.zoomCenter.dx, closeTo(100, 1e-9));
    loupe.advance(2 + 2 / 120);
    expect(loupe.zoomCenter.dx, closeTo(130, 1e-9));
    final stepped = loupe.bodyAt(2 + 2 / 120).center.dx;
    loupe.advance(2 + 3 / 120);
    expect(loupe.zoomCenter.dx, closeTo(130, 1e-9));
    expect(loupe.bodyAt(2 + 3 / 120).center.dx, greaterThan(stepped));
  });

  test("a fast slide flexes the body by UIKit's loupe law: on a jump from "
      '60 to 340 it stretches to 1.16 x 0.77 about 0.25 s in, squashes back '
      'to 0.81 x 1.19 at 0.5 s and rests by 1 s, as the simulator measured '
      '(1.163 x 0.767, then 0.83 x 1.18, settled by 0.9 s)', () {
    final loupe = _loupe()
      ..open(
        0,
        caret: _caretAt(60),
        point: const Offset(60, 221),
        bounds: _window,
      );
    loupe
      ..advance(2)
      ..move(2, caret: _caretAt(340), point: const Offset(340, 221));
    for (var k = 1; k <= 15; k++) {
      loupe.advance(2 + k / 60);
    }
    expect(loupe.scaleXAt(2.25), closeTo(1.163, 0.02));
    expect(loupe.scaleYAt(2.25), closeTo(0.767, 0.02));
    for (var k = 16; k <= 30; k++) {
      loupe.advance(2 + k / 60);
    }
    expect(loupe.scaleXAt(2.5), closeTo(0.83, 0.025));
    expect(loupe.scaleYAt(2.5), closeTo(1.18, 0.02));
    for (var k = 31; k <= 60; k++) {
      loupe.advance(2 + k / 60);
    }
    expect(loupe.scaleXAt(3), closeTo(1, 0.002));
    expect(loupe.scaleYAt(3), closeTo(1, 0.002));
  });

  test('under Reduce Motion the loupe opens, slides and closes the same '
      'and never flexes', () {
    final loupe = _loupe()..traits = const MotionTraits(reduceMotion: true);
    loupe.open(
      0,
      caret: _caretAt(60),
      point: const Offset(60, 221),
      bounds: _window,
    );
    loupe.move(0.5, caret: _caretAt(340), point: const Offset(340, 221));
    for (var k = 1; k <= 120; k++) {
      final t = k / 60;
      loupe.advance(t);
      expect(loupe.scaleXAt(t), 1);
      expect(loupe.scaleYAt(t), 1);
    }
    expect(
      loupe.bodyAt(2).center,
      offsetMoreOrLessEquals(const Offset(328.5, 146), epsilon: 0.01),
    );
  });

  test('released, the loupe shrinks back into the caret on 1.0 / 0.23 and '
      'is gone; the simulator began its close about 0.05 s after the lift, '
      'not ported (NEAR: width 14 at +0.14 s where it showed 38)', () {
    final loupe = _loupe()
      ..open(
        0,
        caret: _caretAt(90),
        point: const Offset(90, 221),
        bounds: _window,
      );
    loupe
      ..advance(1)
      ..move(1, caret: _caretAt(120), point: const Offset(120, 221))
      ..advance(2)
      ..close(2);
    expect(loupe.isOpen, isFalse);
    expect(loupe.isShownAt(2), isTrue);
    // Past its start the close takes the simulator's widths: 38 and
    // alpha 0.32 at +0.14 s.
    loupe.advance(2.085);
    expect(loupe.bodyAt(2.085).width, closeTo(38, 2));
    expect(loupe.opacityAt(2.085), closeTo(0.32, 0.02));
    loupe.advance(2.14);
    expect(loupe.bodyAt(2.14).width, closeTo(14, 1));
    loupe.advance(3);
    expect(
      loupe.bodyAt(3),
      rectMoreOrLessEquals(_caretAt(120), epsilon: 0.01),
    );
    expect(loupe.opacityAt(3), closeTo(0, 0.002));
    expect(loupe.zoomAt(3), closeTo(TextLoupeMotion.zoomOut, 0.01));
    loupe.settle();
    expect(loupe.isShownAt(3), isFalse);
  });

  test('a closing loupe follows the finger no more: it shrinks into the '
      'caret it closed on', () {
    final loupe = _loupe()
      ..open(
        0,
        caret: _caretAt(90),
        point: const Offset(90, 221),
        bounds: _window,
      );
    loupe
      ..advance(1)
      ..close(1)
      ..move(1, caret: _caretAt(150), point: const Offset(150, 221))
      ..advance(3);
    expect(loupe.isOpen, isFalse);
    expect(loupe.zoomCenter.dx, closeTo(90, 1e-6));
    expect(loupe.bodyAt(3), rectMoreOrLessEquals(_caretAt(90), epsilon: 0.01));
  });

  test('a caret that moves while the loupe opens leaves its opening shape '
      'where it started; it reopens from where its close is', () {
    final loupe = _loupe()
      ..open(
        0,
        caret: _caretAt(90),
        point: const Offset(90, 221),
        bounds: _window,
      );
    loupe
      ..advance(0.05)
      ..move(0.05, caret: _caretAt(150), point: const Offset(150, 221));
    final before = loupe.bodyAt(0.05);
    loupe.advance(0.05);
    expect(loupe.bodyAt(0.05), before);
    loupe
      ..advance(1)
      ..close(1)
      ..advance(1.05);
    final closing = loupe.bodyAt(1.05);
    loupe.open(
      1.05,
      caret: _caretAt(150),
      point: const Offset(150, 221),
      bounds: _window,
    );
    expect(loupe.bodyAt(1.05).center.dx, closeTo(closing.center.dx, 1e-6));
    expect(loupe.bodyAt(1.05).width, closeTo(closing.width, 1e-6));
  });

  test('a loupe that closes into a moved caret, or reopens at another '
      'caret while it closes, never jumps', () {
    final loupe = _loupe()
      ..open(
        0,
        caret: _caretAt(90),
        point: const Offset(90, 221),
        bounds: _window,
      );
    loupe
      ..advance(0.2)
      ..move(0.2, caret: _caretAt(120), point: const Offset(120, 221))
      ..advance(0.25);
    final open = loupe.bodyAt(0.25);
    loupe.close(0.25);
    expect(loupe.bodyAt(0.25), open);
    loupe.advance(0.3);
    final closing = loupe.bodyAt(0.3);
    loupe.open(
      0.3,
      caret: _caretAt(170),
      point: const Offset(170, 221),
      bounds: _window,
    );
    expect(loupe.bodyAt(0.3), closing);
    var last = closing;
    for (var t = 0.3 + 1 / 60; t < 1; t += 1 / 60) {
      loupe.advance(t);
      final body = loupe.bodyAt(t);
      expect((body.center - last.center).distance, lessThan(15));
      last = body;
    }
  });
}
