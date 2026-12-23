---
title: Stepper
names: GlassStepper, GlassStepperBuilder, GlassStepperDetails, GlassStepperHalf, GlassStepperMetrics, GlassStepperPlatter, GlassStepperSign, GlassStepperStyle, RawGlassStepper
---

# Stepper

Raises or lowers a number by one step. Holding a sign repeats the step, and the longer it is held the faster it goes.

*Recording: Two taps on the plus of a stepper take the number beside it from 4 to 6, and two taps on the minus take it back. The digits roll.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart' show MotionNumericText;
import 'package:flutter/widgets.dart';

class const Servings({super.key}) extends StatefulWidget {
  @override
  State<Servings> createState() => _ServingsState();
}

class _ServingsState() extends State<Servings> {
  var _servings = 4.0;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 20,
    children: [
      GlassDefaultTextStyle(
        role: GlassTextRole.largeTitle,
        style: const TextStyle(fontWeight: FontWeight.w600),
        child: MotionNumericText('${_servings.round()}'),
      ),
      GlassStepper(
        value: _servings,
        min: 1,
        max: 12,
        semanticLabel: 'Servings',
        onChanged: (servings) => setState(() => _servings = servings),
      ),
    ],
  );
}
```

## Use it

`GlassStepper` has a minus, a plus and no number. You keep the `value`, show it where you like and
set it again in `onChanged`:

- `value` is a `double`. Round it where you show or store a count.
- `min` and `max` are the limits, 0 and 100 if you don't say.
- `step` is how much one tap adds, 1 by default.
- `semanticLabel` is what a screen reader calls the number.

A stepper suits a value people change by a few steps. For a wide range where the exact number matters
less, use a [`GlassSlider`](widgets/slider).

As on iOS, a stepper is a flat capsule and not glass, so it looks the same on every platform and
needs no `GlassScope`. It plays no haptic.

## Put it in a list

In a settings list the row says what the number is and shows it, and the stepper stands at the end:

*Recording: Two rows of a list: Water every 7 days, and Amount 0.5 liters, each with a stepper at its end. Taps change the numbers.*

```dart
GlassListRow(
  title: const Text('Water every'),
  detail: Text('${_days.round()} days'),
  accessories: [
    GlassListAccessory.custom(
      GlassStepper(
        value: _days,
        min: 1,
        max: 30,
        semanticLabel: 'Water every',
        semanticFormatterCallback: (days) => '${days.round()} days',
        onChanged: (days) => setState(() => _days = days),
      ),
    ),
  ],
),
```

`semanticFormatterCallback` turns the number into what a screen reader says. Without it the reader
hears "7", with it "7 days".

## Hold a sign down

*Recording: A finger holds the plus of an oven timer. The minutes climb from 10 every half second, then ten times a second. When it lifts, the text below says Oven set.*

```dart
GlassStepper(
  value: _minutes,
  max: 180,
  semanticLabel: 'Oven timer',
  onChangeStart: (_) => setState(() => _set = null),
  onChanged: (minutes) => setState(() => _minutes = minutes),
  onChangeEnd: (minutes) => setState(() => _set = minutes),
),
```

A held sign steps every half second. After six steps it goes ten times a second, and from the
twentieth on twenty times, so 100 steps take about eight seconds. Slide onto the other sign without
lifting, and the repeat goes on in the other direction.

Pass `autorepeat: false` and a touch is worth one step, however long it lasts.

A tap counts when the finger leaves the sign. A release outside the stepper adds no step.

### Act once the finger leaves

`onChanged` runs for every step. `onChangeStart` runs as a finger lands and `onChangeEnd` as it
leaves, once per touch, with the value at that moment. The oven above is set in `onChangeEnd`.

Keys and a screen reader step without a touch, so they call `onChanged` alone. If each step is
expensive, such as one your app sends to a server, wait in `onChanged` until the value rests:

```dart
GlassStepper(
  value: guests,
  semanticLabel: 'Guests',
  onChanged: (value) {
    setState(() => guests = value);
    saving?.cancel();
    saving = Timer(const Duration(milliseconds: 600), () => save(guests));
  },
)
```

## Stop at the limits

A sign that would go past a limit turns gray, and pressing it changes nothing. The check is on the
whole step: from 9 with a `step` of 2 and a `max` of 10, the plus is gray, and the value stays 9.

`wraps` lets the number run around instead. Past `max` it goes on from `min`, and the other way:

```dart
GlassStepper(
  value: hour,
  max: 23,
  wraps: true,
  semanticLabel: 'Hour',
  onChanged: (value) => setState(() => hour = value),
)
```

Without `onChanged` the stepper takes no touch, key or focus. As on iOS, it looks the same.

## Step through something else

`GlassStepper.custom` knows no number. It tells you which sign was pressed, and a null callback turns
that sign gray:

*Recording: A stepper with a chevron down and a chevron up walks through the pot sizes Small, Medium and Large. At either end one chevron turns gray.*

```dart
GlassStepper.custom(
  onDecrement: _at > 0 ? () => setState(() => _at--) : null,
  onIncrement: _at < _sizes.length - 1
      ? () => setState(() => _at++)
      : null,
  decrementIcon: const Icon(CupertinoIcons.chevron_down),
  incrementIcon: const Icon(CupertinoIcons.chevron_up),
  semanticLabel: 'Pot size, ${_sizes[_at]}',
  decrementSemanticLabel: 'Smaller',
  incrementSemanticLabel: 'Larger',
),
```

A screen reader has no value to read here, so put the current choice into `semanticLabel`, and name
both signs with `decrementSemanticLabel` and `incrementSemanticLabel`. `decrementIcon` and
`incrementIcon` work on the plain `GlassStepper` too.

## Change its colors and size

*Recording: A larger mint stepper with a mint divider. Each sign darkens its half while a finger holds it.*

```dart
Widget build(BuildContext context) => GlassStepper(
  value: _copies,
  semanticLabel: 'Copies',
  onChanged: (copies) => setState(() => _copies = copies),
  style: GlassStepper.styleFrom(
    backgroundColor: _mint.withValues(alpha: 0.2),
    foregroundColor: _mint,
    dividerColor: _mint.withValues(alpha: 0.5),
    metrics: GlassStepperMetrics.ios.copyWith(
      size: const Size(124, 44),
      dividerHeight: 28,
      signLength: 17,
      signThickness: 2.5,
    ),
  ),
);
```

`GlassStepper.styleFrom` builds a `GlassStepperStyle` from plain colors. In the style itself the
colors of the signs and the fill are a `WidgetStateProperty`, so they can depend on the state. For
every stepper of an app, put the style in `GlassThemeData.styles`.

`GlassStepperMetrics` is the size of the whole control and of what is drawn in it.
`GlassStepperMetrics.ios` is 94 x 32 points, and `copyWith` changes one field at a time. The halves,
the highlight and the focus ring follow `size`:

- `size`: `Size`. The stepper's box, split into its two halves.
- `dividerHeight`: `double`. The height of the line between the halves.
- `signLength`: `double`. The length of a sign's arms; iOS draws them a little longer at a limit and under Bold Text, and a look of another length scales those too.
- `signThickness`: `double`. The thickness of a sign's arms, thicker under Bold Text by iOS's share.
- `iconSize`: `double`. The size of an icon a half shows in place of its sign.

## Make it yours

Each level below keeps the touch, the repeat, the keys and the screen reader of the one before it.

As iOS draws it:

```dart
class const Servings({super.key}) extends StatefulWidget {
  @override
  State<Servings> createState() => _ServingsState();
}

