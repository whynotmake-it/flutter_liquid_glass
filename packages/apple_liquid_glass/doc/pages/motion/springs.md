---
title: Springs and curves
words: SpringSimulation, SpringDescription, curve, bounce
names: KeyframeMode, KeyframeStop, KeyframeValue, MotionAnimation, MotionKeyframes, MotionLoop, MotionSimulation, Ramp, Spring, TimingCurve
---

# Springs and curves

Describe a movement by how long it feels and how much it bounces, or by a curve, keyframes or physics of your own.

*Recording: A chart of a spring over one second. Each preset picked above it draws its own curve, and a ball at the right moves along with it.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/springs/_chart.dart';

class const SpringPresets({super.key}) extends StatefulWidget {
  @override
  State<SpringPresets> createState() => _SpringPresetsState();
}

class _SpringPresetsState() extends State<SpringPresets> {
  static const _presets = {
    'smooth': Spring.smooth,
    'snappy': Spring.snappy,
    'bouncy': Spring.bouncy,
    'interactive': Spring.interactive,
  };

  final _seconds = MotionValue<double>(1);
  var _name = 'bouncy';

  void _play(String name) {
    setState(() => _name = name);
    withoutAnimation(() => _seconds.target = 0);
    withAnimation(
      const TimingCurve.linear(duration: 1),
      () => _seconds.target = 1,
    );
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: 380,
          child: GlassSegmentedControl<String>(
            segments: [
              for (final name in _presets.keys)
                GlassSegment(value: name, label: Text(name)),
            ],
            groupValue: _name,
            onChanged: _play,
          ),
        ),
      ),
      const SizedBox(height: 14),
      Expanded(
        child: CustomPaint(
          size: Size.infinite,
          painter: _Course(
            _presets[_name]!,
            seconds: _seconds,
            ink: GlassDynamicColor.resolve(GlassColors.label, context),
            tint: GlassDynamicColor.resolve(GlassColors.systemBlue, context),
          ),
        ),
      ),
    ],
  );
}

class _Course(
  final Spring spring, {
  required final MotionValue<double> seconds,
  required final Color ink,
  required final Color tint,
}) extends CustomPainter {
  this : super(repaint: seconds);

  final _value = MotionValue<double>(0)..retarget(0, 1, spring: spring);

  @override
  void paint(Canvas canvas, Size size) {
    const ball = 26.0;
    final chart = Chart(
      size: Size(size.width - ball * 2, size.height),
      seconds: 1,
      ink: ink,
    );
    final now = seconds.value;
    chart
      ..paintGround(canvas)
      ..paintLine(canvas, _value.valueAt, color: tint, until: now);
    canvas.drawCircle(
      Offset(size.width - ball / 2, chart.y(_value.valueAt(now))),
      ball / 2,
      Paint()..color = tint,
    );
  }

  @override
  bool shouldRepaint(_Course oldDelegate) =>
      spring != oldDelegate.spring || ink != oldDelegate.ink;
}
```

`Chart` is in a file beside this one.

A `Spring` says how a value travels to its target. The line above is that travel: time runs to the
right, the lower rule is where the value starts and the upper one where it goes. A spring
is a function of time, so the painter gives a `MotionValue` its target at second 0 and reads
`MotionValue.valueAt` for every point of the line.

## Duration and bounce

Two numbers describe a spring:

- `duration` is how long the movement feels, in seconds. It is no deadline: without a bounce the
  value has 1.4 % of its way left at that moment, and takes about half as long again for the rest.
- `bounce` is how far it swings past. At 0 it arrives without passing the target. At 0.3 it overshoots
  by 4.6 % of the way, near 1 it swings for a long time, and at 1 it never stops. Below 0 it slows
  down early and creeps in.

*Recording: Two sliders set duration and bounce, and the curve under them bends as they move: more bounce lifts it over the target, more duration stretches it.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/springs/_chart.dart';

class const SpringTuner({super.key}) extends StatefulWidget {
  @override
  State<SpringTuner> createState() => _SpringTunerState();
}

class _SpringTunerState() extends State<SpringTuner> {
  var _duration = 0.5;
  var _bounce = 0.0;

  @override
  Widget build(BuildContext context) {
    final ink = GlassDynamicColor.resolve(GlassColors.label, context);
    final spring = Spring(duration: _duration, bounce: _bounce);
    return Column(
      children: [
        Row(
          spacing: 28,
          children: [
            _Knob(
              'duration ${_duration.toStringAsFixed(2)}',
              value: _duration,
              min: 0.15,
              max: 1,
              onChanged: (duration) => setState(() => _duration = duration),
            ),
            _Knob(
              'bounce ${_bounce.toStringAsFixed(2)}',
              value: _bounce,
              min: -0.5,
              max: 0.8,
              onChanged: (bounce) => setState(() => _bounce = bounce),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Expanded(
          child: CustomPaint(
            size: Size.infinite,
            painter: _Course(spring, ink: ink),
          ),
        ),
      ],
    );
  }
}

class const _Knob(
  final String label, {
  required final double value,
  required final double min,
  required final double max,
  required final ValueChanged<double> onChanged,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            fontFeatures: const [FontFeature.tabularFigures()],
            color: GlassDynamicColor.resolve(GlassColors.label, context),
          ),
        ),
        GlassSlider(
          value: value,
          min: min,
          max: max,
          onChanged: onChanged,
          semanticLabel: label,
        ),
      ],
    ),
  );
}

class _Course(final Spring spring, {required final Color ink})
    extends CustomPainter {
  final _value = MotionValue<double>(0)..retarget(0, 1, spring: spring);

  @override
  void paint(Canvas canvas, Size size) {
    Chart(size: size, seconds: 1.5, ink: ink, high: 1.6)
      ..paintGround(canvas)
      ..paintLine(canvas, _value.valueAt, color: const Color(0xFFFF7A1A));
  }

  @override
  bool shouldRepaint(_Course oldDelegate) =>
      spring != oldDelegate.spring || ink != oldDelegate.ink;
}
```

