---
title: Motions of many parts
names: Motion, MotionAnimator, MotionAnimatorPosition, MotionAnimatorState, MotionPart, MotionRest, MotionSelect, MotionSignal
---

# Motions of many parts

Put the values of one movement in a class, schedule what follows, scrub it with a finger, and know when it is at rest.

*Recording: A round blue glass button with a paper plane. On a tap the button shrinks a little, the plane flies off to the top right, and a check mark springs up in its place. Two seconds later the plane is back.*

```dart
final class SendMotion() extends Motion {
  late final _flight = own(MotionValue<double>(0));
  late final _check = own(
    Presence(openAnimation: Spring.bouncy, leaveAnimation: Spring.smooth),
  );
  late final _swell = own(MotionValue<double>(1));

  /// How far the plane has flown, from 0 at home to 1 out of sight.
  double get flight => _flight.valueAt(now);
  double get check => _check.progress;
  double get swell => _swell.valueAt(now);

  void send(double t) {
    advance(t);
    _swell.retarget(t, 0.92, spring: Spring.snappy);
    _flight.retarget(t, 1, spring: Spring.smooth);
    at(t + 0.3, _arrive, slot: #arrive);
    at(t + 2, _reset, slot: #reset);
  }

  void _arrive(double t) {
    _swell.retarget(t, 1, spring: Spring.bouncy);
    _check.open(t);
  }

  void _reset(double t) {
    _check.leave(t);
    _flight.snap(t, 0);
  }
}
```

One [`MotionValue`](motion/values) moves one thing. The button above moves three, in an order, and a
second tap may come at any point. That is the job of a `Motion`: a class that owns the values, with
one method for each thing that can happen.

## Write one

- `Motion.own` registers a part and returns it. A part is a `MotionValue`, a `Presence`, a `MotionRect`,
  a loop or a smaller `Motion`.
- Every method takes `t` and calls `Motion.advance` first, which brings the motion to that time.
- `Motion.at` runs something later.
- Getters read the parts at `Motion.now`.

The time comes in from outside, always. An [interaction](motion/input) passes the time of the touch.
A callback without a time, such as `GlassButton.onPressed` or a `Timer`'s, passes `motion.clock.now`.
Two runs with the same times draw the same frames, and a test can ask where the plane is after 0.3 s
without waiting for it.

### Schedule what follows

`Motion.at` keeps the order of a movement in one place. It runs its action at that time exactly, even if
the frame comes later, and at once if the time has passed. A wait costs no frames: while nothing else
moves, the clock sleeps until the action is due.

Name a slot and a new command replaces the old one. Tap the button again after a second and `#reset`
moves with the tap. Without slots the first tap's reset would take the check mark away one second after
the second tap.

`Motion.unschedule` drops what waits in a slot, `Motion.unscheduleAll` everything, and
`Motion.isScheduled` asks.

## Show it

`MotionScope` keeps the motion on the clock while its child is on screen and hands it the reader's motion
preferences. `MotionSelect.select` makes a listenable of one thing you read from it:

```dart
class _BellState extends State<Bell> {
  final _motion = BellMotion();
  late final _angle = _motion.select((m) => m.angle);

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: _motion,
    child: MotionTransition(rotation: _angle, child: const BellIcon()),
  );
}
```

A selection notifies only when what it reads has changed, so a check mark that waits is not drawn again while
the plane flies. Keep selections in fields. The [values page](motion/values) has the rest of
`MotionSelection`.

For state that is no part, such as a flag, call `Motion.changed` after you set it.

## Rest

The clock stops asking for frames when a motion is at rest: every part has arrived, nothing is
scheduled, and `Motion.holds` is false. Override `holds` for a wait that no part knows about, such as a
finger that is still down.

A part has arrived when what is left can't be seen. `MotionRest` has those distances:

- `length`: The rest of a position or length, in logical pixels.
- `opacity`: The rest of an opacity or color mix, 0 to 1.

`MotionRest.scale` works one out for a scale, from the size of what it scales. `MotionRest.unitless` does
it for a number with no unit, as one 500th of its largest swing and never more than 0.1.

Four more hooks, for the motions that need them:

- `Motion.didAdvance` runs after every step. Drop parts there with `Motion.disown` when they have finished
  leaving.
- `Motion.needsFullFrameRate` asks a 120 Hz screen for every frame, where the clock may otherwise draw every
  second one. Only the motion you give to the `MotionScope` is asked, so answer for its parts there.
- `MotionPart.wakeAt` answers when there is something new to show, so that the clock can sleep until then;
  null means the next frame. A motion asks its parts. If yours also moves something that is no part, and so
  overrides `restsAt`, override this one as well, or the clock may sleep while that thing moves.
- `Motion.isSettled` and `Motion.settle` say that it rests and round the last fraction off. The clock calls
  them for you.

`MotionPart` is what all of these are made of. You extend it for a part with a course of its own that no
value can describe, which is rare. A part of yours gets every frame until it rests. Override `wakeAt` when it
moves so slowly that most of them would show nothing new.

## Take values from outside

A `MotionSignal` is a value that something else moves: a scroll position, a keyboard's height. It has no
spring. Write it with a time, and what reads it moves along.

```dart
final class HeaderMotion() extends Motion {
  late final scroll = own(MotionSignal<double>(0));
  late final _shade = own(MotionValue<double>(0));

  double get shade => _shade.valueAt(now);
  double get height => 120 - scroll.valueAt(now).clamp(0, 76);

  void scrolled(double t, double pixels) {
    advance(t);
    scroll.write(t, pixels);
    _shade.retarget(t, pixels > 76 ? 1 : 0, spring: Spring.smooth);
  }
}
```

