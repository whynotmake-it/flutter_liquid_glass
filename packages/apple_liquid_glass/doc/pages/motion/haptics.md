---
title: Haptics
words: HapticFeedback, vibration
names: FlutterHapticPlayer, MotionHaptic, MotionHapticPlay, MotionHapticPlayer, MotionHapticScope
---

# Haptics

Play a tick, an impact or a notification for what a finger does, turn it off for a part of the app, and check it in a test.

*Recording: A strip of minutes slides under a glass lens as a finger drags it. Below, marks run to the left: a short one for each minute that passed the lens, and a tall one when the strip reaches zero.*

```dart
void _show(double x) {
  _x.target = _band.apply(x);
  final minutes = (-x / _apart).round().clamp(0, 12);
  if (minutes == _minutes) return;
  _minutes = minutes;
  final atEnd = minutes == 0 || minutes == 12;
  (atEnd ? MotionHaptic.rigidImpact : MotionHaptic.selection).play(context);
}
```

The marks under the strip are what the hand would feel: a tick for each minute, and one hard knock at
either end.

## Give a region its haptics

`InputRegion.feedback` maps what happened to a `MotionHaptic`, or to null for nothing. It runs only for
a finger, a mouse or a stylus. A key or a screen reader changes the value in silence. The `event` is one
the region's interactions raise, and the [input page](motion/input#write-a-gesture-of-your-own) lists
them.

```dart
InputRegion(
  interactions: _interactions,
  feedback: (event) => switch (event) {
    ActivationEvent() => MotionHaptic.lightImpact,
    LongPressStartEvent() => MotionHaptic.mediumImpact,
    _ => null,
  },
  child: const VentSwitch(),
)
```

An `InputZones` has the same callback with the part as its first argument. Glass controls bring their own
haptics, and their pages say which.

## Play one yourself

Where nothing raises an event, call `MotionHapticPlay.play` on the haptic, as the strip above does. It
needs the `context` to find out whether haptics are on and who plays them. It plays whenever you call it,
so leave it out of code that a key runs too.

On iOS the first haptic can arrive late, because the hardware has to wake up. `MotionHapticPlay.prepare`
does that ahead of time. A finger that lands on a region already readies `selection` and `lightImpact`,
so you need it for the others, such as a success at the end of a wait. On other systems it does nothing.

- `selection`: A selection change (UIKit `UISelectionFeedbackGenerator`), throttled to `selectionMinimumInterval`.
- `lightImpact`: A light impact (`UIImpactFeedbackGenerator.FeedbackStyle.light`).
- `mediumImpact`: A medium impact (`UIImpactFeedbackGenerator.FeedbackStyle.medium`).
- `heavyImpact`: A heavy impact (`UIImpactFeedbackGenerator.FeedbackStyle.heavy`).
- `softImpact`: A soft impact (`UIImpactFeedbackGenerator.FeedbackStyle.soft`).
- `rigidImpact`: A rigid impact (`UIImpactFeedbackGenerator.FeedbackStyle.rigid`).
- `success`: A success notification (`UINotificationFeedbackGenerator` success).
- `warning`: A warning notification (`UINotificationFeedbackGenerator` warning).
- `error`: An error notification (`UINotificationFeedbackGenerator` error).

Use `selection` for steps of a value, an impact for something that hits or lifts, and a notification for
a result. `play` takes an `intensity` from 0 to 1 for impacts, which iOS alone follows.

Ticks closer together than 0.04 s are dropped, `MotionHaptic.selectionMinimumInterval`, measured. A fast
drag over many steps feels like a buzz at that rate and doesn't queue up.

## Turn them off

A `MotionHapticScope` with `enabled: false` silences everything below it, `play` included. A scope further
down cannot turn it back on, so a setting in your app needs one place:

```dart
MotionHapticScope(
  enabled: settings.haptics,
  child: const HomePage(),
)
```

`MotionHapticScope.enabledOf` reads it, for the switch in your settings or a control that plays a sound
instead.

## Choose what plays them

A `MotionHapticPlayer` does the playing. Which one depends on what is above the control:

- **iOS under a `GlassScope`:** the system's own feedback generators, with every kind and intensity.
- **macOS under a `GlassScope`:** the Force Touch trackpad, while a finger rests on it. It has one
  pattern for `selection` and one for all the rest.
- **Everywhere else, and in tests:** `FlutterHapticPlayer`, which goes through Flutter's
  `HapticFeedback`. It plays soft impacts as light ones, rigid as heavy, and knows no intensity.

Give the scope a `player` to put your own in between. The strip above has one that draws the marks. This
one keeps a list and passes each haptic on to `inner`, such as a `const FlutterHapticPlayer()`:

```dart
class HapticLog(final MotionHapticPlayer inner) implements MotionHapticPlayer {
  final played = <MotionHaptic>[];

  @override
  void touchBegan() => inner.touchBegan();

  @override
  void prepare(MotionHaptic haptic) => inner.prepare(haptic);

  @override
  void play(MotionHaptic haptic, {double intensity = 1}) {
    played.add(haptic);
    inner.play(haptic, intensity: intensity);
  }
}
```

`player` wins over the platform's wherever the two scopes stand. `defaultPlayer` is the slot the platform
fills. Leave it alone in an app.

- `child`: `Widget`. The subtree the scope governs.
- `enabled`: `bool`, by default `true`. Whether the regions below play their haptics.
- `player`: `MotionHapticPlayer?`. What plays the haptics below, or null for the enclosing scope's: an app's player or a test's recorder. It wins over every `defaultPlayer`, above it or below.
- `defaultPlayer`: `MotionHapticPlayer?`. What plays the haptics below where no scope above names a `player`, or null for the enclosing scope's, `FlutterHapticPlayer` at the top: the platform's generators, which a platform layer such as `GlassScope` gives here.

## Test them

`MotionHapticRecorder` is a player that only writes down. Its `played` list has the haptics in order, and
its `events` have the touches and preparations too. `MotionHapticRecorder.clear` forgets them.

```dart
testWidgets('the switch taps back', (tester) async {
  final haptics = MotionHapticRecorder();
  await tester.pumpWidget(
    GlassTestApp(
      home: MotionHapticScope(
        player: haptics,
        child: GlassSwitch(value: false, onChanged: (on) {}),
      ),
    ),
  );

  await tester.tap(find.byType(GlassSwitch));
  await tester.settleMotion();
  expect(haptics.played, [MotionHaptic.lightImpact]);
});
```

## All names

- FlutterHapticPlayer: Plays haptics through Flutter's [`HapticFeedback`](https://api.flutter.dev/flutter/services/HapticFeedback-class.html): soft impacts as light ones, rigid as heavy ones, every impact at full intensity, nothing prepared.
- MotionHaptic: A haptic a control plays for an interaction event.
- MotionHapticPlay: Plays a `MotionHaptic` for a control.
- MotionHapticPlayer: What plays a control's haptics.
- MotionHapticScope: Turns the haptics of the input regions below it on or off, and gives them a `player`.