`Chart` is in a file beside this one.

Start from the default, half a second without bounce, and change one thing at a time. Small things
under a finger want 0.2 to 0.35 seconds, a panel that crosses half the screen 0.5 or more. Save the
bounce for movement that somebody threw or tapped; on a page that slides in by itself it looks
nervous.

## Pick a preset

| Spring | For | Duration | Bounce | At rest after |
| --- | --- | --- | --- | --- |
| `Spring.smooth` | most changes; the default | 0.5 s | 0 | 0.73 s |
| `Spring.snappy` | a change that answers a tap | 0.5 s | 0.15 | 0.71 s |
| `Spring.bouncy` | something playful | 0.5 s | 0.3 | 0.82 s |
| `Spring.interactive` | a value that chases a finger | 0.15 s | 0.15 | 0.21 s |
| `Spring.immediate` | no movement at all | 0 | 0 | at once |

The first four are SwiftUI's, and within 5 % in duration and 0.04 in damping ratio of what an iOS
27.2 simulator draws. "At rest" is where the value stays within a thousandth of the way, which is what
`settlingDuration` answers. A `MotionValue` stops asking for frames when what is left is too small to
see, often sooner.

`Spring.keyboard` has the numbers of UIKit's keyboard, as measured: mass 3, stiffness 1000, damping 500.
They make a very stiff brake. A `MotionValue` on it still has a third of its way to go after half a
second, whatever `settlingDuration` says for a bounce below 0. To keep something at the keyboard's
edge, read `GlassKeyboard.heightOf`, which is its height in each frame.

## Turn it around halfway

Give a moving value a new target and the spring starts from the place and the speed the value has.
Drag across the chart to move the moment it happens:

*Recording: Three curves rise together and are sent back at a line that a finger drags along the chart. The spring and the additive curve bend over the top; the plain curve turns with a corner.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/springs/_chart.dart';

class const Retarget({super.key}) extends StatefulWidget {
  @override
  State<Retarget> createState() => _RetargetState();
}

class _RetargetState() extends State<Retarget> {
  static const _seconds = 1.2;

