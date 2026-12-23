---
title: Motion overview
---

# Motion overview

Animations that people can interrupt. A value keeps its place and its speed when you send it somewhere else, with no controller to create, restart or dispose.

*Recording: Five photos lie in a pile. A tap fans them out like a hand of cards, and further taps turn them around halfway without a jolt.*

```dart
import 'package:apple_liquid_glass/motion.dart';
import 'package:flutter/widgets.dart';

class const PhotoHand({super.key}) extends StatefulWidget {
  @override
  State<PhotoHand> createState() => _PhotoHandState();
}

class _PhotoHandState() extends State<PhotoHand> {
  static const _photos = [
    Photo.dunes,
    Photo.coast,
    Photo.aurora,
    Photo.bloom,
    Photo.alpine,
  ];

  final _spread = MotionValue<double>(0.12);

  late final _angles = [
    for (var i = 0; i < _photos.length; i++)
      MotionSelection(() => (i - 2) * 0.24 * _spread.value),
  ];

  void _toggle() => withSpring(
    Spring.bouncy,
    () => _spread.target = _spread.target == 1 ? 0.12 : 1,
  );

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: _toggle,
    child: Stack(
      alignment: Alignment.center,
      children: [
        for (final (i, photo) in _photos.indexed)
          MotionTransition(
            rotation: _angles[i],
            alignment: const Alignment(0, 3),
            child: _Card(photo),
          ),
      ],
    ),
  );
}

class const _Card(final Photo photo) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
    width: 118,
    height: 164,
    decoration: BoxDecoration(
      image: DecorationImage(image: photo.image, fit: BoxFit.cover),
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFFFFFFF), width: 4),
      boxShadow: const [
        BoxShadow(
          color: Color(0x33000000),
          blurRadius: 14,
          offset: Offset(0, 5),
        ),
      ],
    ),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

People interrupt animations all the time. They tap twice, close a menu that is still opening, or
catch a card on its way and throw it back. An `AnimationController` plays from a start to an end. When
the end changes halfway, you have to find out where the card is and how fast it goes, and start the
next animation from there.

Here you only say where something should be. A `MotionValue` is the number, offset or color you draw.
Set its `target` inside `withSpring` and it travels there from where it is, at the speed it has. The
widgets that draw it are told once a frame, and nothing rebuilds.

Tap the photos above while they move and they slow down, turn around and come back. Their code is
one value and one `withSpring`, with no `vsync`, no `Tween` and no `dispose`.

## When to use it

Reach for these libraries when

- a second tap can come before the first animation is over: whatever opens, selects or switches;
- a finger drags something and lets go of it;
- a layout changes and its children should slide to their new places;
- you build a control that should move like those of iOS.

For what plays once and nobody touches, such as a picture that fades in when it has loaded, Flutter's
own animations do well, and both kinds can share a screen.

The motion libraries ship inside `apple_liquid_glass` and stand on Flutter alone. They draw no glass,
so you can use them in an app that has none.

## Tap twice

Both dots below get the same taps. The upper one is an `AnimationController` with an ease-in-out
curve, the lower one a `MotionValue` on a spring, and each draws the line it has traveled.

*Recording: Two dots move up and down at the same taps and leave a line. The controller's line has a sharp corner at every tap; the spring's line bends through them.*

Every upright line is a tap. A corner in the curve is a speed that changed in no time.

```dart
late final _controller = AnimationController(
  vsync: this,
  duration: const Duration(milliseconds: 700),
);
late final _curved = CurvedAnimation(
  parent: _controller,
  curve: Curves.easeInOut,
);

final _value = MotionValue<double>(0);

void _toggle() {
  _controller.toggle();
  withSpring(
    const Spring(duration: 0.7, bounce: 0.3),
    () => _value.target = 1 - _value.target,
  );
}

@override
void dispose() {
  _curved.dispose();
  _controller.dispose();
  super.dispose();
}
```

A controller runs a progress from 0 to 1 along a curve. Reverse it halfway and the dot that was
going up is going down in the next frame, at the same speed. Start a new curve from there instead
and the dot stops dead first, since a curve has no idea how fast its value was moving. You see
either one as a small jolt.

A spring is a rule about where the value is, how fast it goes and where it should be. Change the
last of the three and the other two carry on. There is nothing to restart, so there is no corner.
[How motion runs](inside/motion) has the formula behind it.

## Animate a setState

A change of layout has no value to animate: a row is somewhere else after the build. Put
`withSpring` around the `setState`, a `MotionLayout` around the children and a key on each of them, and
every child slides from where it was drawn to where the new layout puts it. Without the
`MotionLayout` the rows jump as they always did: `withSpring` moves values and layouts that listen to
it, and no other widget.

*Recording: Items of a packing list are ticked off. Each one slides to the end of the list and the others close the gap.*

```dart
void _toggle(String thing) => withSpring(
  Spring.snappy,
  () => setState(() {
    if (!_packed.remove(thing)) _packed.add(thing);
  }),
);

