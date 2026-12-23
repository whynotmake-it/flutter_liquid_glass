---
title: Build a control
---

# Build a control

A volume knob from nothing, one step at a time, with a finger, a spring, keys, screen readers, haptics and a test.

*Recording: A glass knob with a ring of ticks around it. A finger turns it right, the ticks light up behind the pointer and the number below climbs. On release it settles on a step. A second drag turns it back.*

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/own_control/face.dart';

class const VolumeKnob({
  /// From 0 to 10.
  required final int value,
  required final ValueChanged<int> onChanged,
  super.key,
}) extends StatefulWidget {
  @override
  State<VolumeKnob> createState() => _VolumeKnobState();
}

class _VolumeKnobState()
    extends State<VolumeKnob>
    with ControlledValue<VolumeKnob> {
  late final _motion = KnobMotion(widget.value);
  late final _interactions = <Interaction>[
    KnobInteraction(
      knob: _motion,
      onStep: (step) => notifyChanged(() => widget.onChanged(step)),
    ),
  ];
  late final _volume = _motion.select((knob) => knob.shown);
  late final _scale = _motion.select((knob) => 1 + 0.06 * knob.pressed);
  late final _range = _motion.select(
    (knob) => AdjustRange.of(knob.step.toDouble(), min: 0, max: 10),
  );

  @override
  MotionClock get valueClock => _motion.clock;

  @override
  late final ValueListenable<bool> userDriving = _motion.select(
    (knob) => knob.isHeld,
  );

  @override
  void syncFromWidget() {
    if (_motion.step == widget.value) return;
    _motion.turnTo(_motion.clock.now, widget.value);
  }

  @override
  Widget buildControl(BuildContext context) => MotionScope(
    motion: _motion,
    child: InputRegion(
      interactions: _interactions,
      feedback: (event) => event is StepEvent ? MotionHaptic.selection : null,
      adjustRange: _range,
      semantics: SemanticsProperties(
        label: 'Volume',
        slider: true,
        value: '${widget.value}',
        increasedValue: '${math.min(widget.value + 1, KnobMotion.steps)}',
        decreasedValue: '${math.max(widget.value - 1, 0)}',
      ),
      child: KnobFace(volume: _volume, scale: _scale),
    ),
  );
}

final class KnobMotion(final int _start) extends Motion {
  static const steps = 10;
  static const _band = RubberBand(0, 10, dimension: 1.6);

  late final _turn = own(MotionValue<double>(_start.toDouble()));
  late final _press = own(MotionValue<double>(0));
  var _raw = 0.0;
  var _finger = 0.0;
  bool isHeld = false;

  double get shown => _turn.valueAt(now);
  double get pressed => _press.valueAt(now);

  /// The step it shows under a finger, and where it is heading otherwise.
  int get step => _turn.target.round().clamp(0, steps);

  void grab(double t, Offset arm) {
    advance(t);
    isHeld = true;
    _finger = arm.direction;
    _raw = _band.invert(_turn.valueAt(t));
    _turn.snap(t, _turn.valueAt(t));
    _press.retarget(t, 1, spring: Spring.snappy);
  }

  void follow(double t, Offset arm) {
    advance(t);
    _raw += steps * _wrapped(arm.direction - _finger) / KnobFace.sweep;
    _finger = arm.direction;
    _turn.snap(t, _band.apply(_raw));
  }

  void release(double t, double speed) {
    advance(t);
    isHeld = false;
    final lands = Projection.fast.landing(_turn.valueAt(t), speed);
    _turn
      ..setVelocity(t, speed)
      ..retarget(t, _stepAt(lands), spring: Spring.bouncy);
    _press.retarget(t, 0, spring: Spring.smooth);
  }

  void turnTo(double t, int step) {
    advance(t);
    _turn.retarget(t, _stepAt(step.toDouble()), spring: Spring.snappy);
  }

  static double _stepAt(double volume) =>
      volume.roundToDouble().clamp(0, steps.toDouble());

  static double _wrapped(double angle) =>
      (angle + math.pi) % (2 * math.pi) - math.pi;
}

final class const StepEvent({required super.time, required super.source})
    extends InteractionEvent {}