  static const _animations = {
    'Spring': (Spring.smooth, GlassColors.systemBlue),
    'Curve': (TimingCurve(duration: 0.5), GlassColors.systemOrange),
    'Additive curve': (
      TimingCurve(duration: 0.5, additive: true),
      GlassColors.systemGreen,
    ),
  };

  var _turn = 0.22;

  @override
  Widget build(BuildContext context) {
    Color resolved(Color color) => GlassDynamicColor.resolve(color, context);
    final ink = resolved(GlassColors.label);
    return Column(
      children: [
        Wrap(
          spacing: 18,
          children: [
            for (final MapEntry(key: name, value: (_, color))
                in _animations.entries)
              Text(
                name,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: resolved(color),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (details) => setState(() {
                final at = details.localPosition.dx / constraints.maxWidth;
                _turn = (at * _seconds).clamp(0.05, 0.6);
              }),
              child: CustomPaint(
                size: Size.infinite,
                painter: _Courses(
                  [
                    for (final (animation, color) in _animations.values)
                      (animation, resolved(color)),
                  ],
                  turn: _turn,
                  ink: ink,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Courses(
  final List<(MotionAnimation, Color)> animations, {
  required final double turn,
  required final Color ink,
}) extends CustomPainter {
  final _lines = [
    for (final (animation, color) in animations)
      (
        color: color,
        rise: _rise(animation),
        turned: _rise(animation)..animate(turn, 0, animation: animation),
      ),
  ];

  static MotionValue<double> _rise(MotionAnimation animation) =>
      MotionValue<double>(0)..animate(0, 1, animation: animation);

  @override
  void paint(Canvas canvas, Size size) {
    final chart = Chart(size: size, seconds: _RetargetState._seconds, ink: ink);
    canvas.drawLine(
      chart.at(turn, -0.05),
      chart.at(turn, 1.1),
      Paint()
        ..color = ink.withValues(alpha: 0.5)
        ..strokeWidth = 1.5,
    );
    chart.paintGround(canvas);
    for (final (:color, :rise, :turned) in _lines.reversed) {
      chart
        ..paintLine(canvas, rise.valueAt, color: color, until: turn)
        ..paintLine(canvas, turned.valueAt, color: color, from: turn);
    }
  }

  @override
  bool shouldRepaint(_Courses oldDelegate) =>
      turn != oldDelegate.turn || ink != oldDelegate.ink;
}
```

`Chart` is in a file beside this one.

- The spring in blue goes on up for a moment, slows down and comes back.
- The plain curve in orange drops the speed. It starts over from rest, with a corner.
- The additive curve in green keeps the old movement running and adds the new one to it, which
  bends the line too.

A finger adds a speed of its own. Set `MotionValue.velocity` to that of the drag and start the
spring: the video below leaves the finger as fast as the finger moved. Where it goes is decided by
`Projection`, which looks ahead along the velocity, so a short flick is enough to send it across.

*Recording: A small video is flicked from corner to corner of a page. Each flick is short, and the video flies on to the corner it points at.*

```dart
void _throw(DragInteractionDetails details) {
  final Offset(:dx, :dy) = _place.value;
  final velocity = details.velocity;
  final left = Projection.normal.landing(dx, velocity.dx);
  final top = Projection.normal.landing(dy, velocity.dy);
  final corner = Offset(
    left > _room.dx / 2 ? _room.dx : 0,
    top > _room.dy / 2 ? _room.dy : 0,
  );
  _place.velocity = velocity;
  withSpring(Spring.snappy, () => _place.target = corner);
}
```

[Velocity, projection and follow](motion/follow) has the rest of `Projection`: stops, exits and
rubber bands.

Two more fields of `Spring` shape how it answers:

- `impulse` makes a value leave faster than it would on its own. Each change of the target adds
  `impulse` times the change times the stiffness to the velocity. It is a short time in seconds: with
  0.016, `Spring.smooth` sent 100 points away starts at 253 points a second instead of from rest.
- `tracking` names another spring to use while a finger drags the value, for a control that should lag
  a little behind. `withSpring` picks it with `tracking: true`.

## Other ways to write a spring

The same spring has four spellings. Take the one your numbers come in:

```dart
const fromDesign = Spring(duration: 0.4, bounce: 0.2);
const fromUIKit = Spring.response(0.4, dampingRatio: 0.8);
const fromPhysics = Spring.mass(mass: 1, stiffness: 246.7, damping: 25.1);
final fromOldUIKit = Spring.settling(duration: 0.59, dampingRatio: 0.8);
```

`Spring.settling` is `animate(withDuration:usingSpringWithDamping:)` of UIKit, where the duration is
the time until rest: 0.59 seconds here, for a spring that feels like 0.4. Whichever you write, the
others are getters: `response`, `dampingRatio`, `stiffness`, `damping`, `settlingDuration`.
`description` is Flutter's `SpringDescription` of it, for a `SpringSimulation`, and `Spring.lerp`
blends two springs.

## Use a curve

A `TimingCurve` takes a fixed time, 0.35 seconds unless you say so. That suits a fade, a color or a
progress, where there is no weight to feel:

```dart
withAnimation(
  const TimingCurve.easeOut(duration: 0.2),
  () => shade.target = 0.4,
);
```

It takes any Flutter `Curve` through `curve`, and has names for the common ones: `easeInOut`, which
is the default, `easeIn`, `easeOut`, `ease`, `linear` and `sineInOut`. The last is the curve of an
animated scroll in UIKit and takes 0.3 seconds. Two curves of UIKit are constants to pass as `curve`:
`TimingCurve.uikitSharpEaseInOut` and `TimingCurve.uikitSineInOut`.

A curve that takes over a moving value starts from where the value is and drops its speed.

For something that moves, set `additive`. UIKit stacks position animations this way, and it's what
keeps the green line above smooth. For opacity and color leave it off: there the newer animation
replaces the older one.

`progressAt` and `progressVelocityAt` answer where the curve is after so many seconds, for a
painter or a test.

## Play keyframes

A shake, a pulse or a hop has no target. It is a path, and `MotionKeyframes` holds its stops: times
from 0 to 1 and the value at each. `KeyframeValue` plays it.

*Recording: A tap on Unlock shakes six dots from side to side, each swing smaller than the last.*

```dart
final _shake = KeyframeValue<double>(
  playing: false,
  keyframes: const MotionKeyframes(
    duration: 0.5,
    mode: KeyframeMode.cubic,
    stops: [
      KeyframeStop(0, 0),
      KeyframeStop(0.16, -18),
      KeyframeStop(0.36, 15),
      KeyframeStop(0.58, -10),
      KeyframeStop(0.8, 5),
      KeyframeStop(1, 0),
    ],
  ),
);

void _reject() => _shake.play(_shake.clock.now);
```

`mode` says how the stops are joined:

- `linear`: Interpolates linearly (or with each stop's `KeyframeStop.curve`) between consecutive stops.
- `discrete`: Holds each stop's value until the normalized time reaches the next stop.
- `cubic`: Passes a smooth Catmull-Rom cubic spline through the stops.

`repeatCount` repeats the cycle, `double.infinity` for ever, and `autoreverses` plays every second
one backwards. `curve` bends the time of the whole cycle, and in the linear mode each `KeyframeStop`
may have a `curve` of its own.

A `KeyframeValue` is a `ValueListenable`, so any transition takes it. It has the controls of a
player: `play` starts over, `pause`, `resume`, `seek` and `reset` do what they say, and
`isPlaying` tells whether it runs. All of them take a time in seconds, usually `clock.now`. A sequence
of discrete steps costs no frames between them; the clock sleeps until the next step.

Make one that waits for a tap with `playing: false`, as above. Otherwise it counts from `startTime`,
second 0 of the clock, and a sequence that plays once is over before anybody sees it.

`MotionKeyframes.valueAt` reads the path without playing it.

## Bring your own physics

`MotionSimulation` turns any Flutter `Simulation` into an animation for `withAnimation`. You are
told where the value is, where it goes and how fast it moves now:

```dart
final class Fall extends MotionSimulation {
  const Fall({this.gravity = 2400});

  final double gravity;

  @override
  Simulation simulate(double from, double to, double velocity) =>
      _Falling(from, to, velocity, to < from ? -gravity : gravity);
}

class _Falling extends Simulation {
  _Falling(this.from, this.to, this.velocity, this.pull);

  final double from;
  final double to;
  final double velocity;
  final double pull;

  @override
  double x(double time) => from + velocity * time + pull * time * time / 2;

  @override
  double dx(double time) => velocity + pull * time;

  @override
  bool isDone(double time) => (x(time) - to) * pull >= 0;
}
```

The simulation has to end at `to`, in both directions if the value goes both ways, and stay done once
it is done. When it is done the value stands at its target; one that never ends runs until the next
change. A value with several components, such as an `Offset`, runs one simulation for each.

For motion that only exists frame by frame, such as a filter that eats a little of the distance on
each one, extend `MotionLoop` and answer in `step` whether you need another frame. Give it a
`frameRate` and it steps that often whatever the display does, so it comes to the same numbers at 60
and at 120 Hz. Without one it steps at the rate of the display. `wake` starts it, and it belongs to a
`Motion`, see [Motions as pure classes](motion/motions).

## Map one progress to another

`Ramp` runs a part of a progress as a whole one. Here the rows of a panel fade in while it goes from
half open to nine tenths:

```dart
const rows = Ramp(start: 0.5, end: 0.9);
final opacity = MotionSelection(() => rows.at(open.value));
```

`Ramp.fraction` answers only how far a value has come between two others, from 0 to 1.

## Reduce Motion

Every animation can carry a `reduced` one, used in its place when the person asks for less motion:

```dart
const lift = Spring(bounce: 0.3, reduced: Spring.smooth);
```

Without it the animation plays as it is. [Reduce Motion](motion/reduce-motion) says when to give
one.

## Reference

### Spring

- `duration`: `double`, by default `0.5`. SwiftUI's perceptual duration, in seconds: the `response`.
- `bounce`: `double`, by default `0`. SwiftUI's bounce: `1 - dampingRatio` up to critical damping and `1 / dampingRatio - 1` beyond it.
- `tracking`: `Spring?`. The spring a value follows while a finger drives it, or null to use this spring.
- `impulse`: `double`, by default `0`. The duration, in seconds, of the push a changed target gives the value: its velocity grows by this times the change of target times the stiffness of the spring it moves on, the `tracking` spring while a finger drives it.
- `reduced`: `Spring?`. The alternative animation to use under Reduce Motion, or null to keep this animation.

- KeyframeMode: How a `MotionKeyframes` sequence interpolates between consecutive stops.
- KeyframeStop: A single stop in a `MotionKeyframes` sequence.
- KeyframeValue: A live `MotionPart` and [`ValueListenable`](https://pub.dev/documentation/listen/latest/listen/ValueListenable-class.html) playing a `MotionKeyframes` sequence on a `MotionClock` or owning `Motion`.
- MotionAnimation: How a value travels from its current state to a new target: a physically damped `Spring`, a duration-based `TimingCurve`, or an app's own `MotionSimulation`.
- MotionKeyframes: A declarative keyframe timeline of values of type `T` over `duration` seconds per cycle.
- MotionLoop: A per-frame filter on frames of its own: UIKit's display-link loops, at a fixed `frameRate` (a stretch UIKit steps at 120 Hz) or at the rate of the display, stepped at the same times whatever the host renders.
- MotionSimulation: An animation an app defines: each component of a value runs a Flutter [`Simulation`](https://api.flutter.dev/flutter/physics/Simulation-class.html) from where it stands, at the velocity it moves, to its new target (SwiftUI's `CustomAnimation`).
- Ramp: A piecewise-linear map of a progress: `from` up to `start`, `to` from `end` on, a straight line between.
- Spring: How a value travels to its target: a damped spring.
- TimingCurve: A duration-and-curve animation, matching UIKit's `UICubicTimingParameters` / `CABasicAnimation` and SwiftUI's timed `Animation` presets.