@override
Widget build(BuildContext context) => MotionLayout(
  layoutBuilder: (context, rows) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: rows,
  ),
  children: [
    for (final packed in const [false, true])
      for (final thing in _things)
        if (_packed.contains(thing) == packed)
          _Row(
            thing,
            key: ValueKey(thing),
            packed: packed,
            onTap: () => _toggle(thing),
          ),
  ],
);
```

The spring belongs to the change, so the same list can shuffle on a bouncy spring in one place and
jump inside `withoutAnimation` in another. [Layouts that animate](motion/layout) has the grids and
the lazy lists.

## Hand over a finger's speed

A drag that ends has a speed too. Give it to the value before you send it home, and the release
looks like one movement:

```dart
InputRegion(
  interactions: [
    DragInteraction(
      onUpdate: (details) => offset.target = details.translation,
      onEnd: (details) {
        offset.velocity = details.velocity;
        withSpring(Spring.bouncy, () => offset.target = Offset.zero);
      },
    ),
  ],
  child: MotionTransition(offset: offset, child: card),
)
```

Outside of `withSpring` a new target applies at once, which is why the card stays under the finger
in `onUpdate`. `GestureDetector` works as well: any code that knows a speed can set
`MotionValue.velocity`.

## What replaces what

| With a controller | With a value |
| --- | --- |
| `AnimationController` in a `State` with a ticker mixin | `MotionValue`, anywhere |
| `Tween`, `ColorTween`, `CurvedAnimation` | the value has the type you draw |
| `forward`, `reverse`, `animateTo` | set `target` in `withSpring` or `withAnimation` |
| a status listener | `completion` of `withSpring`, which says whether the change came to rest |
| `AnimatedBuilder` | `MotionTransition`, `MotionDriven`, or a painter with `repaint: value` |
| `Interval` on one controller | `delay` of `withSpring` |
| `repeat` | a `KeyframeValue` with a `repeatCount` |
| `dispose` | nothing: a value no one listens to costs nothing |

You don't have to move an app over. `MotionValue` is a `ValueListenable`, so
`ValueListenableBuilder` takes it, and `asAnimation` turns a value of doubles into the
`Animation<double>` that Flutter's own transitions want:

```dart
FadeTransition(opacity: shown.asAnimation, child: card)
```

## One clock

All values of an app are stepped by one `MotionClock`. In each frame it moves everything that is
under way to the frame's time, tells the listeners, and only then does Flutter build, lay out and
paint. A selection that reads three values therefore sees all three at the same moment, and hears
once.

The clock runs after the frame's tickers. Old animations and new ones can share a screen, and both
arrive in the same frame. It asks for frames only while something moves; a screen at rest draws
nothing.

Time comes from the input. A change made in a callback of an `InputRegion` starts at the moment the
touch happened, a little before the frame that shows it, so that frame already has the movement
under way. [The clock](motion/clock) tells the rest.

Reduce Motion is part of the same machinery: an animation can carry a calmer one for people who ask
for it, and what comes and goes in a layout only fades. See [Reduce Motion](motion/reduce-motion).

## Import it

`package:apple_liquid_glass/apple_liquid_glass.dart` exports the names an app needs most:
`MotionValue`, `MotionSelection`, `Spring`, `withSpring`, `MotionTransition`, `MotionLayout` and a
few more. `TimingCurve`, `InputRegion`, `MotionScope`, `Motion` and the rest come with the motion
library, which you can import beside it or alone:

```dart
import 'package:apple_liquid_glass/motion.dart';
```

It is made of four parts, each a library you can also import by itself, and each builds only on those
above it:

| Library | What is in it |
| --- | --- |
| `motion/animation.dart` | springs, values, the clock, keyframes, scroll physics; no widgets |
| `motion/input.dart` | presses, drags, holds and what they report |
| `motion/widgets.dart` | the widgets that draw values, and `InputRegion` |
| `motion/presentation.dart` | what opens over a page: sheets, menus, zooms |

`motion/testing.dart` has a clock that you turn by hand. [Testing motion](testing/motion) shows
it in widget tests.

## Find your page

| You want to | Read |
| --- | --- |
| choose a spring, or understand one | [Springs and curves](motion/springs) |
| animate a value of any type | [MotionValue](motion/values) |
| move, scale, fade or blur a widget | [Transitions](motion/transitions) |
| reorder, insert and remove children | [Layouts that animate](motion/layout) |
| send one element from place to place | [Matched geometry](motion/matched) |
| roll numbers, swap text, animate icons | [Text, numbers and symbols](motion/text-and-symbols) |
| tie a header to a scroll view | [Moving with a scroll](motion/scroll) |
| let a finger drive it all | [Input regions](motion/input) |
| build a control of your own | [Build a control](motion/own-control) |
