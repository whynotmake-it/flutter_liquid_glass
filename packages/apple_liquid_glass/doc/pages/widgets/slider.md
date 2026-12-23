---
title: Slider
words: CupertinoSlider, seek bar, volume
names: GlassSlider, GlassSliderBuilder, GlassSliderDetails, GlassSliderMetrics, GlassSliderStyle, GlassSliderThumb, GlassSliderTrack, RawGlassSlider
---

# Slider

Sets a value by dragging a thumb along a track. The thumb lifts into a glass lens under a finger, glides on when you let go, and can stop at ticks.

*Recording: A finger holds the thumb of a volume slider, which grows into a clear lens over the end of the blue fill, drags it to the right and then back.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const Volume({super.key}) extends StatefulWidget {
  @override
  State<Volume> createState() => _VolumeState();
}

class _VolumeState() extends State<Volume> {
  var _volume = 0.35;

  @override
  Widget build(BuildContext context) => GlassSlider(
    value: _volume,
    onChanged: (volume) => setState(() => _volume = volume),
    minimumValueLabel: const Icon(CupertinoIcons.speaker_fill, size: 17),
    maximumValueLabel: const Icon(CupertinoIcons.speaker_3_fill, size: 17),
    semanticLabel: 'Volume',
  );
}
```

## Use it

`GlassSlider` holds no state of its own. You pass the current `value` and set it again in
`onChanged`, which runs for every step of a drag:

- `min` and `max` are the ends of the range, 0 and 1 by default.
- `onChanged` left null disables the slider: it draws at half opacity and takes no touch or key.
- `semanticLabel` is what a screen reader calls it.

The slider fills the width it is given. In a row that leaves the width open it takes 200 points, so
wrap it in an `Expanded` there.

If you don't pass the new value back, the thumb follows the finger and returns when it lets go.

The lens is liquid glass under a [`GlassScope`](guide/scope). Without one above, the thumb fades
under a finger and gets a rim instead.

**Keep the value out of the page's state** A drag reports a value in every frame. A `setState` high up builds the whole page each time, which
warms a phone. On a page with more than the slider on it, hold the value in a `ValueNotifier` and
rebuild only what shows it.

```dart
final brightness = ValueNotifier(0.5);

