---
title: The clock
names: CaretBlinkMotion, FrameCadenceScope, ManualMotionClock, MotionClock, MotionClockScope, MotionPlatformTraits, MotionResolveHost, MotionScope, MotionTraitsOverride, VisibleTickerMode, debugWarnWastedFrames
---

# The clock

One clock steps every value of the app before the frame is built, and sleeps when nothing moves.

*Recording: A finger moves over a field of colored dots. The dots under it are pushed aside and grow, and swing back in a ring when it leaves.*

```dart
final _pushes = [
  for (var i = 0; i < _columns * _rows; i++) MotionValue(Offset.zero),
];

void _push(Offset finger, Size size) =>
    withSpring(const Spring(duration: 0.45, bounce: 0.45), () {
      for (final (i, push) in _pushes.indexed) {
        final away = _homeOf(i, size) - finger;
        final near = (1 - away.distance / 130).clamp(0.0, 1.0);
        push.target = away * near * 0.9;
      }
    });

void _release() => withSpring(const Spring(duration: 0.8, bounce: 0.6), () {
  for (final push in _pushes) {
    push.target = Offset.zero;
  }
});
```

Each of the 275 dots is a `MotionValue` with a spring of its own, and one `MotionClock` moves them
all. Every frame it steps them to the same time and calls their listeners once, so the painter
draws one consistent picture. When the last dot is back, the clock stops asking for frames.

You rarely talk to it. `withSpring` and `MotionValue.target` read `MotionClock.instance` by
themselves. This page is for the day you want to know when something happens, or when an app at rest
still draws.

## What a frame does

| Step | What happens |
| --- | --- |
| 1. Tickers | Flutter's own animations tick, as always |
| 2. Actions | what was scheduled for a time that has come runs, each at its own time |
| 3. Step | every value that moves goes to the frame's time |
| 4. Publish | listeners hear: first the values, then the selections made from them |
| 5. Build and layout | widgets that were marked rebuild |
| 6. Resolve | layouts that move their children read where things landed and set out |
| 7. Paint | what changed is drawn, with the values of this frame |

A `setState` in a listener of a value lands in the same frame, since publishing comes before the
build. The resolve step is why a `MotionLayout` has no late frame: it learns the new places after
layout and draws the first step of the slide in that very frame.

The clock never steps in the middle of a build, a layout or a paint. If you need to call an app back
from there, `MotionClock.schedulePublish` runs the callback in step 4 of the next frame, where it may
rebuild.

## Read the time

`MotionClock.now` is the time in seconds. Inside a callback of an `InputRegion` it is the moment of
the touch, which lies a little before the frame that shows it. Everything you start there starts at
that moment, so a tap handled late still looks prompt. Everywhere else it is the time of the frame,
`MotionClock.frameTime`.

`MotionClock.stamp` turns the time stamp of an event into the clock's seconds, and
`MotionClock.input` runs a function at such a time, for input that `InputRegion` doesn't handle:

```dart
final clock = MotionClock.instance;

void onPointerUp(PointerUpEvent event) => clock.input(
  clock.stamp(event.timeStamp),
  () => withSpring(Spring.snappy, () => place.target = Offset.zero),
);
```

`MotionClock.frameRate` is the refresh rate the display reports, or
`MotionClock.assumedFrameRate`, 120, where it reports none. `MotionClock.framePeriod` is the time
between frames as the clock sees them come. It is null until they come steadily.

To do something later, ask the clock and keep what it returns; calling that cancels:

```dart
final cancel = clock.schedule(
  clock.now + 2.5,
  (time) => withAnimation(
    const TimingCurve(duration: 0.25),
    () => hint.target = 0,
  ),
);
```

Unlike a `Timer`, it runs on the same time as the animations. A test that turns the clock turns this
too, and `timeDilation` slows both.

## Hold a motion

A bare value moves when something listens to it. A `Motion`, a class that owns several values and
the rules between them, is held by a `MotionScope`, which keeps it on the clock while the widget is
in the tree and tells it whether to reduce motion:

```dart
MotionScope(
  motion: card,
  child: MotionTransition(offset: card.offset, child: child),
)
```

In a subtree whose tickers are muted, such as a page under another one, the scope takes the motion
off the clock. Time goes on there. A motion is a function of time, so when the page shows again the
motion is where it would have been.

`MotionClockScope` gives a subtree a clock of its own. That is a test's tool: a
`ManualMotionClock` stands still until you call `advanceTo`. The widgets of the library find it by
themselves. A `MotionValue` you create can't see where it is used and runs on `MotionClock.instance`,
so pass it `clock: MotionClockScope.of(context)`, which is safe in `initState`.

## Blink a caret

`CaretBlinkMotion` is the insertion point of iOS as a motion, as measured there. It repeats every
second: solid for a little over half of it, out in four steps, dark for about a quarter, and back in
four steps.

*Recording: Four boxes for a code. A blue caret blinks in the first empty one, and stays solid while digits come in.*