final class KnobInteraction({
  required final KnobMotion knob,
  required final ValueChanged<int> onStep,
}) extends Interaction {
  this : super(role: InteractionRole.control);

  var _center = Offset.zero;
  var _arm = Offset.zero;

  @override
  Set<InputKind> get takes => const {InputKind.pointer, InputKind.adjustment};

  @override
  InteractionUpdate handle(InteractionInput input) {
    final before = knob.step;
    var verdict = InteractionVerdict.none;
    switch (input) {
      case PointerDownInput() when accepts(input):
        _center = input.regionSize.center(Offset.zero);
        _arm = input.position - _center;
        knob.grab(input.time, _arm);
        verdict = InteractionVerdict.claimed;
      case PointerMoveInput():
        _arm = input.position - _center;
        knob.follow(input.time, _arm);
      case PointerUpInput():
        knob.release(input.time, _speed(input.velocity));
      case PointerCancelInput():
        knob.release(input.time, 0);
      case AdjustInput(:final command):
        knob.turnTo(input.time, switch (command) {
          ValueCommand.increase => before + 1,
          ValueCommand.decrease => before - 1,
          ValueCommand.increaseLarge => before + 3,
          ValueCommand.decreaseLarge => before - 3,
          ValueCommand.toMinimum => 0,
          ValueCommand.toMaximum => KnobMotion.steps,
        });
      default:
    }
    if (knob.step == before) return InteractionUpdate(verdict: verdict);
    onStep(knob.step);
    return InteractionUpdate(
      verdict: verdict,
      events: [StepEvent(time: input.time, source: input.source)],
    );
  }

  double _speed(Offset velocity) {
    final around = _arm.dx * velocity.dy - _arm.dy * velocity.dx;
    return KnobMotion.steps *
        around /
        math.max(_arm.distanceSquared, 400) /
        KnobFace.sweep;
  }
}

class const Player({super.key}) extends StatefulWidget {
  @override
  State<Player> createState() => _PlayerState();
}

class _PlayerState() extends State<Player> {
  var _volume = 3;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.bottomCenter,
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: VolumeKnob(
          value: _volume,
          onChanged: (volume) => setState(() => _volume = volume),
        ),
      ),
      Text(
        '$_volume',
        style: const TextStyle(
          color: Color(0xFFFFFFFF),
          fontSize: 28,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  );
}
```

`KnobFace` is in a file beside this one.

The knob above is no part of the library. It is about 250 lines, its look included, made of the pieces the
library's own controls are made of. This page starts with a small one, and then writes the one above in
seven steps.

## The short version

One value, one drag and one spring already make a knob. It needs nothing but the motion library, so it
works in an app without a `GlassScope`. A finger that goes sideways turns it, and it settles on a step:

```dart
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';

class const SmallKnob({super.key}) extends StatefulWidget {
  @override
  State<SmallKnob> createState() => _SmallKnobState();
}

class _SmallKnobState() extends State<SmallKnob> {
  final _volume = MotionValue<double>(3);
  late final _angle = MotionSelection(() => (_volume.value - 5) * 0.47);
  var _start = 0.0;

  late final _interactions = [
    DragInteraction(
      axis: Axis.horizontal,
      onStart: (_) => _start = _volume.value,
      onUpdate: (details) => _volume.target =
          (_start + details.translation.dx / 20).clamp(0, 10),
      onEnd: (details) {
        _volume.velocity = details.velocity.dx / 20;
        _settle();
      },
      onCancel: (_) => _settle(),
    ),
  ];

  void _settle() => withSpring(
    Spring.snappy,
    () => _volume.target = _volume.value.roundToDouble(),
  );

  @override
  Widget build(BuildContext context) => InputRegion(
    interactions: _interactions,
    child: MotionTransition(
      rotation: _angle,
      child: Container(
        width: 120,
        height: 120,
        padding: const EdgeInsets.all(12),
        alignment: Alignment.topCenter,
        decoration: const BoxDecoration(
          color: Color(0xFF3A3A3C),
          shape: BoxShape.circle,
        ),
        child: Container(width: 5, height: 19, color: const Color(0xFFFFFFFF)),
      ),
    ),
  );
}
```

The volume runs from 0 to 10, 20 points of travel to a step. Outside of `withSpring` a new target applies at
once, so the knob follows the finger. Inside it the value travels there, at the speed the finger had.

This version stops being enough when

- the finger should turn the knob around its center: a `DragInteraction` reports how far a finger went, not
  where it is;
- the knob should answer at contact: the drag starts after 10 points;
- the ends should give way under the finger;
- keys and screen readers should turn it too: a drag hears pointers alone;
- the app has to hear of a new value, and may refuse it.

The knob of the next seven steps does all of this.

## Before you start

You need the [idea of a motion value](motion/values) and an app with a
[`GlassScope`](guide/scope) at its root. The first four steps each leave a knob that runs, and the two after
them add a few lines to it. The code of a step replaces the class of the same name from the step before. Keep
it all in one file that starts with these imports:

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart' show SemanticsProperties;
import 'package:flutter/widgets.dart';
```

