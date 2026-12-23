---
title: Text, numbers and symbols
names: AppearSymbolEffect, BounceSymbolEffect, BreatheSymbolEffect, ContentTransition, DisappearSymbolEffect, MotionContentTransition, MotionNumericText, MotionSymbol, MotionText, NumericRollDirection, NumericTextTransition, PulseSymbolEffect, RotateSymbolEffect, ScaleSymbolEffect, SymbolEffect, SymbolEffectDirection, SymbolEffectMotion, SymbolEffectOptions, SymbolEffectRepeat, WiggleSymbolEffect
---

# Text, numbers and symbols

Numbers that roll digit by digit, content that swaps in place, type that changes its weight, and icons that move.

*Recording: A stepper adds tickets, and the price rolls up digit by digit; taking some away rolls it back down. Digits that stay the same don't move.*

```dart
MotionNumericText(
  '\$${(_tickets * 48.5).toStringAsFixed(2)}',
  style: TextStyle(
    fontSize: 68,
    fontWeight: FontWeight.w700,
    letterSpacing: -2,
    color: resolved(GlassColors.label),
  ),
),
```

`MotionNumericText` takes a string. When you build it with another one, it finds what the two have in
common, keeps that and rolls the rest. A plain `setState` is enough: like everything on this page
that swaps one thing for another, it has a spring of its own.

## Roll a number

Format the number as you like, with a currency, separators and a unit; the widget only sees text.
What stands before and after the digits stays if both texts have it. The digits are matched from the
right, so units roll over units and tens over tens, and one that is the same in its column stays too.
The width slides along, and so does everything laid out around it.

The digits roll up when the number grows and down when it shrinks. To find out, the widget reads all
digits of a text as one number, with the first `.` among them as its decimal point. That goes wrong
for a clock that strikes one: `12:59` is 1259, `1:00` is 100, and the text rolls down. Set `roll`
yourself there:

- `up`: Counting up: a glyph comes in from below and goes out upward.
- `down`: Counting down: a glyph comes in from above and goes out downward.

```dart
MotionNumericText(
  time,
  style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
  roll: NumericRollDirection.up,
)
```

Tabular figures are digits that are all as wide as each other. With them the columns stand still
while they roll.

A new number may come before the last one has settled: the digits on their way finish while the new
ones set out. Inside `withSpring` the roll takes that spring, and `withoutAnimation` shows the
number at once. Under Reduce Motion the digits fade in place.

It draws a single line, without wrapping or an ellipsis, and digits on their way are drawn above and
below it, over whatever is there. Leave them some room.

`transition` changes the look of one glyph. `NumericTextTransition.roll` has its `travel`, a share of
the line height, its `blur` and its `scale`. `NumericTextTransition.fade` stays in place, and a
subclass can do anything with `poseAt`. It is asked for glyphs that come and for glyphs that go, and
for both `progress` runs from 0 to 1:

```dart
final class Flip extends NumericTextTransition {
  const Flip();

  @override
  MotionPose poseAt(
    double progress, {
    required bool incoming,
    required NumericRollDirection direction,
  }) {
    final away = incoming ? 1 - progress : progress;
    final turn = direction == NumericRollDirection.up ? 0.6 : -0.6;
    return MotionPose(
      rotation: away * (incoming ? turn : -turn),
      opacity: (1 - away).clamp(0, 1),
    );
  }
}
```

## Swap one thing for another

Wrap an icon, a label or a whole view in a `MotionContentTransition`. When the build passes a
different child, the old one goes, the new one comes, and the size slides from one to the other:

*Recording: A glass button says Download map, then Downloading, then Saved. Each label blurs into the next and the button changes its width with them.*

```dart
Widget _label() => MotionContentTransition(
  child: Row(
    key: ValueKey(_step),
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: [Icon(_steps[_step].$1, size: 22), Text(_steps[_step].$2)],
  ),
);
```

A child is a different one when its type or its key changed, the rule by which Flutter keeps a
widget's state. Two `Text`s without keys are the same child with new words, and nothing moves. Give
them keys.

Four transitions come ready:

| | |
| --- | --- |
| `ContentTransition.blurReplace` | blurs one into the other; what you get by default |
| `ContentTransition.fade` | fades one into the other in place |
| `ContentTransition.scale` | shrinks the old one a little as it fades and grows the new one from there, about an `alignment` |
| `ContentTransition.slide` | brings the new one in from an offset and sends the old one out the opposite way |