```dart
final _caret = CaretBlinkMotion(visible: true);
var _typed = '';

void _type() {
  _caret.reset(_caret.clock.now);
  setState(
    () =>
        _typed = _typed == _code ? '' : _code.substring(0, _typed.length + 1),
  );
}

Widget _box(int i) => _DigitBox(
  child: i == _typed.length
      ? MotionScope(
          motion: _caret,
          child: MotionTransition(
            opacity: _caret.opacityListenable,
            child: const _Caret(),
          ),
        )
      : Text(i < _typed.length ? _typed[i] : ''),
);
```

The caret starts hidden unless you pass `visible: true`. `show` and `hide` follow the focus, and
`reset` at every key holds the caret solid while someone types. All three take the time, `clock.now`.
Hold the motion in a `MotionScope` and give its `opacityListenable` to a transition.

Its opacity moves in steps, so the caret draws eight frames a second and the clock sleeps in between.
`opacityAt` answers for any time, and `blinkKeyframes` and `cycleDuration` are the measured pattern
itself.

## Stop what nobody sees

An endless animation asks for frames for as long as its widget exists, and a list keeps rows for a
while after they have scrolled out. The whole screen is then drawn for a dot no one can see, and the
phone gets warm. Put a `VisibleTickerMode` around the widget that animates, above the `State` that
holds its controller or motion:

```dart
VisibleTickerMode(child: PulsingDot())
```

It mutes the animations below while no part of the child is on the screen: past the edge of a list,
under a covering page, in an `Offstage`, at an opacity of zero, or clipped away. Something drawn
over the child doesn't count. When it comes back, the first two frames show it as it left, and then
it is where it would be.

The widgets that move for long on their own have one inside: `MotionSymbol`, `GlassActivityIndicator`,
`GlassProgressView`, `GlassPageControl` and `GlassSliverRefreshControl`. A spring needs none, it ends by
itself.

**The debug build tells you** Two mistakes print a message with a hint: a control whose changes rebuild eight or more others, 60
  frames in all, and a motion in a `MotionScope` that runs on for three seconds with nothing of it on
  the screen.
  Each is reported once. Set `debugWarnWastedFrames` to false to turn the messages off. In a test,
  `GlassFrameWorkTester` checks for the same.

## Draw fewer frames

A display of 120 Hz asks for twice the work, and most movement looks no better for it. A
`FrameCadenceScope` halves the rate to about 60 frames a second while nothing fast happens. A scroll
or a finger that goes faster than 720 device pixels a second brings every frame back, and so does a
motion that says it needs them, with `Motion.needsFullFrameRate`. Where the display runs at 60 Hz it
changes nothing.

A `GlassScope` at the root of the app has one inside. Put one around the app yourself when you use the
motion libraries without it.

A slow line takes fewer still. While linear curves alone move a `MotionValue`, the clock sleeps until the
value has gone far enough to show: a tenth of a point for a length, 0.002 for an opacity, or
[the distance you give it](motion/values#pick-a-type). A bar that fills 300 points in three minutes, a
third of a point at a time, draws 5 frames a second.

## Place things after layout

For a render object of your own that moves what it lays out, mix in `MotionResolveHost`. Call
`scheduleResolve` from `performLayout`, and `resolve` runs once the whole view is laid out, before
paint. There you may read where anything is, set targets and mark yourself for paint, or for layout
once more. Answer `resolvesEveryFrame` with true while you follow something that moves without
laying you out, such as a box under a scroll view.

## Reference

### CaretBlinkMotion

- `visible`: `bool`, by default `false`
- `clock`: `MotionClock?`. The clock that steps the root on screen; the ambient forms of its values read it too.

- CaretBlinkMotion: The blink of the iOS text cursor.
- FrameCadenceScope: Runs the app's frame cadence while it is in the tree and tells it the scrolls below.
- ManualMotionClock: A clock that moves only when told to: for tests.
- MotionClock: Owns motion time and the frame: the one ordered step in which every value of the app advances.
- MotionClockScope: Gives the widgets under it the clock their motions run on.
- MotionPlatformTraits: Reports to `MotionTraitsOverride.of` below it the motion preferences of the platform, with what Flutter does not report: Reduce Motion where the embedder does not send it, and Prefer Cross-Fade Transitions (`MotionTraits.prefersCrossFade`).
- MotionResolveHost: A render object that places its presentation from this frame's layout, in the frame's resolve phase: after the whole view is laid out, before paint.
- MotionScope: Holds `motion` on its clock while this widget is in the tree, so the clock steps it whenever it moves, and gives it the motion preferences of its place (`MotionTraitsOverride.of`).
- MotionTraitsOverride: Gives the motions under it these motion preferences instead of the platform's.
- VisibleTickerMode: A [`TickerMode`](https://api.flutter.dev/flutter/widgets/TickerMode-class.html) that mutes `child`'s animations while no part of it is on the screen, and lets them run again when it comes back.
- debugWarnWastedFrames: Whether a debug build prints, once for each control and each motion, that its frames do work that shows nothing, with what to change.
