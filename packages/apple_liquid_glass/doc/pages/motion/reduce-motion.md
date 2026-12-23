---
title: Reduce Motion
names: MotionTraits
---

# Reduce Motion

What grows calmer by itself when a person asks for less motion, and how to give your own movement a calmer version.

*Recording: Two copies of a parcel card come and go at the same taps. The left one drops in, turning and sharpening; under Reduce Motion the right one only fades.*

```dart
static const _arrival = LayoutPlanner.flip(
  animation: Spring(duration: 0.6, bounce: 0.35),
  insert: MotionPose(
    offset: Offset(0, -50),
    scale: 0.6,
    rotation: -0.3,
    blur: 10,
    opacity: 0,
  ),
  remove: MotionPose(offset: Offset(0, 40), scale: 0.8, opacity: 0),
);

Widget _slot({required bool reduceMotion}) => MotionTraitsOverride(
  reduceMotion: reduceMotion,
  child: MotionLayout(
    planner: _arrival,
    layoutBuilder: (context, children) =>
        Stack(alignment: Alignment.center, children: children),
    children: [
      const SizedBox(key: ValueKey('room'), width: 168, height: 130),
      if (_arrived) const _Parcel(key: ValueKey('parcel')),
    ],
  ),
);
```

Some people get dizzy or ill from things that fly, zoom and bounce, and turn on Reduce Motion in the
system settings. Both cards above run the same code. The one on the right stands under a
`MotionTraitsOverride` that says so.

## What happens on its own

- A child that enters or leaves a `MotionLayout` only fades, whatever else its pose asks for. The
  children that remain slide to their new places as before.
- `MotionContentTransition` and `MotionNumericText` fade in place, without blur, scale or roll.
- `Matched` elements don't fly across the page: one fades out in its place and the other in at its
  own. They still fly where the person turned Prefer Cross-Fade Transitions off.
- The widgets of this package switch to their own calm versions.

A plain `withSpring` keeps its spring. The library can't know whether your value moves a card across
the page or a thumb by twenty points, so that part is yours.

## Give an animation a calmer one

`Spring`, `TimingCurve` and `MotionSimulation` take a `reduced` animation. It stands in when the
setting is on:

```dart
const lift = Spring(bounce: 0.3, reduced: Spring.smooth);
const zoom = Spring(duration: 0.6, reduced: Spring.immediate);
```

Take the bounce out of small movements. Cut large ones and things that scale up toward the eye, and
let a fade carry the change:

```dart
withSpring(zoom, () => scale.target = 1);
withAnimation(const TimingCurve(duration: 0.25), () => opacity.target = 1);
```

`resolve` on any animation answers which of the two applies.

## Ask for the setting

`MotionTraitsOverride.of` returns the `MotionTraits` that hold at a place in the tree. Under a
`GlassScope` or a `MotionPlatformTraits` it rebuilds the widget when they change:

```dart
Widget build(BuildContext context) {
  final traits = MotionTraitsOverride.of(context);
  return traits.reduceMotion ? const StillCover() : const MovingCover();
}
```

`reduceMotion` is the setting, and `prefersCrossFade` the one under it, Prefer Cross-Fade
Transitions. A `GlassScope` asks iOS for the second. Where nothing reports it, it counts as on
whenever Reduce Motion is. A `MotionPose` answers `wornUnder` for the traits: itself, or its
opacity alone.

Inside a `Motion` class, `Motion.traits` is the same answer, filled in by the `MotionScope` that
holds the motion.

## Where it comes from

Flutter reports Reduce Motion on iOS and switched-off animations on Android and Linux. On macOS and
Windows it reports nothing.

A `GlassScope` follows what Flutter reports while the app runs, and on macOS and Windows it asks the
system itself. Windows is asked again when the app comes back to the front. In an app that uses the
motion libraries alone, put a `MotionPlatformTraits` around it, which follows what Flutter reports:

```dart
MotionPlatformTraits(child: MyApp())
```

`MotionTraits.platform` reads what Flutter reports now, without a context.

**A value on its own knows no context** A `MotionValue` that you keep in a `State` asks `MotionTraits.platform` at each change. An override
  around the widget doesn't reach it, and neither does Reduce Motion on macOS and Windows, so its
  animations don't switch to their `reduced` ones there. Let a `Motion` own the value and hold that
  in a `MotionScope`, or read `MotionTraitsOverride.of` and pick the animation yourself.

## Try it

You don't need the system settings to see it. Put an override around a page while you work on it:

```dart
MotionTraitsOverride(
  reduceMotion: true,
  child: page,
)
```

For values that no motion owns, set `MotionTraits.debugPlatformOverride` in a debug build. Both work
in a test too, and [Accessibility tests](testing/accessibility) has a matrix that covers the setting
for every page.

## Reference

### MotionTraits

- `reduceMotion`: `bool`, by default `false`. Whether motion values move on their animations' Reduce Motion alternatives (`MotionAnimation.reduced`): a change inside a transaction and a `MotionValue.retarget` alike.
- `prefersCrossFade`: `bool?`. Prefer Cross-Fade Transitions: a transition that would move a view from one place to another, such as a page's push or a matched identity's flight, cross-fades the two instead.

- MotionTraits: The motion preferences a motion honors.