Extend `ContentTransition` and override `poseAt` for one of your own; `progress` works as for a
glyph above. If the content changes again before the swap is over, all of them carry on from where
they are.

A child that is on its way out keeps its state until it is gone, but takes no touches and isn't read
out. Under Reduce Motion the two fade into each other in place. Inside `withSpring` the swap runs on
that spring, otherwise on the widget's own `animation`.

## Change the type itself

`TextStyle` is a type a `MotionValue` can hold. Its size, weight, spacing, height and color move, and
`MotionText` draws it without a rebuild. A variable font is one file that holds every weight between
its lightest and its heaviest. If yours is one, name the axes in a `TextStyleMotionConverter` and the
letters change their shape steplessly:

*Recording: Three lines of a song. The one being sung grows large, heavy and white, and the one before goes back to small and gray.*

```dart
static const _quiet = TextStyle(
  fontSize: 24,
  height: 1.4,
  letterSpacing: 0,
  color: Color(0x66FFFFFF),
  fontVariations: [FontVariation.weight(450)],
);
static const _sung = TextStyle(
  fontSize: 32,
  height: 1.4,
  letterSpacing: -0.6,
  color: Color(0xFFFFFFFF),
  fontVariations: [FontVariation.weight(800)],
);

late final _styles = [
  for (final (i, _) in _lines.indexed)
    MotionValue(
      i == 0 ? _sung : _quiet,
      converter: const TextStyleMotionConverter(
        _quiet,
        variationAxes: ['wght'],
      ),
    ),
];
var _line = 0;

void _next() => withSpring(Spring.snappy, () {
  _line = (_line + 1) % _lines.length;
  for (final (i, style) in _styles.indexed) {
    style.target = i == _line ? _sung : _quiet;
  }
});
```

`fontWeight` moves in steps of 100, so without an axis the letters jump from weight to weight. What
the converter can't move, such as the `fontFamily`, it takes from the style you give it.

`MotionText` lays its paragraph out in every frame of a change of size or weight; a change of color
only paints. That is fine for a title and too much for a page of text. To grow a label by a few
percent, scale it with a `MotionTransition`.

## Bring an icon to life

`SymbolEffectMotion` plays effects on whatever stands inside a `MotionSymbol`: an answer to a tap, a
sign that something is going on, a call for attention. Their durations and sizes are measured on iOS.
The curves between, and how far the pulse dims, are approximations.

*Recording: Six icons, each playing its own effect: one bounces, one wiggles, one turns, one swells, one breathes and one pulses.*

```dart
final _motions = [for (final _ in _effects) SymbolEffectMotion()];
final _held = <int>{};

void _play(int i) {
  final motion = _motions[i];
  final t = motion.clock.now;
  final effect = _effects[i].$3;
  final endless = switch (effect) {
    BreatheSymbolEffect() || PulseSymbolEffect() => true,
    ScaleSymbolEffect() => true,
    _ => false,
  };
  if (endless && !_held.add(i)) {
    _held.remove(i);
    motion.removeAll(t);
  } else {
    motion.add(t, effect);
  }
}
```

```dart
final bell = SymbolEffectMotion();

void ring() => bell.add(bell.clock.now, const WiggleSymbolEffect());

Widget build(BuildContext context) =>
    MotionSymbol(motion: bell, child: icon);
```

| Effect | What the icon does | Use it when |
| --- | --- | --- |
| `BounceSymbolEffect` | swells by a quarter, dips below its size and settles in 0.7 s; with `down` it shrinks first | a tap did something: liked, added, saved |
| `WiggleSymbolEffect` | shakes sideways and dies down in 1 s; up and down with `horizontal: false` | it wants to be noticed: a bell, a wrong code |
| `RotateSymbolEffect` | makes one full turn in 2 s, either way | something was refreshed or is set in motion |
| `BreatheSymbolEffect` | grows by a fifth, holds and eases back, every 3 s | something is live: a recording, a call |
| `PulseSymbolEffect` | dims and returns, every 2 s | something is being waited for |
| `ScaleSymbolEffect` | grows by a quarter and stays so; with `down` it shrinks to half | it is held, picked or hovered |
| `DisappearSymbolEffect` | shrinks a little, fades out and stays away | it goes, and its place stays empty |
| `AppearSymbolEffect` | fades back in and grows to its size | it comes back after a Disappear |