## 1. Draw it

Start with the look, and let it take what moves as listenables. A `MotionTransition` scales the glass
without building anything, and the two painters repaint when the volume changes.

*Recording: The knob standing still at six: a clear glass disc with a white pointer, inside a ring of forty one ticks, the first twenty five bright.*

```dart
import 'dart:math' as math;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The knob's look: [volume] runs from 0 to 10, [scale] from its press.
class const KnobFace({
  required final ValueListenable<double> volume,
  required final ValueListenable<double> scale,
  super.key,
}) extends StatelessWidget {
  static const sweep = 1.5 * math.pi;

  static Offset armOf(double volume) =>
      Offset.fromDirection((volume / 10 - 0.5) * sweep - math.pi / 2);

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _Ticks(volume),
    child: SizedBox.square(
      dimension: 180,
      child: Center(
        child: MotionTransition(
          scale: scale,
          child: GlassSurface(
            glass: const Glass.clear(),
            child: CustomPaint(
              painter: _Pointer(volume),
              child: const SizedBox.square(dimension: 120),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Pointer(final ValueListenable<double> volume) extends CustomPainter {
  this : super(repaint: volume);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final arm = KnobFace.armOf(volume.value);
    canvas.drawLine(
      center + arm * 29,
      center + arm * 48,
      Paint()
        ..color = const Color(0xFFFFFFFF)
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_Pointer oldDelegate) => oldDelegate.volume != volume;
}

class _Ticks(final ValueListenable<double> volume) extends CustomPainter {
  this : super(repaint: volume);

  static const _count = 41;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    for (var i = 0; i < _count; i++) {
      final at = 10 * i / (_count - 1);
      final arm = KnobFace.armOf(at);
      final lit = at <= volume.value + 0.01;
      canvas.drawLine(
        center + arm * (i % 4 == 0 ? 74 : 78),
        center + arm * 88,
        Paint()
          ..color = Color(lit ? 0xFFFFFFFF : 0x59FFFFFF)
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_Ticks oldDelegate) => oldDelegate.volume != volume;
}
```

Two choices here pay off later. The face knows no finger, so a test or a preview can show it at any
volume. The pointer turns and the glass doesn't, so its highlight stays where the light is.

For a plain face, put a `DecoratedBox` in place of the `GlassSurface`. It is the only glass on this page, so
the knob then needs no `GlassScope` and no `apple_liquid_glass.dart`.

## 2. Let a finger turn it

The one `State` of the short version splits into two classes here, with one question each. The motion knows
where the knob is:

*Recording: The knob follows a finger that goes across its top, and stops dead where the finger lets go. A second drag turns it back.*

```dart
final class KnobMotion() extends Motion {
  late final _turn = own(MotionValue<double>(3));
  late final _press = own(MotionValue<double>(0));
  var _finger = 0.0;

  double get shown => _turn.valueAt(now);
  double get pressed => _press.valueAt(now);

  void grab(double t, Offset arm) {
    advance(t);
    _finger = arm.direction;
    _press.retarget(t, 1, spring: Spring.snappy);
  }

  void follow(double t, Offset arm) {
    advance(t);
    final turned = 10 * _wrapped(arm.direction - _finger) / KnobFace.sweep;
    _finger = arm.direction;
    _turn.snap(t, (_turn.valueAt(t) + turned).clamp(0, 10));
  }

  void release(double t) {
    advance(t);
    _press.retarget(t, 0, spring: Spring.smooth);
  }

  static double _wrapped(double angle) =>
      (angle + math.pi) % (2 * math.pi) - math.pi;
}
```

`KnobFace` is in a file beside this one.

A `Motion` owns the values that move together, here the turn and the press, each a `MotionValue` as before.
Every method takes `t`, the time of the input, and calls `advance` first. The motion never reads a clock for
itself, which is what makes it testable in step 7. With a time in hand, `snap` sets a value at once and
`retarget` sends it off on a spring, as a target does outside and inside of `withSpring`.

`arm` is where the finger is, seen from the middle of the knob. Its angle runs from -pi to pi, so a finger
that crosses the left side jumps by a whole turn. `_wrapped` takes the short way round.

The input knows what a touch means:

`website/demos/lib/demos/own_control/turn.dart`

