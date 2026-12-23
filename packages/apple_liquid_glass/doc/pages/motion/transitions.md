---
title: Transitions
words: AnimatedSwitcher, AnimatedOpacity, FadeTransition
names: MotionHitPolicy, MotionPose, MotionSemanticsPolicy, MotionTransition, MotionTransitionLayer, MotionVisibility, Presence, PresenceStatus, RectVelocityTransform, SourceGeometryTransform, debugDrawnClocks
---

# Transitions

Move, scale, turn, fade and blur a widget from motion values, with no build, layout or repaint while it moves.

*Recording: A tap on React sends five round reactions up over a photo one after another. They grow, turn upright and sharpen, and go back the same way at the next tap.*

```dart
static const _hidden = MotionPose(
  offset: Offset(0, 46),
  scale: 0.2,
  rotation: -0.9,
  blur: 8,
  opacity: 0,
);

final _presences = [
  for (final _ in _icons)
    Presence(
      openAnimation: const Spring(bounce: 0.45),
    ),
];

late final _poses = [
  for (final presence in _presences)
    presence.select(
      (presence) => MotionPose.lerp(
        _hidden,
        MotionPose.identity,
        presence.progress,
      )!.wornUnder(presence.traits),
    ),
];
var _open = false;

void _toggle() {
  _open = !_open;
  final t = _presences.first.clock.now;
  for (final (i, presence) in _presences.indexed) {
    presence.turn(t, shown: _open, delay: _open ? i * 0.045 : 0);
  }
}
```

`MotionTransition` draws its child with an offset, a scale, a rotation, an opacity and a blur, each
from a listenable you give it. While they move, it updates the layer the child is painted in and
nothing else. The child isn't built, laid out or painted again, so a card full of text moves as
cheaply as an icon. Use it where Flutter has `FadeTransition`, `ScaleTransition` and
`SlideTransition`, and wherever a spring moves more than one of those at a time.

## Move a widget

Give it the properties that change and leave out the rest. A property that isn't set, or stands at
its neutral value, costs nothing: an opacity of 1 makes no opacity layer.

```dart
MotionTransition(
  offset: place,
  scale: lift,
  opacity: shown,
  child: card,
)
```

Scale and rotation turn about `alignment`, the center unless you say so. `rotation` is in radians,
`blur` is a sigma in logical pixels. `translateX` and `translateY` add to the offset, and `scaleX`
and `scaleY` to the scale, for a drag along one axis with a value of its own.

Any `ValueListenable` will do: a `MotionValue`, a `MotionSelection` that works one out from several,
a `KeyframeValue`, an `Animation` of Flutter's own. Blur is the one property to be careful with: the
GPU filters the child again in every frame in which the sigma isn't 0.

## Put a look in one value

A `MotionPose` is an offset, a scale, a rotation, an opacity and a blur together. Describe how
something looks while it is away, and let `MotionPose.lerp` find everything between that and
`MotionPose.identity`, where the widget looks as built. The reactions above do it with one hidden
pose for five icons.

`offsetFraction` moves by a share of the child's own size, so `Offset(0, 1)` is one height down
whatever the height is. `compose` puts one pose on top of another: moves and turns add, scales and
opacities multiply, and blurs combine. A `MotionTransition` given a `pose` and single values wears
both that way.

A pose doesn't know about Reduce Motion. `wornUnder` answers what is left of it for a person who
asked for less, which is the opacity, and the reactions pass every pose through it.

## Know whether it is there

What comes and goes has four states, and the interesting bugs live in the two between. `Presence`
keeps them for you: `open` and `leave` send its `progress` to 1 and to 0, from wherever it is, each
on an animation of its own. `turn` picks one of the two:

```dart
final presence = Presence(
  openAnimation: Spring.bouncy,
  leaveAnimation: Spring.smooth,
);
var open = false;

void toggle() {
  open = !open;
  presence.turn(presence.clock.now, shown: open);
}
```

Its commands take the time first. Without a `leaveAnimation` it leaves on the `openAnimation`. Under
Reduce Motion both give way to their calmer alternatives, if they have one: see
[Reduce Motion](motion/reduce-motion).

`status` names the state:

- `hidden`: At rest at 0.
- `opening`: Heading to 1.
- `shown`: At rest at 1.
- `leaving`: Heading to 0.