Bounce and Scale take a `direction`. The first three and the last end by themselves. Breathe and
Pulse repeat, and Scale and Disappear hold, until you take them away. `remove` ends one kind, and
`removeAll` ends all that go on:

```dart
void answer() => bell.remove<BreatheSymbolEffect>(bell.clock.now);
```

A repeating effect finishes its cycle first, which for Breathe can be three seconds. The options say
how often an effect plays: `SymbolEffectRepeat.times` counts, and `SymbolEffectRepeat.forever` makes
a Bounce or a Wiggle go on until you remove it. `speed` makes it faster.

```dart
void ringTwice() => bell.add(
  bell.clock.now,
  const WiggleSymbolEffect(),
  options: const SymbolEffectOptions(repeat: SymbolEffectRepeat.times(2)),
);
```

Different effects run at the same time and add up. A second `BounceSymbolEffect` waits for the
first. A second Scale starts over from the full size, so remember whether you have added one, as the
board above does. `onComplete` runs when an effect has played, for one that holds when it has got
there, and hears `false` if it was cut short.

They play under Reduce Motion as well. Ask `bell.traits.reduceMotion` before you add one that only
decorates.

An effect that repeats draws every frame, and none while the icon is off the screen or in a hidden tab:
a `MotionSymbol` has a [`VisibleTickerMode`](motion/clock#stop-what-nobody-sees) inside. If an effect
ends out of sight, its `onComplete` runs when the icon is back.

The effects move the icon as a whole; for a look that isn't among them, drive a
[MotionTransition](motion/transitions) from values of your own, and to turn one icon into another use a
`MotionContentTransition`.

## Reference

### MotionNumericText

- `text`: `String`. The formatted text (`'$1,240'`, `'09:59'`, `'42%'`).
- `style`: `TextStyle?`. The text style, merged over the ambient [`DefaultTextStyle`](https://api.flutter.dev/flutter/widgets/DefaultTextStyle-class.html).
- `roll`: `NumericRollDirection?`. Which way the glyphs roll, or null to compare the old and new numbers: down when the new one is smaller.
- `animation`: `MotionAnimation`, by default `defaultAnimation`. The `MotionAnimation` a change made outside a transaction runs on.
- `transition`: `NumericTextTransition`, by default `const NumericTextTransition.roll()`. How glyphs come and go.
- `textDirection`: `TextDirection?`. The text direction; [`Directionality.of`](https://api.flutter.dev/flutter/widgets/Directionality/of.html) when null.
- `textScaler`: `TextScaler?`. The text scaling; [`MediaQuery.textScalerOf`](https://api.flutter.dev/flutter/widgets/MediaQuery/textScalerOf.html) when null.
- `locale`: `Locale?`. The locale for font selection; [`Localizations.maybeLocaleOf`](https://api.flutter.dev/flutter/widgets/Localizations/maybeLocaleOf.html) when null.
- `semanticsLabel`: `String?`. What screen readers read instead of `text`.

### MotionContentTransition

- `child`: `Widget`. The current child.
- `transition`: `ContentTransition`, by default `const ContentTransition.blurReplace()`. How children come and go.
- `animation`: `MotionAnimation`, by default `defaultAnimation`. The `MotionAnimation` a change made outside a transaction runs on.
- `alignment`: `AlignmentGeometry`, by default `Alignment.center`. Where children sit in this widget's sliding size.
- `clipBehavior`: `Clip`, by default `Clip.none`. Whether children are clipped to this widget's size.
- `hitPolicy`: `MotionHitPolicy`, by default `MotionHitPolicy.drawn`. Where an arriving child takes touches: by default where it is drawn.
- `semanticsPolicy`: `MotionSemanticsPolicy`, by default `MotionSemanticsPolicy.atRest`. When accessibility reads an arriving child: by default once it rests.

### MotionText

- `data`: `String`. The text string to display.
- `style`: `ValueListenable<TextStyle>`. The live text style listenable; merged over the ambient [`DefaultTextStyle`](https://api.flutter.dev/flutter/widgets/DefaultTextStyle-class.html).
- `textAlign`: `TextAlign?`. How the text is aligned horizontally; the ambient [`DefaultTextStyle`](https://api.flutter.dev/flutter/widgets/DefaultTextStyle-class.html)'s when null.
- `textDirection`: `TextDirection?`. The directionality of the text; defaults to [`Directionality.of`](https://api.flutter.dev/flutter/widgets/Directionality/of.html).
- `softWrap`: `bool?`. Whether the text breaks at soft line breaks; the ambient [`DefaultTextStyle`](https://api.flutter.dev/flutter/widgets/DefaultTextStyle-class.html)'s when null.
- `overflow`: `TextOverflow?`. How visual overflow is handled; the ambient [`DefaultTextStyle`](https://api.flutter.dev/flutter/widgets/DefaultTextStyle-class.html)'s when null.
- `maxLines`: `int?`. The most lines the text spans; the ambient [`DefaultTextStyle`](https://api.flutter.dev/flutter/widgets/DefaultTextStyle-class.html)'s when null.
- `locale`: `Locale?`. The locale for font selection; [`Localizations.maybeLocaleOf`](https://api.flutter.dev/flutter/widgets/Localizations/maybeLocaleOf.html) when null.
- `textScaler`: `TextScaler?`. Optional text scaling strategy; defaults to [`MediaQuery.textScalerOf`](https://api.flutter.dev/flutter/widgets/MediaQuery/textScalerOf.html).
- `semanticsLabel`: `String?`. Optional alternative semantics label for screen readers.

### MotionSymbol

- `motion`: `SymbolEffectMotion`. The `SymbolEffectMotion` scheduling effects for `child`.
- `child`: `Widget`. The symbol or icon widget to animate.
- `alignment`: `AlignmentGeometry`, by default `Alignment.center`. The pivot point for scale and rotation effects.

- AppearSymbolEffect: Shows a hidden symbol: it fades in as it grows to its size (`AppearSymbolEffect`).
- BounceSymbolEffect: Bounces the symbol once: it grows, or shrinks, and springs back to its size in 0.73 s (`BounceSymbolEffect`).
- BreatheSymbolEffect: Swells the symbol to 1.2 times its size and back, over and over, until the effect is removed (`BreatheSymbolEffect`).
- ContentTransition: How content of a `MotionContentTransition` looks while it comes in or goes out.
- DisappearSymbolEffect: Hides the symbol: it shrinks a little as it fades out and stays hidden (`DisappearSymbolEffect`).
- MotionContentTransition: Transitions whenever `child` changes identity (`Widget.canUpdate` is false, as with different `ValueKey`s): the old child leaves and the new one arrives through `transition`, each on a composited layer of its own, with no rebuild per frame.
- MotionNumericText: Shows numeric `text` that rolls digit by digit when it changes, as SwiftUI's `.contentTransition(.numericText(countsDown:))` does.
- MotionSymbol: Hosts a `SymbolEffectMotion` and puts its composed `MotionPose` on `child` through one `MotionTransition` layer, with no rebuild, layout or repaint per frame.
- MotionText: Displays `data` in a live [`ValueListenable<TextStyle>`](https://pub.dev/documentation/listen/latest/listen/ValueListenable-class.html) by updating the underlying `RenderParagraph` directly, without rebuilding any widgets per frame.
- NumericRollDirection: The way the glyphs of a number roll as it changes.
- NumericTextTransition: How a glyph of a `MotionNumericText` looks while it comes in or goes out.
- PulseSymbolEffect: Fades the symbol to `minOpacity` and back, over and over, until the effect is removed (`PulseSymbolEffect`).
- RotateSymbolEffect: Turns the symbol around once, clockwise or the other way, in 2.02 s (`RotateSymbolEffect`).
- ScaleSymbolEffect: Grows or shrinks the symbol and holds it so until the effect is removed (`ScaleSymbolEffect`).
- SymbolEffect: An SF Symbol-style animation effect played by `SymbolEffectMotion` and `MotionSymbol`.
- SymbolEffectDirection: Direction of a `BounceSymbolEffect` or `ScaleSymbolEffect`.
- SymbolEffectMotion: Pure motion engine scheduling and composing `SymbolEffect`s with UIKit's exact queueing, concurrent stacking, and completion semantics.
- SymbolEffectOptions: Playback options for a `SymbolEffect` added to `SymbolEffectMotion`.
- SymbolEffectRepeat: How many times a discrete or cyclic `SymbolEffect` plays.
- WiggleSymbolEffect: Shakes the symbol once, sideways or up and down, until it dies down after 0.97 s (`WiggleSymbolEffect`).