```dart
final class KnobInteraction({required final KnobMotion knob})
    extends Interaction {
  this : super(role: InteractionRole.control);

  var _center = Offset.zero;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput() when accepts(input):
        _center = input.regionSize.center(Offset.zero);
        knob.grab(input.time, input.position - _center);
        return const InteractionUpdate(verdict: InteractionVerdict.claimed);
      case PointerMoveInput():
        knob.follow(input.time, input.position - _center);
      case PointerUpInput() || PointerCancelInput():
        knob.release(input.time);
      default:
    }
    return InteractionUpdate.none;
  }
}
```

It takes the role of a control and claims at contact. In a scroll view the finger then has 0.15 s to
scroll before the knob takes it, and no scroll takes it back afterwards. [Input regions](motion/input)
has the whole story.

The widget joins them:

`website/demos/lib/demos/own_control/turn.dart`

```dart
class const VolumeKnob({super.key}) extends StatefulWidget {
  @override
  State<VolumeKnob> createState() => _VolumeKnobState();
}

class _VolumeKnobState() extends State<VolumeKnob> {
  final _motion = KnobMotion();
  late final _interactions = <Interaction>[KnobInteraction(knob: _motion)];
  late final _volume = _motion.select((knob) => knob.shown);
  late final _scale = _motion.select((knob) => 1 + 0.06 * knob.pressed);

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: _motion,
    child: InputRegion(
      interactions: _interactions,
      child: KnobFace(volume: _volume, scale: _scale),
    ),
  );
}
```

`MotionScope` keeps the motion running while the widget is on screen, and tells it about Reduce Motion.
Each `select` picks one number out of it. Keep them in `late final` fields: a new one at every build would
make the face listen anew.

## 3. Let go of it

So far the knob stops dead, and an end is a wall. A `RubberBand` softens the ends, and a spring takes over
at the release. This is the motion as it stays to the end of the page:

`website/demos/lib/demos/own_control/knob.dart`

```dart
final class KnobMotion(final int _start) extends Motion {
  static const steps = 10;
  static const _band = RubberBand(0, 10, dimension: 1.6);

  late final _turn = own(MotionValue<double>(_start.toDouble()));
  late final _press = own(MotionValue<double>(0));
  var _raw = 0.0;
  var _finger = 0.0;
  bool isHeld = false;

  double get shown => _turn.valueAt(now);
  double get pressed => _press.valueAt(now);

  /// The step it shows under a finger, and where it is heading otherwise.
  int get step => _turn.target.round().clamp(0, steps);

  void grab(double t, Offset arm) {
    advance(t);
    isHeld = true;
    _finger = arm.direction;
    _raw = _band.invert(_turn.valueAt(t));
    _turn.snap(t, _turn.valueAt(t));
    _press.retarget(t, 1, spring: Spring.snappy);
  }

  void follow(double t, Offset arm) {
    advance(t);
    _raw += steps * _wrapped(arm.direction - _finger) / KnobFace.sweep;
    _finger = arm.direction;
    _turn.snap(t, _band.apply(_raw));
  }

  void release(double t, double speed) {
    advance(t);
    isHeld = false;
    final lands = Projection.fast.landing(_turn.valueAt(t), speed);
    _turn
      ..setVelocity(t, speed)
      ..retarget(t, _stepAt(lands), spring: Spring.bouncy);
    _press.retarget(t, 0, spring: Spring.smooth);
  }

  void turnTo(double t, int step) {
    advance(t);
    _turn.retarget(t, _stepAt(step.toDouble()), spring: Spring.snappy);
  }

  static double _stepAt(double volume) =>
      volume.roundToDouble().clamp(0, steps.toDouble());

  static double _wrapped(double angle) =>
      (angle + math.pi) % (2 * math.pi) - math.pi;
}
```

- `_raw` is where the finger has turned to, and `_band.apply` is what shows. Grabbing the knob on its
  way back inverts the band, so it does not jump under the finger.
- `Projection.fast` finds where the turn was heading. A short flick goes a step further than the finger
  did.
- `setVelocity` before `retarget` makes the spring leave at the speed of the finger.
- `isHeld`, `step` and `turnTo` wait for step 4.

It takes the volume it starts at, so the state makes it with `KnobMotion(3)`. A finger reports its speed
along a line, and the knob needs it around the center. The input works that out in `_speed`:

`website/demos/lib/demos/own_control/_let_go.dart`

