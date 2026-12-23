---
title: Velocity, projection and follow
names: FollowInteraction, PanVelocityTracker, PointerFollower, Projection, ProjectionDirection, ProjectionExit, RubberBand
---

# Velocity, projection and follow

Follow a finger, resist past an end, and work out from the speed of a release where the thing you let go should land.

*Recording: A small video window in a glass frame floats over a coast. A finger flicks it left and it flies to the bottom left corner, then up to the top right, then a slow drag brings it back to the bottom right.*

```dart
late final List<Interaction> _interactions = [
  DragInteraction(
    onStart: (drag) => _grabbed = _place.value,
    onUpdate: (drag) => _place.target = _grabbed + drag.translation,
    onEnd: (drag) => _throw(drag.velocity),
    onCancel: (t) => _throw(Offset.zero),
  ),
];

void _throw(Offset velocity) {
  final from = _place.value;
  final lands = Offset(
    Projection.normal.landing(from.dx, velocity.dx),
    Projection.normal.landing(from.dy, velocity.dy),
  );
  _place.velocity = velocity;
  withSpring(
    const Spring(duration: 0.55, bounce: 0.2),
    () => _place.target = _nearestCorner(lands),
  );
}
```

## Let a throw decide

A finger that lets go of a moving window has already said where it should go. `Projection` works that
out: it adds the velocity, times a number of seconds, to where the window is. Settle on the stop nearest
that point and not the one nearest the finger, and a short flick crosses the whole screen.

The two ready ones come from the two rates at which an iOS scroll view slows down:

| | Looks ahead | For |
| --- | --- | --- |
| `Projection.normal` | 0.499 s | A free throw, such as the window above. A real scroll view stops about 5 points sooner. |
| `Projection.fast` | 0.099 s | A short, firm step: a sheet's detents, a page that a drag dismisses, a slider with stops |

`Projection.landing` gives the point. For a row of stops, `Projection.stopIndexFor` gives the index:

```dart
void _release(DragInteractionDetails drag) {
  final stop = Projection.fast.stopIndexFor(
    _height.value,
    -drag.velocity.dy,
    _detents,
    stepVelocity: 1000,
  );
  _height.velocity = -drag.velocity.dy;
  withSpring(Spring.snappy, () => _height.target = _detents[stop]);
}
```

`stepVelocity` settles the case where a quick flick is too short to reach the next stop. From that
speed on it goes one stop further anyway, because a flick that ends where it began feels broken. List the
stops in ascending order for this. An empty list throws.

- `lookahead`: `double`. How many seconds of the release velocity the landing adds.
- `minDistance`: `double`, by default `0`. The shortest projected travel that counts.
- `minSpeed`: `double`, by default `0`. The slowest release, in units a second, that projects at all.

`Projection.copyWith` changes one of them on a ready projection.

## Close it or bring it back

A card dragged down either leaves or returns. A `ProjectionExit` is that line, and `Projection.exitFor`
tells you whether the release crosses it:

```dart
bool _leaves(DragInteractionDetails drag) =>
    Projection.fast.exitFor(drag.translation.dy, drag.velocity.dy, const [
      ProjectionExit(threshold: 200, flickVelocity: 1000),
    ]) !=
    null;
```

The threshold is compared with the landing. `flickVelocity` is a speed that leaves no matter where it
lands. Pass several exits, each with its own `ProjectionDirection`, and you get back the first that the
release takes: up for one thing, down for another.

- `threshold`: `double`. The landing past which the release exits.
- `direction`: `ProjectionDirection`, by default `ProjectionDirection.forward`. The direction of the exit along the axis.
- `flickVelocity`: `double?`. The speed in `direction` that exits wherever the release lands; none when null.

## Resist past an end

*Recording: A glass card is dragged right, then left. Two bars above it show the finger's travel and the card's. Up to a line at 60 points they match. Past it the finger goes on to 200 and the card slows down.*

```dart
static const _band = RubberBand(-60, 60, dimension: 120);

late final List<Interaction> _interactions = [
  DragInteraction(
    axis: Axis.horizontal,
    onUpdate: (drag) {
      _finger.target = drag.translation.dx;
      _card.target = _band.apply(drag.translation.dx);
    },
    onEnd: (drag) => _home(),
    onCancel: (t) => _home(),
  ),
];
```