`isShown` and `isHidden` are true only once it has come to rest. A toggle that asks `isShown` ignores
a tap while the thing is still opening, which is why the one above keeps a `bool`. What they are good
for is building something only while there is something to see:

```dart
late final gone = presence.select((presence) => presence.isHidden);

Widget build(BuildContext context) => ValueListenableBuilder(
  valueListenable: gone,
  builder: (context, gone, _) => gone ? const SizedBox.shrink() : panel,
);
```

This builds twice in a whole visit, once as the panel comes and once when it has left.

`progress` runs past 1 on a bouncy spring, which is what a scale wants. `opacity` is the same number
kept from 0 to 1. For a gesture that pulls the thing out by hand, `hold` puts the progress under the
finger. It doesn't decide where the thing ends: when the finger lifts, pass its speed on with
`setVelocity` and call `open` or `leave`. `snap` skips the animation.

`Presence` is a `Motion`, so a larger one can own it: see
[Motions as pure classes](motion/motions).

## Let the neighbors make room

`width` and `height` are different. They take part in the layout of the parent, which moves the
siblings in every frame:

*Recording: A boarding pass opens at a tap and shows its bar code, pushing the two lines below it down. A second tap closes it.*

```dart
final _height = MotionValue<double>(70);
late final _details = MotionSelection(
  () => Ramp.fraction(_height.value, 90, 190),
);

void _toggle() => withSpring(
  Spring.snappy,
  () => _height.target = _height.target == 70 ? 190 : 70,
);

@override
Widget build(BuildContext context) => Column(
  mainAxisSize: MainAxisSize.min,
  spacing: 10,
  children: [
    GestureDetector(
      onTap: _toggle,
      child: MotionTransition(
        height: _height,
        borderRadius: BorderRadius.circular(20),
        child: _Pass(details: _details),
      ),
    ),
    const _Stub('Gate opens at 18:05'),
    const _Stub('Seat 14A, window'),
  ],
);
```

A `MotionValue` knows where it is going, so the child is laid out once, at that size, and clipped to
the size the value has now, with `borderRadius` for the corners of the clip. Any other listenable
only knows its present value, and the child is laid out at it in every frame.

What shrinks is laid out small from the start, while the clip is still large. The pass above keeps
its full height in an `OverflowBox` and lets the clip cut it.

Width and height are the one part of a transition that costs a layout per frame. For a change of a
whole layout, or a child whose size you don't know, use a [MotionLayout](motion/layout).

## Touches and screen readers

While it moves, the child takes touches where it is drawn. `hitPolicy` changes that:

- `drawn`: Where it is drawn, as `RenderTransform` hits its child: a press lands on what is under the finger.
- `model`: Where its values head: the place and look it rests at once they arrive, as UIKit hit-tests a view's model layer while it animates. A value with no target of its own, such as a selection, counts where it is drawn.
- `none`: Nowhere until it rests, and a press where it is drawn reaches nothing under it either, as UIKit drops a touch on a view that animates without `allowUserInteraction`. Its ancestors still hear it, as they hear a press an `AbsorbPointer` takes.

A screen reader hears of the child once it has come to rest, so its focus doesn't chase a moving
frame; `semanticsPolicy` can ask for every frame. A child whose opacity has gone to 0 is left out for
screen readers, and under one percent it takes no touches. You don't have to unmount it for that.

Inside a muted `TickerMode`, such as a page under another one, the child stays as it is and catches
up when the page comes back.

## Show and hide in place

`MotionVisibility` turns a subtree on and off from a `ValueListenable<bool>`. The child stays built
and laid out, with its state, and a change costs a paint. Choose it over an `if` in the build when
the thing flips often, such as a clear button in a field:

```dart
MotionVisibility(
  visible: hasText,
  child: const ClearButton(),
)
```

Hidden, it isn't painted, read or touched. Each has a switch: `maintainPaint`,
`maintainInteractivity` and `maintainSemantics`. The child keeps its place in the layout, a text
field in it keeps the focus, and its animations run on. It switches at once; to fade, use a
`MotionTransition` with an `opacity`.

## Drive more than a layer

Paddings, colors and decorations aren't part of a layer. [MotionDriven](motion/values#draw-it)
updates them on the render object that draws them.