A `MotionSignal` is a `ValueListenable` too, so a widget can listen to it without a motion around it.

## Scrub it

*Recording: A mini player at the bottom of the dunes. A finger drags it up and it grows into a card, the cover scaling and the buttons fading in as the finger goes. It opens fully on release, then a flick down closes it.*

```dart
late final _opening =
    MotionAnimator(animation: Spring.snappy, pausesOnCompletion: true)
      ..addAnimation(_size, 1)
      ..addAnimation(_art, 1)
      ..addAnimation(_controls, 1, delayFactor: 0.4);
var _from = 0.0;

late final List<Interaction> _interactions = [
  DragInteraction(
    axis: Axis.vertical,
    onStart: (drag) {
      _from = _opening.fractionComplete;
      _opening.scrub(_from, at: drag.time);
    },
    onUpdate: (drag) => _opening.scrub(
      _from - drag.translation.dy / _travel,
      at: drag.time,
    ),
    onEnd: (drag) => _finish(drag.velocity.dy),
    onCancel: (t) => _finish(0),
  ),
];

void _finish(double velocity) {
  final lands = Projection.normal.landing(
    _opening.fractionComplete,
    -velocity / _travel,
  );
  _opening
    ..isReversed = lands < 0.5
    ..continueWith();
}
```

A `MotionAnimator` runs a group of values along one line from 0 to 1, and lets you take hold of that line.
Add each value with the target it should reach. `delayFactor` starts one later: at 0.4 the buttons wait for
the first 40 %.

Then drive it:

| Call | What happens |
| --- | --- |
| `MotionAnimator.start` | Runs to the end, or goes on after a pause |
| `MotionAnimator.scrub` | Stops and shows this fraction |
| `MotionAnimator.pause` | Stops where it is |
| `MotionAnimator.continueWith` | Goes on from here, with another animation or duration if you give one |
| `MotionAnimator.isReversed` | Turns a run around along the same path. While it is paused, it sets the way `continueWith` will go |
| `MotionAnimator.stop` | Ends it. With `withoutFinishing: true` the values stay where they are, and no completion is called |
| `MotionAnimator.finish` | After `stop(withoutFinishing: false)`: puts the values at the start, where they are or at the end |

`continueWith` throws on an animator that is not under way. That is why the card scrubs in `onStart`
already: a drag that ends before it moved still has something to go on from.

While a finger scrubs, each value moves in a straight line with it. The easing comes back when it runs on.
Set `scrubsLinearly: false` to feel the easing under the finger as well.

At the end the values stay at their targets and the animator is inactive again, with its fraction back at 0.
`pausesOnCompletion` keeps it at the end instead, ready to be dragged back, which is what the card needs.

- `animation`: `MotionAnimation`. The active timing animation.
- `clock`: `MotionClock?`. The clock driving this animator.
- `scrubsLinearly`: `bool`, by default `true`. Whether scrubbing while paused maps `fractionComplete` linearly across properties instead of evaluating the animation.
- `pausesOnCompletion`: `bool`, by default `false`. Whether reaching the end leaves the animator `MotionAnimatorState.active` and paused at `fractionComplete == 1` instead of completing immediately.
- `isInterruptible`: `bool`, by default `true`. Whether `pause` and `stop` are permitted; when false, calling them throws [`StateError`](https://api.flutter.dev/flutter/dart-core/StateError-class.html), matching UIKit's `isInterruptible = false`.

`MotionAnimator.addCompletion` tells you where it ended, as a `MotionAnimatorPosition`. An animator that
pauses on completion does not call it at the end, only once you stop and finish it; listen to
`MotionAnimator.progressListenable` there.
`MotionAnimator.state` is a `MotionAnimatorState`:

- `inactive`: Not started yet, or already finished/stopped without finishing.
- `active`: Started and either running or paused (including paused on completion).
- `stopped`: Stopped with `withoutFinishing: false`, awaiting `MotionAnimator.finish`.

An animator made in a widget's state has to be disposed with it. It follows the platform's Reduce Motion
setting by itself. If your app overrides that with a `MotionTraitsOverride`, hand it on: set
`MotionAnimator.traits` to `MotionTraitsOverride.of(context)`.

## Which one

- One change and its spring: `withSpring` on a value.
- Several values that react to more than one event: a `Motion`.
- Several values on one line that a finger can hold: a `MotionAnimator`.
- Something that comes and goes: a [`Presence`](motion/transitions), alone or inside a motion.

## All names

- Motion: A tree of parts with one time cursor and one timeline of delayed reactions: the shape of every measured motion.
- MotionAnimator: An interruptible, scrubbable, reversible animator driving one or more `MotionValue`s on a `MotionClock`.
- MotionAnimatorPosition: Terminal position handed to `MotionAnimator.finish` and completion handlers.
- MotionAnimatorState: Lifecycle state of a `MotionAnimator`.
- MotionPart: Something a `Motion` owns and moves on its time cursor: a value moving to a target, keyframes, a signal, a rect, a loop or a smaller motion.
- MotionRest: How close a part must stay to where it comes to rest before nothing visible moves any more.
- MotionSelect: What a renderer, a transition or a widget reads of a motion.
- MotionSignal: A value written from outside at explicit times (scroll pixels, a keyboard inset): no physics, the latest write at or before a time.