Widget slider() => ValueListenableBuilder(
  valueListenable: brightness,
  builder: (context, value, _) => GlassSlider(
    value: value,
    onChanged: (value) => brightness.value = value,
  ),
);
```

## What a finger can do

Only the thumb is a handle. A tap on the track does nothing, so scrolling a page past a slider doesn't
change it by accident. The slider is 34 points tall, and a finger takes the thumb in an area 48 wide
and 44 tall around it, as far as the parent leaves that room.

While a finger holds it, the thumb grows from 37 x 24 to 57.35 x 37.2 points and turns from an
opaque platter into a clear lens over the track. It moves once the finger has gone 10 points along
the track, and stays those 10 points behind. Let go while moving and it glides on to where the speed
was taking it, with `onChanged` running all the way. Pull past an end and the whole track stretches
after the finger, its near end by less than 14 points, then springs back.

In a scroll view the thumb waits 0.15 seconds before it lifts, or until the finger moves 10 points
sideways, and then keeps the finger. One that moves up or down before that scrolls the page. In a
[sheet](widgets/sheet), a drag along the track moves the thumb and one across it moves the sheet.

Reaching an end plays a light impact. A key, a screen reader or a glide that runs into the end plays
none, and a `MotionHapticScope` turns the impact off.

### Do the expensive part once

`onChangeStart` runs when a finger touches the thumb, `onChangeEnd` when the drag and its glide are
over. Show the value from `onChanged` and do what costs something at the end:

```dart {4-5}
GlassSlider(
  value: position,
  max: length,
  onChanged: (seconds) => setState(() => position = seconds),
  onChangeEnd: song.seek,
)
```

Both also run for a touch that moves nothing, and around each step of a key or a screen reader.

A new `value` from your app waits while a finger drags the thumb and while it glides, so a song that
plays on doesn't pull the thumb away. Under a finger that only rests on it, the thumb still moves.

## Snap to ticks

`ticks` is the number of stops, spaced evenly from `min` to `max` and both ends included. Five
between 12 and 24 are 12, 15, 18, 21 and 24.

*Recording: A finger drags the lens over the five ticks of a text size slider. The thumb jumps from stop to stop and the sentence above it grows.*

```dart
GlassSlider(
  value: _size,
  min: 12,
  max: 24,
  ticks: 5,
  onChanged: (size) => setState(() => _size = size),
  minimumValueLabel: const Text('A', style: TextStyle(fontSize: 13)),
  maximumValueLabel: const Text('A', style: TextStyle(fontSize: 22)),
  semanticLabel: 'Text size',
  semanticFormatterCallback: (size) => '${size.round()} points',
),
```

`onChanged` only ever gets one of the stops. Between them the thumb resists: it stays near a
stop and crosses fast around the middle, with a selection click at each new one. A value you set
between two stops shows at the nearest, and `onChanged` does not run for it.

## Start the fill in the middle

A balance, a pitch or an exposure has its zero in the middle. `neutralValue` is where the fill
starts, and it grows from there to either side.

*Recording: A glass lens over a photo of flowers. Dragged to the right of the middle it brightens the photo and fills yellow to the right; to the left it darkens it and fills to the left.*

```dart
final slider = GlassSlider(
  value: _stops,
  min: -1,
  max: 1,
  neutralValue: 0,
  ticks: 5,
  snapsToTicks: false,
  onChanged: (stops) => setState(() => _stops = stops),
  semanticLabel: 'Exposure',
  semanticFormatterCallback: (stops) => '${stops.toStringAsFixed(1)} EV',
  style: GlassSlider.styleFrom(
    activeTrackColor: const Color(0xFFFFCC00),
    inactiveTrackColor: const Color(0x66FFFFFF),
    tickColor: const Color(0xFFFFFFFF),
  ),
);
```

With `snapsToTicks: false` the ticks are only marks: the value follows the finger, and a tick
catches the thumb within 5 percent of the track. That makes zero easy to find again.

## Leave out the thumb

A scrubber or a volume bar in a player has no thumb. `showsThumb: false` draws a 7 point track that
a finger takes anywhere along its length:

*Recording: Two white bars over a photo of a street at night: the position in a song and the volume. The upper one swells under a finger and follows it, and the times below it count along.*

```dart
GlassSlider(
  value: _at,
  max: _length,
  showsThumb: false,
  style: bar,
  semanticLabel: 'Position',
  semanticFormatterCallback: _clock,
  onChanged: (at) => setState(() => _at = at),
),
```

The touch itself doesn't move the value. The drag moves it from where it stands, and the track grows
to 16.8 points under the finger. Such a slider takes the keys but draws no focus ring, so show the
focus yourself where people use a keyboard.

## Put something at the ends

`minimumValueLabel` and `maximumValueLabel` take any widget at its own size, usually an icon. The
track runs between them, 11 points from each. Icons take the color of the fill, and both dim with a
disabled slider. Screen readers skip them, so say what they mean in `semanticLabel`.

## Limit what can be reached

`enabledMin` and `enabledMax` stop the thumb short of an end of the track. The scale stays whole, and
nothing is drawn for the limit. Here a listener can't skip past what has loaded:

```dart {4}
GlassSlider(
  value: position,
  max: length,
  enabledMax: loaded,
  onChanged: (seconds) => setState(() => position = seconds),
)
```

The limits hold for a drag, its glide, the keys and a screen reader. A `value` you set yourself may
stand outside them.

With `ticks`, put each limit on a stop, and clamp the value in `onChanged` as well: a fast release
can throw the thumb to a stop past the limit. It comes back when you pass it the clamped value.

## Move it from code

A new `value` jumps by default. With `animated: true` the thumb travels there on a spring:

*Recording: Three glass buttons under a heater's slider. A tap on each sends the thumb gliding to another temperature.*

```dart
GlassSlider(
  value: _degrees,
  min: 12,
  max: 28,
  animated: true,
  onChanged: (degrees) => setState(() => _degrees = degrees),
  semanticLabel: 'Heater',
  semanticFormatterCallback: (degrees) => '${degrees.round()} degrees',
),
```

A slider that snaps to ticks always jumps.

## Change its colors

`GlassSlider.styleFrom` builds a `GlassSliderStyle` from plain colors. What you leave out comes from
the theme, then from iOS: `activeTrackColor` is the fill, in the theme's primary color,
`inactiveTrackColor` the rest of the track, black or white at 10 percent
(`GlassSlider.defaultInactiveTrackColor`), and `thumbColor` the resting thumb, white.

*Recording: An amber slider with a cream thumb is dragged down and up again.*

```dart
Widget build(BuildContext context) => GlassSlider(
  value: _light,
  onChanged: (light) => setState(() => _light = light),
  semanticLabel: 'Reading lamp',
  style: GlassSlider.styleFrom(
    activeTrackColor: const Color(0xFFFF9F0A),
    inactiveTrackColor: const Color(0x40FF9F0A),
    thumbColor: const Color(0xFFFFF3D6),
  ),
);
```

`tickColor` colors the stops, which otherwise take `GlassSlider.defaultTickColor`. Over a photo set
it together with `inactiveTrackColor`: both defaults are made for a plain page.

In the style itself these four are `WidgetStateProperty` values, so each can answer for a state:
`disabled`, `pressed`, `dragged`, `hovered` or `focused`. A state your property gives null for falls
through to the theme, then to the default:

```dart
GlassSliderStyle(
  activeTrackColor: WidgetStateProperty.resolveWith(
    (states) => states.contains(WidgetState.dragged) ? brand : null,
  ),
)
```

Icons at the ends take the color `activeTrackColor` gives when no state is set, so they don't change
under a finger.

To change every slider of an app, put the style in the theme once:

```dart
GlassScope(
  theme: GlassThemeData(
    styles: [GlassSlider.styleFrom(activeTrackColor: brand)],
  ),
  child: app,
)
```

## Make it yours

Each level below keeps the touch, the stops, the keys and the motion of the one before it.

As iOS draws it:

```dart
Widget build(BuildContext context) => GlassSlider(
  value: _volume,
  onChanged: (volume) => setState(() => _volume = volume),
  minimumValueLabel: const Icon(CupertinoIcons.speaker_fill, size: 17),
  maximumValueLabel: const Icon(CupertinoIcons.speaker_3_fill, size: 17),
  semanticLabel: 'Volume',
);
```

Style:

```dart
Widget build(BuildContext context) => GlassSlider(
  value: _light,
  onChanged: (light) => setState(() => _light = light),
  semanticLabel: 'Reading lamp',
  style: GlassSlider.styleFrom(
    activeTrackColor: const Color(0xFFFF9F0A),
    inactiveTrackColor: const Color(0x40FF9F0A),
    thumbColor: const Color(0xFFFFF3D6),
  ),
);
```

Your parts:

```dart
Widget build(BuildContext context) => GlassSlider(
  value: _kelvin,
  min: 2700,
  max: 6500,
  onChanged: (kelvin) => setState(() => _kelvin = kelvin),
  semanticLabel: 'Warmth',
  semanticFormatterCallback: (kelvin) => '${kelvin.round()} kelvin',
  style: GlassSliderStyle(
    metrics: GlassSliderMetrics.ios.copyWith(trackHeight: 14),
    builder: (context, details) => Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(painter: _WarmthTrack(details.track)),
        ),
        Positioned.fill(child: GlassSliderThumb(details: details)),
      ],
    ),
  ),
);
```

Raw:

```dart
Widget build(BuildContext context) => RawGlassSlider(
  value: _heard,
  onChanged: (heard) => setState(() => _heard = heard),
  showsThumb: false,
  semanticLabel: 'Voice note',
  metrics: GlassSliderMetrics.ios.copyWith(height: 56),
  builder: (context, details) => CustomPaint(painter: _Waveform(details)),
);
```

`GlassSliderStyle.builder` replaces the look inside a `GlassSlider`, so it can live in the theme. It
draws everything, and the style's colors no longer apply. The half opacity of a disabled slider
belongs to the stock look too, so draw that from `details.states`. `RawGlassSlider` has no look and
asks you for one. Both call the same `GlassSliderBuilder` with a `GlassSliderDetails`:

- `track`: `MotionSelection<GlassFrame>`. The frames of the track in the slider's box: it stretches toward a finger dragged past an end and thins.
- `fill`: `MotionSelection<GlassFrame>`. The frames of the fill from the track's start to the value.
- `thumb`: `MotionSelection<GlassFrame>`. The frames of the thumb: where it sits, how it stretches, and how far a finger has lifted it into glass.
- `ticks`: `List<Offset>`. The centers of the tick marks in the slider's box, empty for a continuous slider.
- `states`: `Set<WidgetState>`. The states the slider is in.
- `statesListenable`: `ValueListenable<Set<WidgetState>>?`. The slider's states as they change, or null for a look that shows neither focus nor hover: a builder hands it to the `GlassSurface` of the thumb, whose renderer then draws the focus ring and the hover response.
- `showsThumb`: `bool`. Whether the look draws the thumb (`RawGlassSlider.showsThumb`).
- `metrics`: `GlassSliderMetrics`. The slider's geometry (`RawGlassSlider.metrics`): a look draws its ticks `GlassSliderMetrics.tickSize` across.

`track`, `fill` and `thumb` move in every frame of a drag, and the builder does not run for them.
Hand them to a part of the library, or to a painter's `repaint` as the two demos do. Each frame
carries the `rect` it stands at, in the slider's box, already mirrored where the language runs right
to left.

The stock look is two parts, and your builder may keep either:

- `GlassSliderTrack` draws the track, the fill and the ticks, in colors you give it.
- `GlassSliderThumb` draws the platter that lifts into the lens, its shadow and its focus ring. Leave
  it out where `details.showsThumb` is false.

To make the thumb from glass of your own, give a [`GlassSurface.live`](glass/surface) the frame,
the role of a lens and `GlassLens.sliderThumb`, which bends the track as the stock thumb does:

```dart
GlassSliderStyle(
  builder: (context, details) => Stack(
    children: [
      Positioned.fill(
        child: GlassSliderTrack(
          details: details,
          inactiveColor: brand.withValues(alpha: 0.2),
          activeColor: brand,
          tickColor: brand,
        ),
      ),
      Positioned.fill(
        child: GlassSurface.live(
          frame: details.thumb,
          role: GlassRole.lens,
          lens: const GlassLens.sliderThumb(),
          glass: const Glass.regular(tint: Color(0xFFFFF4E0)),
          states: details.statesListenable,
          child: const SizedBox.expand(),
        ),
      ),
    ],
  ),
)
```

The tint colors the thumb at rest and leaves as it turns to clear glass.

### Another size

`GlassSliderMetrics` holds the box, the track, the thumb at rest and lifted, and the ticks.
`GlassSliderMetrics.ios` is the measured one; start from it with `copyWith`, or write your own:

```dart
GlassSlider(
  value: volume,
  onChanged: (value) => setState(() => volume = value),
  style: GlassSlider.styleFrom(
    metrics: const GlassSliderMetrics(
      height: 52,
      trackHeight: 12,
      thumblessTrackHeight: 14,
      pressedThumblessTrackHeight: 34,
      thumbSize: Size(56, 36),
      liftedThumbSize: Size(87, 56),
      tickSize: 5,
      tickOffset: 13,
    ),
  ),
)
```

The thumb's travel, the ticks and the stretch past an end follow it. What belongs to the finger stays
as it is: the reach around the thumb, the distance before a drag starts, the springs.

- `height`: `double`. The height of the slider's box; the track runs through its middle.
- `trackHeight`: `double`. The height of the resting track.
- `thumblessTrackHeight`: `double`. The height of the track of a slider that draws no thumb.
- `pressedThumblessTrackHeight`: `double`. The height the track of a slider that draws no thumb grows to under a finger.
- `thumbSize`: `Size`. The resting thumb.
- `liftedThumbSize`: `Size`. The thumb lifted under a finger.
- `tickSize`: `double`. The diameter of a tick mark.
- `tickOffset`: `double`. How far below the track's center the tick centers sit.
- `scale`: `double`. The scale of the visual distances against iOS's: this thumb's height over iOS's.
- `tickInset`: `double`. The distance of the first tick center from the track's start: half a point, scaled, before the thumb's center at the first stop, 18 on iOS.

A painter that has to line up with the thumb can ask the metrics where things stand:
`GlassSliderMetrics.thumbCenterAt` gives the thumb's center for a position from 0 to 1 at a width,
`GlassSliderMetrics.travelIn` how far it can move, and `GlassSliderMetrics.tickCenters` the marks.

## Accessibility

- **Screen reader.** The slider is one adjustable node over its 44 point target. It reads its value
  as a percentage of the range. Give `semanticFormatterCallback` wherever the number means
  something: "18 points" says more than "50 percent".
- **Keys.** The arrow keys step the value, Home and End take it to the ends, or as far as
  `enabledMin` and `enabledMax` let it go. Page Up, Page Down, Space and Enter do nothing.
- **Steps.** A key or a screen reader moves a slider by a tenth of its range. `adjustmentStep` sets
  another distance, and a finger still moves freely. A slider with `ticks` always steps to the next
  tick.
- **Mouse.** Hovering washes over the track and the thumb in `hoverColor`. Focus from a keyboard
  draws a ring around the thumb in `focusColor`. A transparent color shows neither.
- **Right to left.** The value grows to the left, and the arrow keys turn with it.
- **Reduce Motion.** The thumb moves without lifting or stretching. The track still gives way past
  an end.

```dart {6-8}
GlassSlider(
  value: rate,
  min: 0.5,
  max: 2,
  onChanged: (value) => setState(() => rate = value),
  adjustmentStep: 0.1,
  semanticLabel: 'Speed',
  semanticFormatterCallback: (value) => '${value.toStringAsFixed(1)} times',
)
```

## Test it

`apple_liquid_glass_test` drags the thumb to a value and waits until it rests:

```dart
testWidgets('the alarm gets louder', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: AlarmPage()));
  await tester.setGlassSlider(find.byType(GlassSlider), 0.8);
  expect(find.text('80 %'), findsOneWidget);
});
```

The finger holds still before it leaves, so nothing glides. A slider with ticks takes the stop
nearest the value.

## Reference

- `value`: `double`. The value shown.
- `onChanged`: `ValueChanged<double>?`. Called with each new value as the user sets it; null disables the slider.
- `onChangeStart`: `ValueChanged<double>?`. Called with the value as the user starts to set it.
- `onChangeEnd`: `ValueChanged<double>?`. Called with the final value once the user is done.
- `min`: `double`, by default `0`. The value at the track's start.
- `max`: `double`, by default `1`. The value at the track's end.
- `ticks`: `int`, by default `0`. The number of stops the value snaps to; below two it is continuous.
- `neutralValue`: `double?`. The value the fill starts from, or null for `min`.
- `snapsToTicks`: `bool`, by default `true`. Whether the value snaps to `ticks`.
- `enabledMin`: `double?`. The least a drag can take the value to.
- `enabledMax`: `double?`. The most a drag can take the value to.
- `adjustmentStep`: `double?`. How much a key or a screen reader's step changes the value.
- `animated`: `bool`, by default `false`. Whether a new `value` from outside moves the thumb on a spring instead of jumping.
- `style`: `GlassSliderStyle?`. The look, over the theme's and the slider's defaults.
- `statesController`: `WidgetStatesController?`. Where the slider writes its states, or null for its own.
- `focusNode`: `FocusNode?`. The slider's focus node, or null for its own.
- `autofocus`: `bool`, by default `false`. Whether the slider takes focus when it first appears.
- `semanticLabel`: `String?`. What accessibility reads for the slider.
- `semanticFormatterCallback`: `String Function(double value)?`. Formats the value screen readers read.
- `minimumValueLabel`: `Widget?`. What stands at the minimum end, at its own size, usually an icon (UIKit `minimumValueImage`, SwiftUI `minimumValueLabel`): icons take the slider's tint, and the track ends 11 points from it.
- `maximumValueLabel`: `Widget?`. What stands at the maximum end, as `minimumValueLabel` does.
- `showsThumb`: `bool`, by default `true`. Whether the thumb shows.

- GlassSlider: An iOS 27 slider: a value between `min` and `max`, set by dragging a thumb that turns into glass.
- GlassSliderBuilder: Builds a glass slider from `details`.
- GlassSliderDetails: What a `GlassSliderBuilder` builds a slider from.
- GlassSliderMetrics: The geometry of a slider: its box, its track, the thumb at rest and lifted, and its tick marks; iOS's by default.
- GlassSliderStyle: The look of a `GlassSlider`, like Flutter's `ButtonStyle`.
- GlassSliderThumb: The thumb of a glass slider, a part of its look a raw slider's builder may keep: a platter of `color` on a soft shadow that a finger lifts into a clear lens, where the slider's motion puts it, with the slider's focus ring around it.
- GlassSliderTrack: The track of a glass slider with its fill and ticks, a part of its look a raw slider's builder may keep: a plain fill of `inactiveColor` along the track and of `activeColor` up to the value, where the slider's motion puts them, and `tickColor` dots at its stops.
- RawGlassSlider: A slider with the measured motion of iOS 27's `UISlider` and no look of its own: `builder` decides how it looks.