A render object of your own can wear the same looks through a `MotionTransitionLayer`: `update` it
with a transform, a clip, an opacity and a blur, and it makes only the engine layers it needs.
`SourceGeometryTransform` and `RectVelocityTransform` carry a rectangle and its speed through such a
transform, for a flight that starts in one coordinate space and ends in another.

## Reference

### MotionTransition

- `offset`: `ValueListenable<Offset>?`. The translation of the child.
- `translateX`: `ValueListenable<double>?`. A horizontal translation added to `offset`.
- `translateY`: `ValueListenable<double>?`. A vertical translation added to `offset`.
- `scale`: `ValueListenable<double>?`. A uniform scale about `alignment`.
- `scaleX`: `ValueListenable<double>?`. A horizontal scale about `alignment`, on top of `scale`.
- `scaleY`: `ValueListenable<double>?`. A vertical scale about `alignment`, on top of `scale`.
- `rotation`: `ValueListenable<double>?`. A rotation about `alignment`, in radians.
- `alignment`: `AlignmentGeometry`, by default `Alignment.center`. The pivot point for `scale`, `scaleX`, `scaleY`, and `rotation`.
- `opacity`: `ValueListenable<double>?`. The opacity, from 0 to 1.
- `blur`: `ValueListenable<double>?`. The blur sigma, in logical pixels.
- `pose`: `ValueListenable<MotionPose>?`. A whole look, worn on top of the single values; its pivot is `alignment` and its `offsetFraction` is of this widget's size.
- `width`: `ValueListenable<double>?`. The width this widget takes in its parent's layout.
- `height`: `ValueListenable<double>?`. The height this widget takes in its parent's layout.
- `borderRadius`: `BorderRadius?`. The corners of the clip, which applies when this is set or when `width` or `height` size the widget.
- `hitPolicy`: `MotionHitPolicy`, by default `MotionHitPolicy.drawn`. Where the child takes touches while its values move: by default where it is drawn, as `RenderTransform` hits its child. Under `MotionHitPolicy.model` a `MotionValue` counts at its target; any other listenable, a selection of one included, counts where it is drawn.
- `semanticsPolicy`: `MotionSemanticsPolicy`, by default `MotionSemanticsPolicy.atRest`. When accessibility reads the child while its values move: by default once they rest.
- `child`: `Widget?`. The widget below this widget in the tree.

### MotionPose

- `offset`: `Offset`. A move, in logical pixels.
- `offsetFraction`: `Offset`. A move in fractions of the content's own size, added to `offset`: `Offset(0, -1)` moves content up by its height.
- `scale`: `double`. A uniform scale about the pivot.
- `rotation`: `double`. A turn about the pivot, in radians.
- `opacity`: `double`. The opacity, from 0 to 1.
- `blur`: `double`. The blur sigma, in logical pixels.
- `isIdentity`: `bool`. Whether this pose changes nothing.

- MotionHitPolicy: Where content that moves takes touches while it moves.
- MotionPose: How a piece of content looks at one moment of a motion: moved, scaled and turned about a pivot of its own box, faded and blurred.
- MotionSemanticsPolicy: When accessibility reads content that moves.
- MotionTransition: Moves, scales, rotates, fades, blurs, clips and sizes its child from listenable values without building, laying out or repainting the child.
- MotionTransitionLayer: The composited layer of a box that draws its child where a motion puts it: one layer that adds a transform, a clip, an opacity and a blur to the scene, each only while it is not identity, and keeps each engine layer for retained rendering.
- MotionVisibility: Shows or hides [`child`](https://api.flutter.dev/flutter/widgets/SingleChildRenderObjectWidget/child.html) as a listenable value changes, without building.
- Presence: A progress from 0 (hidden) to 1 (shown) on an open animation and a leave animation, turning from where it stands, a spring with its velocity.
- PresenceStatus: Where a `Presence` stands.
- RectVelocityTransform: A `RectVelocity` in the coordinates of a transform.
- SourceGeometryTransform: A `SourceGeometry` in the coordinates of a transform.
- debugDrawnClocks: The clocks of the motions `box` draws its child from now, when it draws its child where a motion puts it: a `MotionTransition`, a child of a `MotionContentTransition`, an item of a `MotionLayout` or a `SliverMotionList`, or a `Matched` while the identity flies into it or cross-fades into or out of it. Any other render object answers none, as does every one in a release build.