A drag that stops dead at its end feels like a failure. A `RubberBand` lets it go on and shows less and
less of it. Inside `min` and `max` it changes nothing. Past an end the first point shows 55 % of itself,
`RubberBand.defaultCoefficient`, measured, and the rest approaches `dimension` without ever reaching
it.

`RubberBand.apply` is the way in. `RubberBand.invert` is the way back, for a finger that grabs a value
while it is out on the band:

```dart
void _grab(PointerDownInput input) {
  _start = input.position.dx;
  _raw = _band.invert(_x.value);
}

void _follow(PointerMoveInput input) =>
    _x.target = _band.apply(_raw + input.position.dx - _start);
```

Without the inverse the card jumps inward at the touch, since its shown place would be resisted a second
time. `RubberBand.overshoot` gives only the part past the end, for a stretch or a shadow that grows with
the pull. An end at `double.infinity` never resists.

- `min`: `double`. The lower end; `double.negativeInfinity` for none.
- `max`: `double`. The upper end; `double.infinity` for none.
- `dimension`: `double`. How far past an end a raw position can ever show.
- `coefficient`: `double`, by default `defaultCoefficient`. The slope at the edge.

## Follow a finger without taking it

A `DragInteraction` decides that a touch is a drag. Some looks should only watch: a glow under the
finger, a button that leans toward it. A `PointerFollower` gets every input from the moment of contact,
and a `FollowInteraction` feeds it. It claims nothing, so put it beside the gesture that does. Once that
gesture is recognized, the follower is cancelled with the rest of the region. Give it
`InteractionRole.observer` as its role to follow the finger to the end.

```dart
late final List<Interaction> _interactions = [
  FollowInteraction(_glow),
  PressInteraction(onTap: (t) => _open()),
];
```

A press is recognized at the release. List the follower before it, as here, and it hears `up`. After the
press it hears `cancel`. The follower itself is a motion that takes the inputs:

```dart
final class GlowMotion() extends Motion implements PointerFollower {
  late final place = own(MotionValue(Offset.zero));
  late final glow = own(Presence(openAnimation: Spring.smooth));

  @override
  void down(PointerDownInput input) {
    advance(input.time);
    place.snap(input.time, input.position);
    glow.open(input.time);
  }

  @override
  void move(PointerMoveInput input) {
    advance(input.time);
    place.snap(input.time, input.position);
  }

  @override
  void up(PointerUpInput input) => _fade(input.time);

  @override
  void cancel(PointerCancelInput input) => _fade(input.time);

  @override
  void hover(PointerHoverInput input) {}

  void _fade(double t) {
    advance(t);
    glow.leave(t);
  }
}
```

A [`Presence`](motion/transitions) holds how far the glow has come in, and
[Motions](motion/motions) says how a class owns its values. The follower hears the touch at once, even in
a scroll view that holds a press back. That is why a glass button in a list swells under the finger
before it is pressed.

## The speed of a release

`PointerUpInput.velocity` and `DragInteractionDetails.velocity` come from a `PanVelocityTracker`: a
fifth of the speed of the last move and four fifths of the move before it, measured. Nothing decays while
the finger rests. A finger that stops and then lifts reports the speed of its last moves, so check
`PointerUpInput.heldStill`, which is true after 40 ms without a move, where a rest should mean "put it
here".

Use the tracker yourself when positions come from somewhere else:

```dart
final tracker = PanVelocityTracker()
  ..addPosition(0, Offset.zero)
  ..addPosition(0.008, const Offset(6, 0))
  ..addPosition(0.016, const Offset(14, 0));
final speed = tracker.velocity.dx; // 800, in points per second
```

## All names

- FollowInteraction: Feeds one pointer at a time to `follower`, and the hover, as they come; it claims nothing.
- PanVelocityTracker: The velocity a touch releases at, as UIKit's pan recognizer reports it: a fifth of the velocity of its last move and four fifths of the move before, each move's distance over its time.
- PointerFollower: What follows one touch as it goes: a press body, a lens, a slider's knob, a menu's card.
- Projection: Where a release lands and what it does there: the position plus the velocity times `lookahead`, an exit it takes (a sheet's dismiss, a page's pop) or the stop it settles on.
- ProjectionDirection: Direction along an axis in which a `ProjectionExit` triggers.
- ProjectionExit: A way out of a release: a landing past `threshold` in `direction`, or a flick that way faster than `flickVelocity`.
- RubberBand: A range that resists past its ends: a raw position drawn beyond `min` or `max` shows only part of the way, `x * d * c / (d + c * x)` past the edge for an overshoot `x`.
