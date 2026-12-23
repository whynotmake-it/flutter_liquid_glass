---
name: apple-liquid-glass-motion
description: >-
  Use when something should move, spring, follow a finger, drag, fling, morph,
  fly between places or react to a press in a Flutter app that has
  apple_liquid_glass in its pubspec.yaml, in place of AnimationController,
  AnimatedContainer, GestureDetector drags or Hero. Also for overlays of your
  own, haptics, Reduce Motion, an animation that jumps, restarts or drops its
  speed, and tests of motion frame by frame. Covers MotionValue, withSpring,
  Spring, MotionTransition, InputRegion, DragInteraction, Motion,
  Presentation, Matched and ManualMotionClock.
---

# Motion

The package has its own motion libraries, which its widgets are built on. They
are newer than what you were trained on. Look names up in the installed docs
before you write them, in the app's root (the first run takes up to half a
minute, later ones a second):

```sh
dart run apple_liquid_glass:docs show motion/values
dart run apple_liquid_glass:docs api MotionTransition Spring
dart run apple_liquid_glass:docs search "follow a finger and snap"
```

| To | Read |
| --- | --- |
| animate a value, pick a spring | `motion/values`, `motion/springs` |
| move, fade or scale a widget | `motion/transitions` |
| animate a layout, a list, a widget that changes places | `motion/layout`, `motion/matched` |
| take presses, drags, holds, keys | `motion/gestures`, `motion/input`, `motion/keyboard` |
| project a fling, resist past an end, snap | `motion/follow` |
| build a whole control, step by step | `motion/own-control` |
| show an overlay on a motion of your own | `motion/presentations`, `motion/motions` |
| roll digits, swap text or symbols | `motion/text-and-symbols` |
| use the exact motion of a switch, sheet or menu | `motion/laws` |
| test it | `testing/motion` |

The main import has the part most apps need. `InputRegion`, the interactions,
`Motion` and `Presentation` come from `package:apple_liquid_glass/motion.dart`,
the test clock from `package:apple_liquid_glass/motion/testing.dart`.

## How it works

- A value that moves is a `MotionValue<T>`. Setting its `target` jumps, which is
  right while a finger drives it. Setting it inside `withSpring(spring, () =>
  ...)` animates.
- A value sent elsewhere in flight goes on from where it is, at the speed it
  has. So never set it back to a start value, stop it first or wait for the
  last animation. A plain `TimingCurve` does lose the speed.
- On release, give the finger's speed to the value (`value.velocity =
  details.velocity`) before you spring it. Without it the motion stalls at the
  moment of letting go.
- Draw a moving value with `MotionTransition`, which moves, scales, turns and
  fades one layer without a build, or with `MotionDriven`. A `setState` in
  every frame builds the page each time.
- For Reduce Motion give the spring its calm version, `Spring(reduced: ...)`.
  The value picks it by itself.
- Several values that belong together are one `Motion` subclass, which registers
  its parts with `own` and shows them through `select`.
- Glass that moves is `GlassSurface.live(frame: ...)`. Glass that merges, splits
  or turns into other glass is a `GlassContainer` of `GlassIsland`s.

## What keeps a phone drawing

- An animation that never ends goes under `VisibleTickerMode`, above the widget
  whose state holds its controller. Otherwise it runs on in a list row that has
  scrolled away, and every step draws the whole app.
- A painter that repaints by itself (`repaint: value`) goes under a
  `RepaintBoundary`. Otherwise the page repaints with it, and all glass over the
  page is drawn again.
- A value steps only while something listens to it. In a test, listen to it or
  pump the widget that shows it before you settle.

## Examples

A value that springs, and turns around when tapped in flight:

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class Grow extends StatefulWidget {
  const Grow({super.key});

  @override
  State<Grow> createState() => _GrowState();
}

class _GrowState extends State<Grow> {
  static const _spring = Spring(
    duration: 0.5,
    bounce: 0.3,
    reduced: Spring(duration: 0.3),
  );

  final _scale = MotionValue<double>(1);

  void _toggle() =>
      withSpring(_spring, () => _scale.target = _scale.target == 1 ? 1.5 : 1);

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: _toggle,
    child: MotionTransition(
      scale: _scale,
      child: const SizedBox.square(
        dimension: 80,
        child: ColoredBox(color: Color(0xFF007AFF)),
      ),
    ),
  );
}
```

A puck that follows the finger and springs home at the speed it was let go
with:

```dart
import 'package:apple_liquid_glass/motion.dart';

class Puck extends StatefulWidget {
  const Puck({super.key});

  @override
  State<Puck> createState() => _PuckState();
}

class _PuckState extends State<Puck> {
  final _offset = MotionValue(Offset.zero);

  late final _drag = DragInteraction(
    onUpdate: (details) => _offset.target = details.translation,
    onEnd: (details) {
      _offset.velocity = details.velocity;
      withSpring(Spring.bouncy, () => _offset.target = Offset.zero);
    },
  );

  @override
  Widget build(BuildContext context) => InputRegion(
    interactions: [_drag],
    child: MotionTransition(
      offset: _offset,
      child: const SizedBox.square(
        dimension: 64,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Color(0xFFFF9500),
            shape: BoxShape.circle,
          ),
        ),
      ),
    ),
  );
}
```

A test on a clock that moves only when told to:

```dart
import 'package:flutter_test/flutter_test.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion/testing.dart';

void main() {
  test('the width springs to 200', () {
    final clock = ManualMotionClock();
    final width = MotionValue<double>(100, clock: clock);
    withSpring(Spring.snappy, () => width.target = 200);

    clock.advanceTo(0.1);
    expect(width.value, greaterThan(100));

    clock.advanceTo(2);
    expect(width.value, closeTo(200, 1));
  });
}
```
