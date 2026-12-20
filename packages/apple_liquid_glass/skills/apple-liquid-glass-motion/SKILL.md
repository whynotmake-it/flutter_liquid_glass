---
name: apple-liquid-glass-motion
description: >-
  Use when animating anything in an app on apple_liquid_glass, or writing
  motion of its own on the package's motion libraries (MotionValue,
  withSpring, Spring, MotionTransition, InputRegion, DragInteraction,
  Motion, Presentation, Matched, ManualMotionClock), or when testing motion
  frame by frame.
---

# Motion

The main import exports the part of the package's motion libraries that an app
needs. Import `package:apple_liquid_glass/motion.dart` for all of them, and
`motion/testing.dart` in tests.

## Rules

- A value that moves is a `MotionValue<T>`. To animate it, change it inside
  `withSpring(spring, () => value.target = ...)`, or inside `withAnimation`
  with any `MotionAnimation`. Setting `target` outside them jumps. Set it that
  way while a finger drives the value.
- An interrupted spring continues from where it is, at the speed it has. A
  plain `TimingCurve` drops the speed. Never restart an animation from its
  start value or reset its velocity.
- On release, hand the finger's velocity to the value
  (`value.velocity = details.velocity`) before you spring it home.
- Draw moving values with `MotionTransition` (offset, scale, rotation and
  opacity on one composited layer) or with `MotionDriven`. Don't call
  `setState` every frame.
- `MotionValue<double>.asAnimation` hands a value to Flutter's transitions,
  such as `FadeTransition`.
- `Spring(duration:, bounce:)` takes SwiftUI's terms and
  `Spring.response(response, dampingRatio:)` takes UIKit's. `Spring.snappy`
  and `Spring.interactive` are two of the presets. `TimingCurve` gives UIKit's
  curves.
- Give a motion its Reduce Motion alternative with `Spring(reduced: ...)`.
  - A `MotionValue` on its own reads the platform's setting.
  - A `Motion` in a `MotionScope` reads the nearest `MotionTraitsOverride`
    instead. A subtree or a test turns Reduce Motion on that way.
  - In a build, read it with `MotionTraitsOverride.of(context).reduceMotion`.
- Gestures are interactions in an `InputRegion`: `PressInteraction`,
  `TapInteraction`, `LongPressInteraction`, `DragInteraction` and
  `FollowInteraction`. They run side by side, or combined with `exclusively`
  and `sequenced`. Keyboard and accessibility commands arrive on the same path
  as touches.
- A motion of several values is a `Motion` subclass that registers its parts
  with `own` (`Presence`, `MotionRect`, `MotionValue` and others). It exposes
  reads through `select`. Each read is a `MotionSelection` for
  `MotionTransition` or for `GlassSurface.live(frame: ...)`.
- A custom overlay is a `Presentation` of a `Motion` that mixes in
  `Presented`. Show it with `showPresentation` on a `PresentationRoute`, a
  `PresentationPageRoute` or a `PresentationPortal`. Each of them handles
  focus, Escape, Back and screen readers.
- A widget that flies to its new place when the tree moves it is `Matched`,
  with an `id` in a `MotionNamespace` (SwiftUI's `matchedGeometryEffect`).
  Glass that merges and splits is `GlassContainer` and `GlassIsland`.
- Every value runs on one `MotionClock`. In tests, drive it by hand with
  `ManualMotionClock` (`motion/testing.dart`). In widget tests, use
  `settleMotion` and `runMotionClock` from `apple_liquid_glass_test`.
- An animation that never ends, such as a pulse or a `MotionLoop`, goes under
  `VisibleTickerMode(child: ...)`, above the widget whose state holds its
  controller or its `MotionScope`. Without it the animation runs on in a row
  the list keeps past its edge, and each step draws the whole app again.
  `GlassActivityIndicator` and `GlassSliverRefreshControl` hold one already.
- A painter that repaints on its own (`repaint: value`) goes under a
  `RepaintBoundary`, or it repaints the page around it and glass over the page
  reads all of it again. `MotionTransition` and `VisibleTickerMode` are layers
  of their own.
- The clock steps a value only while something listens to it. A value nobody
  listens to is worked out when it is read, and `settleMotion` pumps nothing
  for it.

## Examples

A value that springs and turns around mid-flight, on the main import:

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class Grow extends StatefulWidget {
  const Grow({super.key});

  @override
  State<Grow> createState() => _GrowState();
}

class _GrowState extends State<Grow> {
  final _scale = MotionValue<double>(1);

  void _toggle() => withSpring(
    Spring.bouncy,
    () => _scale.target = _scale.target == 1 ? 1.5 : 1,
  );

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

A puck that follows the finger and springs home with its velocity.
`InputRegion` and the interactions come from `motion.dart`:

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

A spring with a calmer alternative under Reduce Motion:

```dart
const settle = Spring(
  duration: 0.5,
  bounce: 0.3,
  reduced: Spring(duration: 0.3),
);

void moveTo(MotionValue<double> x, double to) =>
    withSpring(settle, () => x.target = to);
```

A custom presentation:

```dart
import 'package:apple_liquid_glass/motion.dart';

final class CardMotion extends Motion with Presented {
  CardMotion({super.clock});

  late final Presence _shown = own(Presence(openAnimation: Spring.snappy));

  late final MotionSelection<double> opacity = select((m) => m._shown.opacity);

  late final MotionSelection<double> scale = select(
    (m) => 0.9 + 0.1 * m._shown.progress,
  );

  @override
  PresenceStatus get presence => _shown.status;

  @override
  void open(double t) => _shown.open(t);

  @override
  bool leave(double t) {
    _shown.leave(t);
    return true;
  }
}

Future<void> showCard(BuildContext context) => showPresentation(
  context,
  PresentationRoute(
    presentation: Presentation<void, CardMotion>(
      motion: (environment) => CardMotion(clock: environment.clock),
      dim: (motion) => 0.3 * motion.opacity.value,
      semanticsLabel: 'Card',
      builder: (context, motion) => Center(
        child: MotionTransition(
          opacity: motion.opacity,
          scale: motion.scale,
          child: GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: const SizedBox(
              width: 240,
              height: 160,
              child: ColoredBox(color: Color(0xFFFFFFFF)),
            ),
          ),
        ),
      ),
    ),
  ),
);
```

A unit test on a clock that moves only when told to:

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