class _ServingsState() extends State<Servings> {
  var _servings = 4.0;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 20,
    children: [
      GlassDefaultTextStyle(
        role: GlassTextRole.largeTitle,
        style: const TextStyle(fontWeight: FontWeight.w600),
        child: MotionNumericText('${_servings.round()}'),
      ),
      GlassStepper(
        value: _servings,
        min: 1,
        max: 12,
        semanticLabel: 'Servings',
        onChanged: (servings) => setState(() => _servings = servings),
      ),
    ],
  );
}
```

Style:

```dart
Widget build(BuildContext context) => GlassStepper(
  value: _copies,
  semanticLabel: 'Copies',
  onChanged: (copies) => setState(() => _copies = copies),
  style: GlassStepper.styleFrom(
    backgroundColor: _mint.withValues(alpha: 0.2),
    foregroundColor: _mint,
    dividerColor: _mint.withValues(alpha: 0.5),
    metrics: GlassStepperMetrics.ios.copyWith(
      size: const Size(124, 44),
      dividerHeight: 28,
      signLength: 17,
      signThickness: 2.5,
    ),
  ),
);
```

Your parts:

```dart
style: GlassStepperStyle(
  metrics: GlassStepperMetrics.ios.copyWith(size: const Size(150, 40)),
  builder: (context, details) {
    final ink = GlassDynamicColor.resolve(GlassColors.label, context);
    Widget sign(GlassStepperHalf half) => GlassStepperSign(
      half: half,
      details: details,
      color: ink,
      limitColor: ink.withValues(alpha: 0.3),
    );
    return GlassStepperPlatter(
      details: details,
      color: GlassDynamicColor.resolve(
        GlassColors.tertiarySystemFill,
        context,
      ),
      dividerColor: const Color(0x00000000),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          sign(GlassStepperHalf.decrement),
          GlassDefaultTextStyle(
            role: GlassTextRole.headline,
            child: MotionNumericText('${_guests.round()}'),
          ),
          sign(GlassStepperHalf.increment),
        ],
      ),
    );
  },
),
```

Raw:

```dart
Widget build(BuildContext context) => RawGlassStepper(
  value: _volume,
  max: 8,
  semanticLabel: 'Volume',
  onChanged: (volume) => setState(() => _volume = volume),
  metrics: GlassStepperMetrics.ios.copyWith(size: const Size(168, 52)),
  builder: (context, details) => GlassSurface(
    states: details.statesListenable,
    child: AnimatedSlide(
      duration: const Duration(milliseconds: 150),
      offset: switch (details.pressed) {
        GlassStepperHalf.decrement => const Offset(-0.04, 0),
        GlassStepperHalf.increment => const Offset(0.04, 0),
        null => Offset.zero,
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 7,
        children: [
          for (var bar = 1; bar <= 8; bar++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 7,
              height: 10.0 + 2.5 * bar,
              decoration: BoxDecoration(
                color: Color.fromRGBO(255, 255, 255, bar > _volume ? 0.3 : 1),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    ),
  ),
);
```

`GlassStepperStyle.builder` replaces the look inside a `GlassStepper`, so it can live in the theme.
`RawGlassStepper` has no look and asks you for one. It has a `RawGlassStepper.custom` as well. Both
call the same `GlassStepperBuilder` with a `GlassStepperDetails`:

- `pressed`: `GlassStepperHalf?`. The half a finger holds, or null.
- `canDecrement`: `bool`. Whether a step down stays at or above the minimum.
- `canIncrement`: `bool`. Whether a step up stays at or below the maximum.
- `states`: `Set<WidgetState>`. The states the stepper is in.
- `metrics`: `GlassStepperMetrics`. The stepper's geometry: its box is `GlassStepperMetrics.size`.
- `statesListenable`: `ValueListenable<Set<WidgetState>>?`. The stepper's states as they change, or null for a look that shows neither focus nor hover: a builder hands it to the `GlassSurface` of the halves, whose renderer then draws the focus ring and the hover response.

The builder runs when a half is pressed or let go, when a limit is reached and when the stepper
rebuilds. The two halves are where the finger finds them whatever you draw: each is half of
`GlassStepperMetrics.size`, and `GlassStepperHalf.rectIn` gives you its rectangle. The icons you
passed to the stepper don't reach the builder.

The stock look is two parts, and your builder may keep either:

- `GlassStepperPlatter` is the capsule with the divider and the highlight of the held half.
- `GlassStepperSign` is one minus or plus. It turns to `limitColor` at the limit and gets thicker
  under Bold Text.

## Accessibility

- **Screen reader.** The stepper is one adjustable node with its value: a swipe up or down steps it.
  The two signs are buttons inside, called "Decrement" and "Increment" in the app's language.
- **Keys.** The stepper is one Tab stop. The arrow toward the plus and the up arrow add a step, the
  other two take one away, and Home and End go to the limits. Space and Enter do nothing.
- **Mouse.** Hovering shades the whole stepper, in `hoverColor`.
- **Right to left.** The minus is on the right, and the left arrow adds.
- **Touch.** The stepper is 32 points high, but takes a finger 6 points above and below it too, as far
  as the parent leaves that room.
- **Bold Text and Increase Contrast.** One makes the signs thicker, the other the fill stronger.

## Test it

`apple_liquid_glass_test` taps the plus, or the half you name, on either reading direction:

```dart
testWidgets('the minus takes a guest away', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: BookingPage()));
  await tester.stepGlassStepper(
    find.byType(GlassStepper),
    half: GlassStepperHalf.decrement,
  );
  expect(find.text('1 guest'), findsOneWidget);
});
```

## Reference

- `value`: `double`. The value.
- `onChanged`: `ValueChanged<double>?`. Called with the new value when the user steps; null disables the stepper.
- `onChangeStart`: `ValueChanged<double>?`. Called with the value when a finger comes down on a half that can step.
- `onChangeEnd`: `ValueChanged<double>?`. Called with the value the touch left when it lifts from a half.
- `min`: `double`, by default `0`. The lowest value.
- `max`: `double`, by default `100`. The highest value.
- `step`: `double`, by default `1`. How much one step changes the value.
- `wraps`: `bool`, by default `false`. Whether a step past one limit goes on from the other.
- `autorepeat`: `bool`, by default `true`. Whether a held half repeats.
- `style`: `GlassStepperStyle?`. The look, over the theme's and the stepper's defaults.
- `decrementIcon`: `Widget?`. What the decrement half shows in place of its minus, usually an [`Icon`](https://api.flutter.dev/flutter/widgets/Icon-class.html), as UIKit's `setDecrementImage` sets it; it takes the glyph's color, tertiaryLabel at the limit, and the style's `GlassStepperMetrics.iconSize`, 17 points on iOS.
- `incrementIcon`: `Widget?`. What the increment half shows in place of its plus; see `decrementIcon`.
- `decrementSemanticLabel`: `String?`. What screen readers announce for the minus half.
- `incrementSemanticLabel`: `String?`. What screen readers announce for the plus half.
- `semanticFormatterCallback`: `String Function(double value)?`. Formats the value each half announces.
- `semanticLabel`: `String?`. What accessibility reads for the stepper.
- `statesController`: `WidgetStatesController?`. Where the stepper publishes its states, or null for its own.
- `focusNode`: `FocusNode?`. The stepper's focus node, or null for its own.
- `autofocus`: `bool`, by default `false`. Whether the stepper takes focus when it first appears.

What `GlassStepperStyle` holds:

- `backgroundColor`: `WidgetStateProperty<Color?>?`. The fill of each half; by default UIStepper's.
- `foregroundColor`: `WidgetStateProperty<Color?>?`. The minus and plus glyphs; label by default.
- `dividerColor`: `Color?`. The line between the halves; tertiaryLabel by default.
- `focusColor`: `Color?`. The ring around a stepper focused from the keyboard; null derives it from systemBlue as Flutter's Cupertino controls do, and a transparent color draws none.
- `hoverColor`: `Color?`. What a mouse over the stepper fills under its halves; null for half the darkening of a held half, and a transparent color shows none.
- `metrics`: `GlassStepperMetrics?`. The stepper's geometry: its box, its divider and its signs; null leaves it to the theme, then iOS's (`GlassStepperMetrics.ios`).
- `builder`: `GlassStepperBuilder?`. Builds the stepper's look in place of the default one; the stepper then ignores the colors.

- GlassStepper: An iOS 27 stepper: a capsule of minus and plus halves that step a value between `min` and `max`.
- GlassStepperBuilder: Builds a glass stepper from `details`; it runs again when the held half or the states change.
- GlassStepperDetails: What a `GlassStepperBuilder` builds a stepper from.
- GlassStepperHalf: A half of a stepper.
- GlassStepperMetrics: The geometry of a stepper: its box, the line between its halves and its signs; iOS's by default.
- GlassStepperPlatter: The platter of a glass stepper, a part of its look a raw stepper's builder may keep: a capsule of `color` split by a `dividerColor` line `GlassStepperMetrics.dividerHeight` tall (24 points on iOS), the half a finger holds shaded, with the stepper's focus ring and hover response, and `child`, the halves' content, over it.
- GlassStepperSign: The sign of one half of a glass stepper, a part of its look a raw stepper's builder may keep: a minus for `GlassStepperHalf.decrement` and a plus for `GlassStepperHalf.increment` in `color`, or in `limitColor` and a little longer where the half's step would pass a limit; thicker under Bold Text.
- GlassStepperStyle: The look of a `GlassStepper`, like Flutter's `ButtonStyle`.
- RawGlassStepper: A stepper with the behavior of iOS 27's `UIStepper` and no look of its own: `builder` decides how it looks.