```dart
final class KnobInteraction({required final KnobMotion knob})
    extends Interaction {
  this : super(role: InteractionRole.control);

  var _center = Offset.zero;
  var _arm = Offset.zero;

  @override
  InteractionUpdate handle(InteractionInput input) {
    switch (input) {
      case PointerDownInput() when accepts(input):
        _center = input.regionSize.center(Offset.zero);
        _arm = input.position - _center;
        knob.grab(input.time, _arm);
        return const InteractionUpdate(verdict: InteractionVerdict.claimed);
      case PointerMoveInput():
        _arm = input.position - _center;
        knob.follow(input.time, _arm);
      case PointerUpInput():
        knob.release(input.time, _speed(input.velocity));
      case PointerCancelInput():
        knob.release(input.time, 0);
      default:
    }
    return InteractionUpdate.none;
  }

  double _speed(Offset velocity) {
    final around = _arm.dx * velocity.dy - _arm.dy * velocity.dx;
    return KnobMotion.steps *
        around /
        math.max(_arm.distanceSquared, 400) /
        KnobFace.sweep;
  }
}
```

The floor of 400 stands for a radius of 20 points. Without it a finger near the center would send the
knob spinning.

## 4. Tell the app

Like every Flutter control, the knob shows the `value` it is given and asks for another through
`onChanged`. The input compares the step before and after, whatever it heard, so there is one place that
reports a change:

`website/demos/lib/demos/own_control/_tell.dart`

```dart
final class KnobInteraction({
  required final KnobMotion knob,
  required final ValueChanged<int> onStep,
}) extends Interaction {
  this : super(role: InteractionRole.control);

  var _center = Offset.zero;
  var _arm = Offset.zero;

  @override
  InteractionUpdate handle(InteractionInput input) {
    final before = knob.step;
    var verdict = InteractionVerdict.none;
    switch (input) {
      case PointerDownInput() when accepts(input):
        _center = input.regionSize.center(Offset.zero);
        _arm = input.position - _center;
        knob.grab(input.time, _arm);
        verdict = InteractionVerdict.claimed;
      case PointerMoveInput():
        _arm = input.position - _center;
        knob.follow(input.time, _arm);
      case PointerUpInput():
        knob.release(input.time, _speed(input.velocity));
      case PointerCancelInput():
        knob.release(input.time, 0);
      default:
    }
    if (knob.step != before) onStep(knob.step);
    return InteractionUpdate(verdict: verdict);
  }

  double _speed(Offset velocity) {
    final around = _arm.dx * velocity.dy - _arm.dy * velocity.dx;
    return KnobMotion.steps *
        around /
        math.max(_arm.distanceSquared, 400) /
        KnobFace.sweep;
  }
}
```

The app may say no. `ControlledValue` does the bookkeeping, and the state overrides `buildControl` in place
of `build`:

`website/demos/lib/demos/own_control/_tell.dart`

```dart
class const VolumeKnob({
  /// From 0 to 10.
  required final int value,
  required final ValueChanged<int> onChanged,
  super.key,
}) extends StatefulWidget {
  @override
  State<VolumeKnob> createState() => _VolumeKnobState();
}

class _VolumeKnobState()
    extends State<VolumeKnob>
    with ControlledValue<VolumeKnob> {
  late final _motion = KnobMotion(widget.value);
  late final _interactions = <Interaction>[
    KnobInteraction(
      knob: _motion,
      onStep: (step) => notifyChanged(() => widget.onChanged(step)),
    ),
  ];
  late final _volume = _motion.select((knob) => knob.shown);
  late final _scale = _motion.select((knob) => 1 + 0.06 * knob.pressed);

  @override
  MotionClock get valueClock => _motion.clock;

  @override
  late final ValueListenable<bool> userDriving = _motion.select(
    (knob) => knob.isHeld,
  );

  @override
  void syncFromWidget() {
    if (_motion.step == widget.value) return;
    _motion.turnTo(_motion.clock.now, widget.value);
  }

  @override
  Widget buildControl(BuildContext context) => MotionScope(
    motion: _motion,
    child: InputRegion(
      interactions: _interactions,
      child: KnobFace(volume: _volume, scale: _scale),
    ),
  );
}
```

If the app has not taken the new value by the next build, `syncFromWidget` turns the knob back. While a
finger is on it, `userDriving` holds that off. The finger wins until it leaves.

## 5. Make it felt

A change of step becomes an event of its own, a class beside the others:

`website/demos/lib/demos/own_control/knob.dart`

```dart
final class const StepEvent({required super.time, required super.source})
    extends InteractionEvent {}
```

The input answers with it. These lines take the place of the last two of `handle`:

`website/demos/lib/demos/own_control/knob.dart`

```dart
if (knob.step == before) return InteractionUpdate(verdict: verdict);
onStep(knob.step);
return InteractionUpdate(
  verdict: verdict,
  events: [StepEvent(time: input.time, source: input.source)],
);
```

The `InputRegion` in `buildControl` gets one more argument, which turns the event into a tick:

`website/demos/lib/demos/own_control/knob.dart`

```dart
feedback: (event) => event is StepEvent ? MotionHaptic.selection : null,
```

Neither the motion nor the input knows about [haptics](motion/haptics).

## 6. Answer keys and screen readers

The input takes one more kind. Add this to `KnobInteraction`:

`website/demos/lib/demos/own_control/knob.dart`

```dart
@override
Set<InputKind> get takes => const {InputKind.pointer, InputKind.adjustment};
```

Then add the case to the `switch` in `handle`, before `default`:

`website/demos/lib/demos/own_control/knob.dart`

```dart
case AdjustInput(:final command):
  knob.turnTo(input.time, switch (command) {
    ValueCommand.increase => before + 1,
    ValueCommand.decrease => before - 1,
    ValueCommand.increaseLarge => before + 3,
    ValueCommand.decreaseLarge => before - 3,
    ValueCommand.toMinimum => 0,
    ValueCommand.toMaximum => KnobMotion.steps,
  });
```

The arrows, Home, End, Page Up and Page Down arrive as an `AdjustInput`. So do a screen reader's
increase and decrease. They change the step in silence, because `feedback` is asked only about pointers.

The region has to know when the knob is at an end, or a key there would be taken for nothing. That is a
field of the state:

`website/demos/lib/demos/own_control/knob.dart`

```dart
late final _range = _motion.select(
  (knob) => AdjustRange.of(knob.step.toDouble(), min: 0, max: 10),
);
```

The region also says what the knob is. This is `buildControl` when it is done:

`website/demos/lib/demos/own_control/knob.dart`

```dart
@override
Widget buildControl(BuildContext context) => MotionScope(
  motion: _motion,
  child: InputRegion(
    interactions: _interactions,
    feedback: (event) => event is StepEvent ? MotionHaptic.selection : null,
    adjustRange: _range,
    semantics: SemanticsProperties(
      label: 'Volume',
      slider: true,
      value: '${widget.value}',
      increasedValue: '${math.min(widget.value + 1, KnobMotion.steps)}',
      decreasedValue: '${math.max(widget.value - 1, 0)}',
    ),
    child: KnobFace(volume: _volume, scale: _scale),
  ),
);
```

A slider's semantics need a `value`, an `increasedValue` and a `decreasedValue`, or a screen reader has
nothing to read. The knob is finished, and its code is what you find under the first picture.

A person who uses the keyboard still can't see that the knob has the focus. Give the region a
`statesController` and draw a ring for `WidgetState.focused`, as
[States without zones](motion/keyboard#states-without-zones) shows.

## 7. Test it

The motion is plain Dart. Hand it times and arms, and ask where it is:

```dart
test('a flick carries the knob past the finger', () {
  final knob = KnobMotion(3)
    ..grab(0, const Offset(0, -60))
    ..follow(0.1, const Offset(30, -52));
  expect(knob.step, 4);

  knob.release(0.1, 12);
  expect(knob.step, 5);

  knob.advance(2);
  expect(knob.shown, closeTo(5, 0.01));
});
```

The widget needs one test for the wiring, and it reads like a person. `GlassTestApp` and `settleMotion`
come from [`apple_liquid_glass_test`](testing/overview):

```dart
testWidgets('the arrow keys turn the knob', (tester) async {
  var volume = 3;
  await tester.pumpWidget(
    GlassTestApp(
      home: StatefulBuilder(
        builder: (context, setState) => Center(
          child: VolumeKnob(
            value: volume,
            onChanged: (value) => setState(() => volume = value),
          ),
        ),
      ),
    ),
  );

  await tester.sendKeyEvent(LogicalKeyboardKey.tab);
  await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
  await tester.settleMotion();
  expect(volume, 4);
});
```

## Where to go from here

- Put the look in a style class with a `builder`, and others can dress your knob. The
  [switch](widgets/switch) shows how the library does it.
- Give the knob a second gesture, a hold that resets it, with a `LongPressInteraction` in the same region.
- Under Reduce Motion a spring keeps its course unless it names another. Pass `reduced` to a `Spring`
  whose bounce is decoration.
