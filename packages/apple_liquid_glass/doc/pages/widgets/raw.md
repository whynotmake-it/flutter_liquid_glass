---
title: Raw controls
---

# Raw controls

Every control's touch, keys, motion, haptics and semantics without a single pixel. You draw the rest.

*Recording: One room heater drawn three times: a black and yellow transit sign, a page of a paper planner in blue pen, and an orange tape deck. A finger drags the temperature on one of them, and the number, the slider and the lamps of all three follow. Then the mode and the night switch change the same way.*

```dart
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/raw/_deck.dart';
import 'package:glass_docs_demos/demos/raw/_ink.dart';
import 'package:glass_docs_demos/demos/raw/_transit.dart';

/// One room heater, three products. The state is shared; every control under
/// it is a raw one in the clothes of its brand.
class const Heater({super.key}) extends StatefulWidget {
  @override
  State<Heater> createState() => _HeaterState();
}

class _HeaterState() extends State<Heater> {
  static const _modes = ['Heat', 'Cool', 'Fan'];

  var _mode = 0;
  var _degrees = 21.0;
  var _night = false;
  var _hours = 2;

  void _setMode(int mode) => setState(() => _mode = mode);
  void _setDegrees(double degrees) => setState(() => _degrees = degrees);
  void _setNight(bool night) => setState(() => _night = night);
  void _setHours(int hours) => setState(() => _hours = hours);

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: ColoredBox(
          color: Transit.black,
          child: _Panel(
            reading: Text(
              '${_degrees.round()}',
              style: Transit.type(172),
            ),
            mode: TransitSelector(
              items: _modes,
              selected: _mode,
              onChanged: _setMode,
              semanticLabel: 'Mode',
            ),
            degrees: TransitSlider(
              value: _degrees,
              min: 16,
              max: 26,
              onChanged: _setDegrees,
              semanticLabel: 'Temperature',
            ),
            nightLabel: Text('NIGHT', style: Transit.type(20)),
            night: TransitSwitch(
              value: _night,
              onChanged: _setNight,
              semanticLabel: 'Night',
            ),
            hoursLabel: Text('$_hours H', style: Transit.type(34)),
            hours: TransitStepper(
              value: _hours,
              onChanged: _setHours,
              semanticLabel: 'Hours',
            ),
          ),
        ),
      ),
      Expanded(
        child: DottedPaper(
          child: _Panel(
            reading: Handwriting('${_degrees.round()}', size: 124),
            mode: RingSelector(
              items: _modes,
              selected: _mode,
              onChanged: _setMode,
              semanticLabel: 'Mode',
            ),
            degrees: PencilSlider(
              value: _degrees,
              min: 16,
              max: 26,
              onChanged: _setDegrees,
              semanticLabel: 'Temperature',
            ),
            nightLabel: const Handwriting('night', size: 22),
            night: ScribbleSwitch(
              value: _night,
              onChanged: _setNight,
              semanticLabel: 'Night',
            ),
            hoursLabel: const Handwriting('hours', size: 22),
            hours: TallyStepper(
              value: _hours,
              min: 1,
              max: 9,
              onChanged: _setHours,
              semanticLabel: 'Hours',
            ),
          ),
        ),
      ),
      Expanded(
        child: DeckCase(
          child: _Panel(
            reading: LampDigits('${_degrees.round()}', height: 112),
            mode: DeckKeys(
              keys: [for (final mode in _modes) (label: mode, icon: null)],
              selected: _mode,
              onChanged: _setMode,
              semanticLabel: 'Mode',
            ),
            degrees: Fader(
              value: _degrees,
              min: 16,
              max: 26,
              onChanged: _setDegrees,
              semanticLabel: 'Temperature',
            ),
            nightLabel: Text('NIGHT', style: Deck.print(13)),
            night: Padding(
              padding: const EdgeInsets.only(right: 22),
              child: ToggleLever(
                value: _night,
                onChanged: _setNight,
                semanticLabel: 'Night',
              ),
            ),
            hoursLabel: LampDigits(
              '$_hours',
              height: 30,
              semanticLabel: '$_hours hours',
            ),
            hours: CapStepper(
              value: _hours,
              min: 1,
              onChanged: _setHours,
              semanticLabel: 'Hours',
            ),
          ),
        ),
      ),
    ],
  );
}

class const _Panel({
  required final Widget reading,
  required final Widget mode,
  required final Widget degrees,
  required final Widget nightLabel,
  required final Widget night,
  required final Widget hoursLabel,
  required final Widget hours,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 30),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: reading,
          ),
        ),
        SizedBox(height: 76, child: Center(child: degrees)),
        const SizedBox(height: 14),
        SizedBox(height: 76, child: Center(child: mode)),
        const SizedBox(height: 14),
        for (final (label, control) in [
          (nightLabel, night),
          (hoursLabel, hours),
        ])
          SizedBox(
            height: 64,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [label, control],
            ),
          ),
      ],
    ),
  );
}

class const _Scaled() extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const FittedBox(
    child: SizedBox(width: 960, height: 560, child: Heater()),
  );
}
```

`Transit`, `TransitSelector`, `TransitSlider`, `TransitSwitch` and `TransitStepper` are in a file beside this one.

`DottedPaper`, `Handwriting`, `RingSelector`, `PencilSlider`, `ScribbleSwitch` and `TallyStepper` are in a file beside this one.

`DeckCase`, `LampDigits`, `DeckKeys`, `Fader`, `Deck`, `ToggleLever` and `CapStepper` are in a file beside this one.

These are the same four controls three times: a selector, a slider, a switch and a stepper. They
share one state, so a drag on any of them moves all three.

A raw control, or core, is what stays of an iOS control after you take away its look. It knows what a
finger means, how a thumb lifts and where it is now, and leaves the painting to you. The package's own
glass controls are these cores with a builder, so yours is built the way they are.

Take a core when your design has a look of its own. To change the colors or one part of a glass
control, [a style](guide/customization) is less work.

## Use it

A core takes the values and callbacks its glass control takes, and most ask for a `builder` in place
of a style. The smallest one reads the states and draws a box:

```dart
RawGlassButton(
  onPressed: send,
  builder: (context, details) => ColoredBox(
    color: details.states.contains(WidgetState.pressed) ? ink : brand,
    child: Padding(padding: const EdgeInsets.all(16), child: details.label),
  ),
  child: const Text('SEND'),
)
```

That is a complete button. A finger can slide off it and back, and still presses it when it lifts up to
70 points away. Further out it cancels. Space, Enter and a screen reader press it too, and the text is
its name.

A core belongs in a widget of your design system, under your name and with your parameters. Nobody
who uses it needs to know what is inside:

`website/demos/lib/demos/raw/_transit.dart`

```dart
class const TransitSelector({
  required final List<String> items,
  required final int selected,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  final double height = 48,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassSelector(
    itemCount: items.length,
    selectedIndex: selected,
    onChanged: onChanged,
    semanticLabel: semanticLabel,
    itemLabels: items,
    layout: SegmentedSelectorLayout(
      metrics: GlassSegmentedMetrics(height: height, inset: 0, padding: 16),
    ),
    itemBuilder: (context, item) => Text(
      items[item.index].toUpperCase(),
      style: Transit.type(
        height * 0.33,
        item.states.contains(WidgetState.selected)
            ? Transit.black
            : Transit.yellow,
      ),
    ),
    builder: (context, details) => DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: Transit.yellow, width: 3),
      ),
      child: details.items(
        lens: CustomPaint(painter: _Block(details.lens), size: Size.infinite),
      ),
    ),
  );
}

class _Block(final MotionSelection<GlassFrame> lens) extends CustomPainter {
  this : super(repaint: lens);

  @override
  void paint(Canvas canvas, Size size) {
    final GlassFrame(:rect, :lift, :opacity) = lens.value;
    if (rect == null || opacity == 0) return;
    final block = Rect.fromCenter(
      center: rect.center,
      width: rect.width - 20 * lift,
      height: size.height + 10 * lift,
    );
    canvas.drawPath(
      Transit.leaning(block, lift),
      Transit.fill(Transit.yellow),
    );
  }

  @override
  bool shouldRepaint(_Block oldDelegate) => lens != oldDelegate.lens;
}
```

## What a core gives you

- **Touch.** Taps, holds and drags with iOS's distances and times, a target of 44 by 44 points where
  the parent leaves the room, and an agreement with the scroll view around it on who gets the
  finger.
- **Motion.** The springs, the rubber band past an end, the stretch and the snap to a stop.
- **Haptics.** The tick of a wheel, the bump at the end of a slider. Buttons, steppers and selectors
  play none. [The list](#what-each-one-says-and-plays) has every core.
- **Keys and mouse.** A Tab stop, the arrows, Home and End, Space and Enter where they make sense,
  mirrored in right to left languages, and the hover and focus states.
- **Semantics.** The roles, the values and the actions. A slider is one node, a selector has one for
  each item, and a stepper one for each half. The words are yours: `semanticLabel` and the parameters
  beside it.
- **Reduce Motion.** A thumb, a lens and a button stop lifting and stretching. They still move to
  where they belong, and a touch still glows.

What it leaves to you is everything that is seen: the shapes and colors, the disabled look, a focus
ring, contrast, and text that grows with the reader's setting. The checklist is
[at the end of this page](#before-you-ship).

## What the builder gets

The builder is called with details, and there are two kinds of them.

**States** change now and then: pressed, focused, hovered, selected, disabled. `details.states` is
the set at the time of the build, and a change builds the look again. `statesListenable` holds the
same set for something that listens and paints on its own, such as a `GlassSurface`. The builders of a
date picker, of swipe actions and of a wheel's selection don't run for a state. They get the
listenable alone, and a pressed look has to listen to it.

**Frames** change while things move: where the thumb is, how far it has lifted, how much of the track
is filled. Each is a `MotionSelection`, which is a `ValueListenable` you never dispose. Here is
everything a slider tells its builder, drawn as it is:

*Recording: A blueprint of a slider in white and amber lines on blue paper: the track, the fill and the thumb as plain rectangles with their sizes. A finger drags the thumb there and back, and its rectangle grows and stretches while the numbers above it run.*

```dart
@override
Widget build(BuildContext context) => RawGlassSlider(
  value: _value,
  onChanged: (value) => setState(() => _value = value),
  semanticLabel: 'Slider',
  builder: _draw,
);

static Widget _draw(BuildContext context, GlassSliderDetails details) =>
    CustomPaint(painter: _Lines(details), size: Size.infinite);
```

Most frames are a `GlassFrame`. It was made for glass and serves any look. `rect` is where the part
is in the control's box, `lift` runs from 0 at rest to 1 in a finger's hold, and `opacity` hides a part
that isn't there. A button's body has no `lift`: it swells through `scaleX` and `scaleY`, and its
`rect` is null, the whole box, until a drag leans it. You choose what each means. In the transit app a lifted thing leans, in the
planner the pencil presses harder, and on the tape deck a key sinks.

- `shape`: `LiquidShape`. The outline of the body.
- `rect`: `Rect?`. Where the body is drawn in the box the surface was laid out in, or null to fill that box.
- `scaleX`: `double`. The horizontal scale of the body and its content about the center of `rect`.
- `scaleY`: `double`. The vertical scale of the body and its content about the center of `rect`.
- `restingSize`: `Size?`. The size the body rests at while `rect` and the scale carry it there or away, or null for the size of the box the surface was laid out in: an island growing out of a neighbour or shrinking into one rests at its laid out size throughout. A body drawn in a box that is not its own, as a leaving island's is, says the size it rests at.
- `tint`: `Color?`. A color, already resolved for the context, that the body draws in place of its glass's tint in this frame, or null to keep it: a switch's track turning on.
- `tintAmount`: `double`. How much of `tint` the body takes in place of its glass's own look, 0 none to 1 all: a body that crosses from a tinted source into its own glass, as a tinted button's glass grows into its menu.
- `lift`: `double`. How far a lens or knob is lifted, 0 resting and 1 lifted: a resting one is an opaque platter, a lifted one clear glass.
- `glow`: `GlassTouchGlow?`. The glow a finger raises on the body, in the body's own coordinates (`GlassBody`), or null for none.
- `opacity`: `double`. How present the body and its content are, 0 gone to 1 fully there: a body appearing or leaving in place fades its glass, refraction and lighting included, with its content.
- `outline`: `GlassOutline?`. The body's own edge when `shape` does not describe it, or null to draw `shape`.
- `apart`: `bool`. Whether the body draws as a group of its own: it fuses with no other body of its group, as an island fuses with none while it materializes in or out.
- `blur`: `double`. The sigma, in logical pixels, of a Gaussian blur over the body and its content together, 0 for none: a body appearing or leaving in place blurs as it fades. A body that blurs fuses with none of its group. In a group on liquid glass the blur falls on its content alone: its glass fades sharp on the group's layer, as a blur over one member's glass would cost that member a backdrop read of its own.
- `contentBlur`: `double`. The sigma, in logical pixels, of a Gaussian blur over the body's content alone, 0 for none: the glass stays as it is, in its group, as the content of an island blurs while it pulses for a neighbour.
- `drawnOpacity`: `double`. `opacity` as a renderer draws it, within 0 and 1: the spring that drives it may overshoot.
- `drawnTintAmount`: `double`. `tintAmount` as a renderer draws it, within 0 and 1.
- `drawnLift`: `double`. `lift` as a renderer draws it, within 0 and 1.
- `lensVisibility`: `double`. How much of a lens's or knob's glass shows: how far its `lift` has turned it into glass (`glassnessAt`) times its `drawnOpacity`.
- `bodyRect`: `Rect?`. The body before its scale, in the box the surface was laid out in, or null to fill the box.

## Follow the motion without building

A builder never runs for a frame of motion. Something inside it has to listen, and there are four
ways to do that:

| What you draw with | How it listens |
| --- | --- |
| A `CustomPainter` | Pass the frame to `super(repaint: ...)` and read `.value` in `paint`. |
| A widget that moves, scales or fades | Give `MotionTransition` the values. It moves a layer and builds nothing. |
| Glass | Give the frame to `GlassSurface.live`. |
| Anything else | A `ValueListenableBuilder` around the smallest part that changes, with the rest as its `child`. |

The painter is the usual one. The bars below paint on every frame of a drag. The builder is called
only when a state changes: at the press, at the start of the drag and at the release.

*Recording: A row of sound bars, orange up to the level and gray after it, with the tallest under the finger. A finger drags the level. The counter named paint runs up with every frame while the counter named builder goes up by three for the whole drag.*

```dart
@override
Widget build(BuildContext context) => ValueListenableBuilder(
  valueListenable: _level,
  builder: (context, level, look) => RawGlassSlider(
    value: level,
    onChanged: (level) => _level.value = level,
    semanticLabel: 'Input level',
    metrics: GlassSliderMetrics.ios.copyWith(height: 88),
    builder: _look,
  ),
);

Widget _look(BuildContext context, GlassSliderDetails details) {
  _built++;
  return Stack(
    clipBehavior: Clip.none,
    children: [
      Positioned.fill(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _Bars(
              details.thumb,
              color: GlassDynamicColor.resolve(GlassColors.label, context),
              onPaint: () => _painted.value++,
            ),
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        top: 104,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            _Count('builder', _built),
            ValueListenableBuilder(
              valueListenable: _painted,
              builder: (context, painted, _) => _Count('paint', painted),
            ),
          ],
        ),
      ),
    ],
  );
}
```

`website/demos/lib/demos/raw/listening.dart`

```dart
class _Bars(
  final MotionSelection<GlassFrame> thumb, {
  required final Color color,
  required final VoidCallback onPaint,
}) extends CustomPainter {
  this : super(repaint: thumb);

  @override
  void paint(Canvas canvas, Size size) {
    WidgetsBinding.instance.addPostFrameCallback((_) => onPaint());
    final GlassFrame(:rect, :lift) = thumb.value;
    final level = rect!.center.dx;
    const step = 8.0;
    for (var x = step / 2; x < size.width; x += step) {
      final near = 1 - ((x - level).abs() / 44).clamp(0.0, 1.0);
      final reach = size.height * (0.16 + 0.12 * near + 0.24 * near * lift);
      canvas.drawLine(
        Offset(x, size.height / 2 - reach),
        Offset(x, size.height / 2 + reach),
        Paint()
          ..color = x <= level
              ? const Color(0xFFFF5A36)
              : color.withValues(alpha: 0.22)
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }
  }

  @override
  bool shouldRepaint(_Bars oldDelegate) =>
      thumb != oldDelegate.thumb || color != oldDelegate.color;
}
```

Two frames at once take `Listenable.merge`. A value worked out from a frame is a `MotionSelection` of
your own, and it notifies only when its result changes:

```dart {4-6}
Widget drawLever(BuildContext context, GlassSwitchDetails details) =>
    MotionTransition(
      rotation: details.progress,
      opacity: MotionSelection(
        () => 1 - 0.4 * details.thumb.value.drawnLift,
      ),
      child: lever,
    );
```

A part nobody listens to costs nothing. A look that never reads `body` leaves the button's press
with nothing to animate, and no frame is drawn for it.

**Give a slider the same builder each time** A drag calls `onChanged`, your `setState` builds the slider again, and a closure written in place is
a new function each time, so the slider asks it again. `RawGlassSlider` keeps its look while
`builder` is the same function: pass a method (`builder: _look`), as the demo above does, and a drag
builds it only when a state changes.

A spring can overshoot. `lift`, `opacity` and a switch's `progress` may pass 0 and 1 for a moment, so
clamp them before you use them as a color's alpha, or read `drawnLift` and `drawnOpacity`.

## Change the size

A look of another size needs a core that knows it, or the finger and the drawing drift apart. The
metrics tell it:

```dart
RawGlassSwitch(
  value: isOn,
  onChanged: setOn,
  metrics: const GlassSwitchMetrics(
    trackSize: Size(100, 48),
    inset: 8,
    thumbSize: Size(36, 32),
    liftedThumbSize: Size(44, 40),
  ),
  builder: drawLever,
)
```

Now `thumb.rect` travels between the right two places and the drag flips the switch after the same
share of it. `GlassSliderMetrics`, `GlassStepperMetrics` and `GlassSegmentedMetrics` do this for the
other controls. A button takes the size of what you draw.

## Three complete designs

Each screen below stands on the cores and holds nothing of iOS's look. The code under each phone is
the screen. The controls follow it, whole, so you can take one apart.

### A night bus

Yellow on black, one weight of type and no round corner. The company has one gesture: whatever a
finger holds, leans.

*Recording: A black and yellow night bus app. A lamp sign shows the stop and the time, a roll blind turns to the next departure, and the slider is the map of the line with a white bus as its thumb. A finger drags the bus from the museum to the airport and it leans into the drive while the name of each stop it passes lights up.*

```dart
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/raw/_transit.dart';

class const NightLine({super.key}) extends StatefulWidget {
  @override
  State<NightLine> createState() => _NightLineState();
}

class _NightLineState() extends State<NightLine> {
  static const _stops = [
    'Harbour',
    'Fish market',
    'Old town',
    'Museum',
    'Stadium',
    'Lakeside',
    'Airport',
  ];
  static const _departures = [
    ('23:40', 'Stand 2'),
    ('23:52', 'Stand 2'),
    ('00:04', 'Stand 5'),
    ('00:16', 'Stand 2'),
    ('00:44', 'Stand 1'),
  ];

  var _departure = 1;
  var _stop = 3;
  var _riders = 2;
  var _stepFree = false;
  var _ticket = 0;

  int get _cents => (180 + 45 * _stop) * _riders * const [1, 2, 3][_ticket];

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: Transit.black,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ColoredBox(
          color: Transit.yellow,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 34, 18, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('NIGHT\nLINE', style: Transit.type(66, Transit.black)),
                const Spacer(),
                ColoredBox(
                  color: Transit.black,
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Text('N7', style: Transit.type(52)),
                  ),
                ),
              ],
            ),
          ),
        ),
        LampSign('${_stops[_stop]} ${_departures[_departure].$1}'),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                RollBlind(
                  rows: _departures,
                  value: _departure,
                  semanticLabel: 'Departure',
                  onChanged: (row) => setState(() => _departure = row),
                ),
                LineMap(
                  stops: _stops,
                  stop: _stop,
                  semanticLabel: 'Where to',
                  onChanged: (stop) => setState(() => _stop = stop),
                ),
                Row(
                  children: [
                    Text('$_riders', style: Transit.type(58, Transit.white)),
                    const SizedBox(width: 10),
                    TransitStepper(
                      value: _riders,
                      semanticLabel: 'Riders',
                      onChanged: (riders) => setState(() => _riders = riders),
                    ),
                    const Spacer(),
                    Text('STEP\nFREE', style: Transit.type(17)),
                    const SizedBox(width: 10),
                    TransitSwitch(
                      value: _stepFree,
                      semanticLabel: 'Step-free',
                      onChanged: (on) => setState(() => _stepFree = on),
                    ),
                  ],
                ),
                TransitSelector(
                  items: const ['Single', 'Return', 'All night'],
                  selected: _ticket,
                  semanticLabel: 'Ticket',
                  onChanged: (ticket) => setState(() => _ticket = ticket),
                ),
                TransitButton(
                  label: 'Pay ${(_cents / 100).toStringAsFixed(2)}',
                  onPressed: () {},
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
```

`Transit`, `LampSign`, `RollBlind`, `LineMap`, `TransitStepper`, `TransitSwitch`, `TransitSelector` and `TransitButton` are in a file beside this one.

The bus is a `RawGlassSlider`. `ticks` is the number of stops, and the core snaps to them and plays a
tick at each. `semanticFormatterCallback` reads the stop's name where a plain slider would read a
percentage. A finger has to take the bus itself, as on iOS: a touch on the line beside it moves
nothing.

`website/demos/lib/demos/raw/_transit.dart`

```dart
/// A slider that is the map of a bus line: the thumb is the bus, the ticks
/// are its stops.
class const LineMap({
  required final List<String> stops,
  required final int stop,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  super.key,
}) extends StatelessWidget {
  static const double _names = 92;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: _names, right: 32),
    child: RawGlassSlider(
      value: stop.toDouble(),
      max: stops.length - 1,
      ticks: stops.length,
      onChanged: onChanged == null ? null : (at) => onChanged!(at.round()),
      semanticLabel: semanticLabel,
      semanticFormatterCallback: (at) => stops[at.round()],
      metrics: GlassSliderMetrics.ios.copyWith(
        height: 40,
        thumbSize: const Size(46, 26),
        liftedThumbSize: const Size(62, 36),
        tickOffset: 0,
      ),
      builder: (context, details) => CustomPaint(
        painter: _LinePainter(stops, details.ticks, details.thumb),
        size: Size.infinite,
      ),
    ),
  );
}

class _LinePainter(
  final List<String> stops,
  final List<Offset> ticks,
  final MotionSelection<GlassFrame> thumb,
) extends CustomPainter {
  this : super(repaint: thumb);

  @override
  void paint(Canvas canvas, Size size) {
    final GlassFrame(:rect, :lift) = thumb.value;
    final bus = rect!.center.dx;
    final y = size.height / 2;
    canvas
      ..drawRect(
        Rect.fromLTRB(ticks.first.dx, y - 5, ticks.last.dx, y + 5),
        Transit.frame,
      )
      ..drawRect(
        Rect.fromLTRB(ticks.first.dx, y - 5, bus, y + 5),
        Transit.fill(Transit.yellow),
      );
    final apart = ticks[1].dx - ticks[0].dx;
    for (final (i, tick) in ticks.indexed) {
      final here = (tick.dx - bus).abs() < apart / 2;
      final square = Rect.fromCenter(center: tick, width: 17, height: 17);
      canvas
        ..drawRect(square, Transit.fill(Transit.black))
        ..drawRect(square, Transit.frame);
      _name(canvas, stops[i], tick.translate(0, -26 - 6 * lift), here: here);
    }
    _bus(canvas, rect, lift);
  }

  void _name(Canvas canvas, String name, Offset at, {required bool here}) {
    final text = TextPainter(
      text: TextSpan(
        text: name.toUpperCase(),
        style: Transit.type(
          here ? 17 : 13,
          here ? Transit.black : Transit.yellow,
        ).copyWith(fontFamily: 'Inter'),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    canvas
      ..save()
      ..translate(at.dx, at.dy)
      ..rotate(-math.pi / 4);
    if (here) {
      canvas.drawRect(
        Rect.fromLTRB(-6, -13, text.width + 8, 12),
        Transit.fill(Transit.yellow),
      );
    }
    text
      ..paint(canvas, Offset(0, -text.height / 2))
      ..dispose();
    canvas.restore();
  }

  void _bus(Canvas canvas, Rect body, double lift) {
    final Rect(:width, :height) = body;
    canvas
      ..drawPath(
        Transit.leaning(body.inflate(4), lift),
        Transit.fill(Transit.black),
      )
      ..drawPath(Transit.leaning(body, lift), Transit.fill(Transit.white));
    for (final (from, to) in const [(0.1, 0.34), (0.4, 0.64), (0.72, 1.0)]) {
      final window = Rect.fromLTRB(
        body.left + width * from,
        body.top + height * 0.2,
        body.left + width * to,
        body.top + height * 0.58,
      );
      canvas.drawPath(
        Transit.leaning(window, lift),
        Transit.fill(Transit.black),
      );
    }
  }

  @override
  bool shouldRepaint(_LinePainter oldDelegate) =>
      stops != oldDelegate.stops || thumb != oldDelegate.thumb;
}
```

The roll blind of departures is a `RawGlassWheel` with its cylinder left to the core. Each row is
drawn as a strip of cloth:

`website/demos/lib/demos/raw/_transit.dart`

```dart
/// Departures on a roll blind, the kind a driver winds by hand.
class const RollBlind({
  required final List<(String, String)> rows,
  required final int value,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  super.key,
}) extends StatelessWidget {
  static const _cylinder = GlassPickerCylinder(height: 132, row: 58);

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _cylinder.height,
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: const BoxDecoration(
        border: Border.symmetric(
          horizontal: BorderSide(color: Transit.yellow, width: 3),
        ),
      ),
      child: RawGlassWheel(
        count: rows.length,
        value: value,
        onChanged: onChanged,
        cylinder: _cylinder,
        overAndUnderCenterOpacity: 0.45,
        semanticLabel: semanticLabel,
        rowLabel: (row) => '${rows[row].$1} ${rows[row].$2}',
        rowBuilder: (context, row) => Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(rows[row].$1, style: Transit.type(56, Transit.white)),
            const Spacer(),
            Text(rows[row].$2.toUpperCase(), style: Transit.type(20)),
          ],
        ),
      ),
    ),
  );
}
```

And the button drops into its own shadow:

`website/demos/lib/demos/raw/_transit.dart`

```dart
class const TransitButton({
  required final String label,
  required final VoidCallback? onPressed,
  super.key,
}) extends StatelessWidget {
  static const _drop = Offset(7, 7);

  @override
  Widget build(BuildContext context) => RawGlassButton(
    onPressed: onPressed,
    child: Text(label.toUpperCase(), style: Transit.type(26, Transit.black)),
    builder: (context, details) {
      final down = details.states.contains(WidgetState.pressed);
      return Transform.translate(
        offset: down ? _drop : Offset.zero,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Transit.yellow,
            boxShadow: [
              if (!down) const BoxShadow(color: Transit.white, offset: _drop),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [details.label, const _Arrow()],
            ),
          ),
        ),
      );
    },
  );
}
```

### A paper planner

Every line here is drawn by a shaking hand, the letters too. No image, no font.

*Recording: A page of dotted paper in blue ink: a hand drawn month with one day circled in red, a list of chores, a pencil that is a slider and a row of tally marks. A finger picks another day and a red ring draws itself around it, then a chore is marked yellow and crossed out.*

```dart
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/raw/_ink.dart';

class const Planner({super.key}) extends StatefulWidget {
  @override
  State<Planner> createState() => _PlannerState();
}

class _PlannerState() extends State<Planner> {
  static final _today = DateTime(2026, 12, 9);

  var _day = DateTime(2026, 12, 11);
  final _tasks = [
    'Call the framer',
    'Repot the ficus',
    'Dentist at 4',
    'Post card to Ida',
  ];
  final _done = {'Repot the ficus'};
  var _water = 3;
  var _energy = 0.42;

  @override
  Widget build(BuildContext context) => DottedPaper(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: PaperCalendar(
              value: _day,
              today: _today,
              onChanged: (day) => setState(() => _day = day),
            ),
          ),
          const SizedBox(height: 10),
          for (final task in _tasks)
            TapedRow(
              action: 'later',
              onAction: () => setState(
                () => _tasks
                  ..remove(task)
                  ..add(task),
              ),
              child: PaperTask(
                title: task,
                done: _done.contains(task),
                onPressed: () => setState(
                  () => _done.remove(task) || _done.add(task),
                ),
              ),
            ),
          const Spacer(),
          Row(
            children: [
              const Handwriting('water', color: Ink.pencil),
              const Spacer(),
              TallyStepper(
                value: _water,
                semanticLabel: 'Glasses of water',
                onChanged: (water) => setState(() => _water = water),
              ),
            ],
          ),
          const Spacer(flex: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Handwriting('energy', color: Ink.pencil),
              const SizedBox(width: 12),
              Expanded(
                child: PencilSlider(
                  value: _energy,
                  semanticLabel: 'Energy',
                  onChanged: (energy) => setState(() => _energy = energy),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
```

`DottedPaper`, `PaperCalendar`, `TapedRow`, `PaperTask`, `Handwriting`, `Ink`, `TallyStepper` and `PencilSlider` are in a file beside this one.

The month is a `RawGlassDatePicker`. The core turns the pages, knows the weeks and picks the day. The
planner draws the numbers and a ring that draws itself. Give each day the size it is told, `day.size`:
the week is a row that leaves the width to its days, and a day that asks for all of it fails to lay
out. The month as a whole is 320 by 332 points:

`website/demos/lib/demos/raw/_ink.dart`

```dart
/// A month in a planner: the picked day gets a red ring, the days behind it a
/// pencil stroke each.
class const PaperCalendar({
  required final DateTime value,
  required final DateTime today,
  required final ValueChanged<DateTime>? onChanged,
  super.key,
}) extends StatelessWidget {
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context) => RawGlassDatePicker(
    value: value,
    today: today,
    onChanged: onChanged,
    firstDayOfWeek: DateTime.monday,
    titleBuilder: (context, title) => Align(
      alignment: AlignmentDirectional.centerStart,
      child: Handwriting(title.text, size: 27, color: Ink.red),
    ),
    arrowBuilder: (context, arrow) => Center(
      child: CustomPaint(
        painter: _Arrow(right: arrow.pointsRight),
        size: const Size(22, 16),
      ),
    ),
    weekdayBuilder: (context, day) => Center(
      child: Handwriting(day.label[0], size: 13, color: Ink.pencil),
    ),
    dayBuilder: (context, day) => Drawing(
      on: day.selected,
      builder: (context, drawn) => CustomPaint(
        painter: _DayInk(day, drawn, isPast: day.date.isBefore(today)),
        child: SizedBox.fromSize(
          size: day.size,
          child: Center(child: Handwriting('${day.date.day}', size: 18)),
        ),
      ),
    ),
    monthYearBuilder: (context, shown) => GridView.count(
      crossAxisCount: 3,
      childAspectRatio: 1.6,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        for (final (i, month) in _months.indexed)
          RawGlassButton(
            onPressed: () => shown.onChanged(DateTime(shown.month.year, i + 1)),
            builder: (context, details) => Center(child: details.label),
            child: Handwriting(
              month,
              size: 24,
              color: i + 1 == shown.month.month ? Ink.red : Ink.blue,
            ),
          ),
      ],
    ),
  );
}

class _DayInk(
  final GlassDatePickerDayDetails day,
  final double drawn, {
  required final bool isPast,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final seed = day.date.day * 31;
    final cell = Rect.fromCenter(
      center: size.center(Offset.zero),
      width: 34,
      height: 32,
    );
    if (day.date.weekday > DateTime.friday) {
      canvas.drawPath(
        Ink.scribble(cell.deflate(2), seed, step: 4.5),
        Ink.pen(Ink.tape.withValues(alpha: 0.5), 3),
      );
    }
    if (isPast) {
      canvas.drawPath(
        Ink.line(
          cell.bottomLeft + const Offset(4, -5),
          cell.topRight + const Offset(-4, 5),
          seed,
        ),
        Ink.pen(Ink.pencil, 1.4),
      );
    }
    if (day.today) {
      for (final y in const [-3.0, 0.5]) {
        canvas.drawPath(
          Ink.line(
            cell.bottomLeft + Offset(6, y),
            cell.bottomRight + Offset(-6, y - 1),
            seed + y.toInt(),
          ),
          Ink.pen(Ink.blue, 1.5),
        );
      }
    }
    if (drawn > 0) {
      canvas.drawPath(
        Ink.part(Ink.loop(cell.inflate(3), seed), drawn),
        Ink.pen(Ink.red, 2.6),
      );
    }
  }

  @override
  bool shouldRepaint(_DayInk oldDelegate) =>
      day != oldDelegate.day ||
      drawn != oldDelegate.drawn ||
      isPast != oldDelegate.isPast;
}
```

A chore is a `RawGlassListRow`. Its `highlight` comes and goes as the gray of a touched row does on
iOS. On paper it is a yellow marker:

`website/demos/lib/demos/raw/_ink.dart`

```dart
/// A line of a list: a marker runs under it while a finger is on it, and
/// a pen crosses it out.
class const PaperTask({
  required final String title,
  required final bool done,
  required final VoidCallback? onPressed,
  super.key,
}) extends StatelessWidget {
  static const double _size = 19;

  @override
  Widget build(BuildContext context) => RawGlassListRow(
    onPressed: onPressed,
    selected: done,
    builder: (context, details) => CustomPaint(
      painter: _Marker(details.highlight),
      child: Drawing(
        on: done,
        builder: (context, drawn) => CustomPaint(
          foregroundPainter: _Crossing(
            title.hashCode % 997,
            Handwriting.widthOf(title, _size),
            drawn,
          ),
          child: SizedBox(
            height: 40,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 34),
                child: Handwriting(title, size: _size),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Marker(final ValueListenable<double> highlight) extends CustomPainter {
  this : super(repaint: highlight);

  @override
  void paint(Canvas canvas, Size size) {
    if (highlight.value == 0) return;
    canvas.drawPath(
      Ink.line(
        Offset(8, size.height * 0.55),
        Offset(8 + (size.width - 16) * highlight.value, size.height * 0.5),
        5,
      ),
      Ink.pen(Ink.marker, size.height * 0.62)..strokeCap = StrokeCap.square,
    );
  }

  @override
  bool shouldRepaint(_Marker oldDelegate) => highlight != oldDelegate.highlight;
}

class _Crossing(final int seed, final double width, final double drawn)
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final box = Rect.fromCenter(center: Offset(14, y), width: 17, height: 17);
    canvas.drawPath(Ink.box(box, seed), Ink.pen(Ink.blue, 1.7));
    if (drawn == 0) return;
    final strokes = Path()
      ..addPath(
        Ink.through([
          box.centerLeft + const Offset(2, 0),
          box.bottomCenter + const Offset(0, -2),
          box.bottomCenter + const Offset(0, -2),
          box.topRight + const Offset(6, -6),
        ]),
        Offset.zero,
      )
      ..addPath(
        Ink.line(Offset(31, y + 3), Offset(38 + width, y - 1), seed),
        Offset.zero,
      );
    canvas.drawPath(Ink.part(strokes, drawn), Ink.pen(Ink.red, 2.4));
  }

  @override
  bool shouldRepaint(_Crossing oldDelegate) =>
      drawn != oldDelegate.drawn || width != oldDelegate.width;
}
```

The pencil lies on its line and writes when it is held:

`website/demos/lib/demos/raw/_ink.dart`

```dart
/// A slider that is a pencil: it leaves its line behind, and lifts off the
/// paper with the finger that takes it.
class const PencilSlider({
  required final double value,
  required final ValueChanged<double>? onChanged,
  required final String semanticLabel,
  final double min = 0,
  final double max = 1,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassSlider(
    value: value,
    min: min,
    max: max,
    onChanged: onChanged,
    semanticLabel: semanticLabel,
    metrics: GlassSliderMetrics.ios.copyWith(
      height: 44,
      thumbSize: const Size(28, 28),
      liftedThumbSize: const Size(34, 34),
    ),
    builder: (context, details) => CustomPaint(
      painter: _Pencil(details.thumb),
      size: Size.infinite,
    ),
  );
}

class _Pencil(final MotionSelection<GlassFrame> thumb) extends CustomPainter {
  this : super(repaint: thumb);

  @override
  void paint(Canvas canvas, Size size) {
    final GlassFrame(:rect, :lift) = thumb.value;
    final tip = Offset(rect!.center.dx, size.height * 0.72);
    canvas
      ..drawPath(
        Ink.line(Offset(4, tip.dy), Offset(size.width - 4, tip.dy), 11),
        Ink.pen(Ink.pencil.withValues(alpha: 0.5), 1.2),
      )
      ..drawPath(
        Ink.scribble(
          Rect.fromLTRB(6, tip.dy - 13, tip.dx, tip.dy + 8),
          2,
          step: 4,
        ),
        Ink.pen(Ink.red, 2.2),
      );
    _body(
      canvas,
      tip + Offset(9 * lift, 7 * lift),
      0.5 + 0.1 * lift,
      shadow: true,
    );
    _body(canvas, tip - Offset(0, 7 * lift), 0.5 + 0.1 * lift);
  }

  void _body(Canvas canvas, Offset tip, double lean, {bool shadow = false}) {
    canvas
      ..save()
      ..translate(tip.dx, tip.dy)
      ..rotate(lean);
    void piece(Color color, List<Offset> corners) => canvas.drawPath(
      Path()..addPolygon(corners, true),
      Paint()
        ..color = shadow ? const Color(0x22000000) : color
        ..maskFilter = shadow
            ? const MaskFilter.blur(BlurStyle.normal, 3)
            : null,
    );
    piece(const Color(0xFFF0D3A4), const [
      Offset.zero,
      Offset(7, -17),
      Offset(-7, -17),
    ]);
    piece(Ink.red, const [Offset.zero, Offset(2.6, -6), Offset(-2.6, -6)]);
    for (final (color, left, right) in const [
      (Color(0xFFB9301B), -7.0, -2.5),
      (Ink.red, -2.5, 2.5),
      (Color(0xFFF2674F), 2.5, 7.0),
    ]) {
      piece(color, [
        Offset(left, -16),
        Offset(right, -16),
        Offset(right, -66),
        Offset(left, -66),
      ]);
    }
    piece(const Color(0xFFD9D4C6), const [
      Offset(-7, -66),
      Offset(7, -66),
      Offset(7, -73),
      Offset(-7, -73),
    ]);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Pencil oldDelegate) => thumb != oldDelegate.thumb;
}
```

### A tape deck

Here everything has weight. Light falls from above, keys sink, levers throw a shadow, and lamps glow
behind dark glass.

*Recording: An orange tape deck with turning reels, a red seven segment counter, a thumbwheel, a knob, four faders, eight drum pads and four piano keys. A finger pushes a fader up, turns the knob, lights two pads and slides from one key to the next, which sinks as the held one rises.*

```dart
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/raw/_deck.dart';

class const TapeDeck({super.key}) extends StatefulWidget {
  @override
  State<TapeDeck> createState() => _TapeDeckState();
}

class _TapeDeckState()
    extends State<TapeDeck>
    with SingleTickerProviderStateMixin {
  static const _transport = [
    (label: 'Rewind', icon: CupertinoIcons.backward_fill),
    (label: 'Play', icon: CupertinoIcons.play_fill),
    (label: 'Stop', icon: CupertinoIcons.stop_fill),
    (label: 'Record', icon: CupertinoIcons.circle_fill),
  ];
  static const _tracks = ['Kick', 'Bass', 'Keys', 'Room'];

  late final _reels = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..repeat();
  final _levels = [0.8, 0.55, 0.65, 0.3];
  final _steps = {0, 3, 4, 6};
  var _key = 1;
  var _tempo = 118;
  var _drive = 0.4;

  @override
  void dispose() {
    _reels.dispose();
    super.dispose();
  }

  void _press(int key) {
    setState(() => _key = key);
    key == 2 ? _reels.stop() : _reels.repeat();
  }

  @override
  Widget build(BuildContext context) => DeckCase(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 30),
      child: Column(
        spacing: 16,
        children: [
          const Expanded(child: SpeakerHoles()),
          SizedBox(height: 156, child: Reels(turned: _reels, left: 0.7)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              LampDigits('$_tempo', height: 56, semanticLabel: 'Tempo $_tempo'),
              ThumbWheel(
                value: _tempo,
                first: 60,
                count: 120,
                semanticLabel: 'Tempo',
                onChanged: (tempo) => setState(() => _tempo = tempo),
              ),
              Knob(
                value: _drive,
                size: 92,
                semanticLabel: 'Drive',
                onChanged: (drive) => setState(() => _drive = drive),
              ),
            ],
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              for (final (i, track) in _tracks.indexed)
                Column(
                  spacing: 6,
                  children: [
                    RotatedBox(
                      quarterTurns: 3,
                      child: SizedBox(
                        width: 158,
                        child: Fader(
                          value: _levels[i],
                          semanticLabel: track,
                          onChanged: (level) =>
                              setState(() => _levels[i] = level),
                        ),
                      ),
                    ),
                    Text(track.toUpperCase(), style: Deck.print(11)),
                  ],
                ),
            ],
          ),
          Row(
            spacing: 7,
            children: [
              for (var step = 0; step < 8; step++)
                Expanded(
                  child: Pad(
                    on: _steps.contains(step),
                    semanticLabel: 'Step ${step + 1}',
                    onPressed: () => setState(
                      () => _steps.remove(step) || _steps.add(step),
                    ),
                  ),
                ),
            ],
          ),
          DeckKeys(
            keys: _transport,
            selected: _key,
            semanticLabel: 'Tape',
            onChanged: _press,
          ),
        ],
      ),
    ),
  );
}
```

`DeckCase`, `SpeakerHoles`, `Reels`, `LampDigits`, `ThumbWheel`, `Knob`, `Fader`, `Deck`, `Pad` and `DeckKeys` are in a file beside this one.

The keys are a `RawGlassSelector`. There is no lens to be seen: each key asks how much of the lens
stands over it and sinks by that much, so the old key rises exactly as the new one goes down.

`website/demos/lib/demos/raw/_deck.dart`

```dart
/// Piano keys of a tape deck, one held down at a time. There is no lens to
/// see: a key sinks by how much of the lens is over it, so a finger that
/// slides along the row plays them.
class const DeckKeys({
  required final List<DeckKey> keys,
  required final int selected,
  required final ValueChanged<int>? onChanged,
  required final String semanticLabel,
  final double height = 72,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassSelector(
    itemCount: keys.length,
    selectedIndex: selected,
    onChanged: onChanged,
    semanticLabel: semanticLabel,
    itemLabels: [for (final key in keys) key.label],
    layout: SegmentedSelectorLayout(
      metrics: GlassSegmentedMetrics(height: height, inset: 0, padding: 20),
    ),
    itemBuilder: (context, item) => const SizedBox.shrink(),
    builder: (context, details) => CustomPaint(
      painter: _KeysPainter(keys, details.lens, Directionality.of(context)),
      child: details.items(),
    ),
  );
}

class _KeysPainter(
  final List<DeckKey> keys,
  final MotionSelection<GlassFrame> lens,
  final TextDirection direction,
) extends CustomPainter {
  this : super(repaint: lens);

  static const _travel = 9.0;

  @override
  void paint(Canvas canvas, Size size) {
    final over = lens.value.rect?.center.dx ?? 0;
    final width = size.width / keys.length;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        (Offset.zero & size).inflate(4),
        const Radius.circular(9),
      ),
      Deck.fill(Deck.dark),
    );
    for (final (i, key) in keys.indexed) {
      final at = direction == TextDirection.ltr ? i : keys.length - 1 - i;
      final down = (1 - ((at + 0.5) * width - over).abs() / width).clamp(
        0.0,
        1.0,
      );
      _key(
        canvas,
        Rect.fromLTWH(at * width + 1.5, 0, width - 3, size.height),
        key,
        down,
      );
    }
  }

  void _key(Canvas canvas, Rect slot, DeckKey key, double down) {
    final top = slot.top + _travel * down;
    final face = Rect.fromLTRB(slot.left, top, slot.right, slot.bottom - 14);
    final front = Rect.fromLTRB(
      slot.left,
      face.bottom - 3,
      slot.right,
      slot.bottom,
    );
    final shade = Color.lerp(Deck.cream, const Color(0xFFD9CDB4), down)!;
    canvas
      ..drawRRect(
        RRect.fromRectAndCorners(
          front,
          bottomLeft: const Radius.circular(5),
          bottomRight: const Radius.circular(5),
        ),
        Deck.shaded(front, const [Color(0xFFC9BC9F), Color(0xFF97896B)]),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(face, const Radius.circular(5)),
        Deck.shaded(face, [shade, Color.lerp(shade, Deck.dark, 0.07)!]),
      )
      ..drawRect(
        Rect.fromLTWH(face.left + 5, face.top + 1.5, face.width - 10, 1.5),
        Deck.fill(const Color(0xCCFFFFFF)),
      );
    final icon = key.icon;
    if (icon != null) {
      Deck.words(
        canvas,
        String.fromCharCode(icon.codePoint),
        TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: 21,
          color: Deck.dark,
        ),
        face.center - const Offset(0, 2),
      );
    } else {
      Deck.words(
        canvas,
        key.label.toUpperCase(),
        Deck.print(12, Deck.dark),
        face.center,
      );
    }
    Deck.bulb(canvas, face.topCenter + const Offset(0, 10), 2.6, down);
  }

  @override
  bool shouldRepaint(_KeysPainter oldDelegate) =>
      keys != oldDelegate.keys || lens != oldDelegate.lens;
}
```

The knob is a `RawGlassSlider` with `showsThumb: false`. That makes the whole box its handle, and the
builder turns the fill into an angle:

`website/demos/lib/demos/raw/_deck.dart`

```dart
/// A slider does not have to be a line. Without a thumb the whole box takes
/// the drag, and the fill says how far to turn.
class const Knob({
  required final double value,
  required final ValueChanged<double>? onChanged,
  required final String semanticLabel,
  final double size = 76,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: size,
    child: RawGlassSlider(
      value: value,
      onChanged: onChanged,
      semanticLabel: semanticLabel,
      showsThumb: false,
      metrics: GlassSliderMetrics.ios.copyWith(height: size),
      builder: (context, details) => CustomPaint(
        painter: _KnobPainter(details.fill, details.track),
        size: Size.infinite,
      ),
    ),
  );
}

class _KnobPainter(
  final MotionSelection<GlassFrame> fill,
  final MotionSelection<GlassFrame> track,
) extends CustomPainter {
  this : super(repaint: Listenable.merge([fill, track]));

  static const _sweep = 1.5 * math.pi;

  @override
  void paint(Canvas canvas, Size size) {
    final turned = (fill.value.rect!.width / track.value.rect!.width).clamp(
      0.0,
      1.0,
    );
    final middle = size.center(Offset.zero);
    final radius = size.shortestSide / 2 - 11;
    canvas
      ..translate(middle.dx, middle.dy)
      ..save()
      ..rotate(0.75 * math.pi);
    for (var i = 0; i <= 14; i++) {
      final lit = i / 14 <= turned + 0.001;
      canvas
        ..drawLine(
          Offset(radius + 4, 0),
          Offset(radius + 10, 0),
          Deck.fill(lit ? Deck.cream : const Color(0x55000000))
            ..strokeWidth = 2.5,
        )
        ..rotate(_sweep / 14);
    }
    final disc = Rect.fromCircle(center: Offset.zero, radius: radius);
    canvas
      ..restore()
      ..drawCircle(
        const Offset(0, 7),
        radius,
        Deck.blurred(const Color(0x80000000), 6),
      )
      ..drawCircle(
        Offset.zero,
        radius,
        Deck.shaded(disc, const [Color(0xFF4A4340), Color(0xFF120F0E)]),
      )
      ..drawCircle(
        Offset.zero,
        radius - 6,
        Deck.shaded(disc, const [Color(0xFF231F1D), Color(0xFF3A3431)]),
      )
      ..rotate(0.75 * math.pi + _sweep * turned)
      ..drawRRect(
        RRect.fromLTRBR(
          radius - 17,
          -2,
          radius - 3,
          2,
          const Radius.circular(2),
        ),
        Deck.fill(Deck.lamp),
      );
  }

  @override
  bool shouldRepaint(_KnobPainter oldDelegate) => fill != oldDelegate.fill;
}
```

A fader is a slider in a `RotatedBox`:

`website/demos/lib/demos/raw/_deck.dart`

```dart
/// A mixer's fader. It lies on its side as a slider does; a `RotatedBox`
/// stands it up, and its drag with it.
class const Fader({
  required final double value,
  required final ValueChanged<double>? onChanged,
  required final String semanticLabel,
  final double min = 0,
  final double max = 1,
  final Color color = Deck.lamp,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => RawGlassSlider(
    value: value,
    min: min,
    max: max,
    onChanged: onChanged,
    semanticLabel: semanticLabel,
    metrics: GlassSliderMetrics.ios.copyWith(
      height: 44,
      trackHeight: 6,
      thumbSize: const Size(28, 38),
      liftedThumbSize: const Size(31, 42),
    ),
    builder: (context, details) => CustomPaint(
      painter: _FaderPainter(details.thumb, color),
      size: Size.infinite,
    ),
  );
}

class _FaderPainter(final MotionSelection<GlassFrame> thumb, final Color color)
    extends CustomPainter {
  this : super(repaint: thumb);

  @override
  void paint(Canvas canvas, Size size) {
    final GlassFrame(:rect, :lift) = thumb.value;
    final cap = rect!;
    final y = size.height / 2;
    for (var i = 0; i <= 10; i++) {
      final x = 14 + i * (size.width - 28) / 10;
      final reach = i % 5 == 0 ? 17.0 : 12.0;
      canvas.drawLine(
        Offset(x, y - reach),
        Offset(x, y + reach),
        Deck.fill(Deck.dark.withValues(alpha: 0.45))..strokeWidth = 1.5,
      );
    }
    final slot = RRect.fromLTRBR(
      2,
      y - 4,
      size.width - 2,
      y + 4,
      const Radius.circular(4),
    );
    canvas
      ..drawRRect(slot, Deck.fill(Deck.dark))
      ..drawRRect(
        RRect.fromLTRBR(
          5,
          y - 1.5,
          cap.center.dx,
          y + 1.5,
          const Radius.circular(2),
        ),
        Deck.fill(color),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          cap.inflate(1 + 3 * lift),
          const Radius.circular(6),
        ),
        Deck.blurred(const Color(0x99000000), 3 + 5 * lift),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(cap, const Radius.circular(4)),
        Deck.shaded(
          cap,
          const [
            Color(0xFFB9AD92),
            Deck.cream,
            Color(0xFFD8CCB2),
            Deck.cream,
            Color(0xFFA2957A),
          ],
          across: true,
        ),
      );
    for (final x in const [-8.0, -4.5, 4.5, 8.0]) {
      canvas.drawRect(
        Rect.fromCenter(
          center: cap.center.translate(x, 0),
          width: 1,
          height: cap.height - 6,
        ),
        Deck.fill(const Color(0x55000000)),
      );
    }
    canvas.drawRect(
      Rect.fromCenter(center: cap.center, width: 2.5, height: cap.height),
      Deck.fill(color),
    );
  }

  @override
  bool shouldRepaint(_FaderPainter oldDelegate) =>
      thumb != oldDelegate.thumb || color != oldDelegate.color;
}
```

## Every core

| Core | Drawn by the package as | What your drawing gets |
| --- | --- | --- |
| `RawGlassButton` | [Button](widgets/button) | `body`: how it swells, leans and glows |
| `RawGlassSwitch` | [Switch](widgets/switch) | `thumb`, `progress` |
| `RawGlassSlider` | [Slider](widgets/slider) | `track`, `fill`, `thumb`, and the places of the `ticks` |
| `RawGlassStepper` | [Stepper](widgets/stepper) | The `pressed` half and whether each half can go on. Nothing moves. |
| `RawGlassSelector` | [Segmented control](widgets/segmented-control), [Tab bar](widgets/tab-bar) | `lens`, `body`, and `items`, which lays the items out around the lens |
| `RawGlassPageControl` | [Page control](widgets/page-control) | `pose`: every indicator's place and size |
| `RawGlassWheel` | [Picker](widgets/picker), [Date and time pickers](widgets/date-picker) | It turns the rows you give it. `selectionBuilder` draws over the selected one, with the wheel's states. |
| `RawGlassDatePicker` | [Date and time pickers](widgets/date-picker) | One builder each for the days, the title, the arrows, the weekdays and the month wheels |
| `RawGlassTextField` | [Text field](widgets/text-field), [Text view](widgets/text-view) | `text`, which places the editable text in your look |
| `RawGlassSearchField` | [Search field](widgets/search-field) | `frame` and `text` |
| `RawGlassList`, `RawGlassReorderHandle` | [List](widgets/list), [Editing a list](widgets/list-editing) | How far a dragged row is lifted |
| `RawGlassListRow` | [List](widgets/list) | `highlight` |
| `RawGlassSwipeActions` | [Swipe actions](widgets/swipe-actions) | One builder an action, with its states, whether a full swipe stretches it and whether the room is tight |
| `RawGlassSectionIndex` | [Section index](widgets/section-index) | A builder for a title, plain text without one, and one for the strip |
| `RawGlassSliverRefreshControl` | [Pull to refresh](widgets/refresh) | `reveal`, `spin` |
| `RawGlassSheet` | [Sheet](widgets/sheet) | Builders for the background, the drag handle and the content |
| `RawGlassPopover` | [Popover](widgets/popover) | The outline with its arrow, for the glass behind your content |

Every page in the middle column has a raw demo, and explains its details field by field. Alone they
come from `package:apple_liquid_glass/raw.dart`, for a design system that shouldn't see the glass
widgets.

The last two are not widgets to put on a page. They stand in a route or an overlay that you show, and
take the motion that opens and closes them: a `SheetMotion` and a `PopoverMotion`. For a sheet of your
own look you rarely need that, since `GlassSheetStyle` takes the same two builders.

Menus, alerts, toasts, tooltips, navigation bars and toolbars have no core. A menu's style takes
builders for its rows, its header and its highlight, an alert's and a tooltip's take one for the
panel, a toast shows any widget you return, and a bar places any widget you put on it. Two raw pieces
connect your controls to them: a [source](widgets/raw-source), so a menu can grow out of a button you
drew, and a [tooltip scope](widgets/tooltip#write-another-tooltip), so a tooltip can name it.

If what you want to build is no iOS control at all, start from
[the parts the cores are made of](motion/own-control).

### What each one says and plays

A core can't read what you paint, so it asks for the words. Its haptics answer a finger and stay
silent for keys and screen readers. The wheel alone ticks for its keys too:

| Core | Words from you | Haptics |
| --- | --- | --- |
| `RawGlassButton` | None for a text. `semanticLabel` for a glyph | None |
| `RawGlassSwitch` | `semanticLabel` | A light impact when a touch flips it |
| `RawGlassSlider` | `semanticLabel`, and `semanticFormatterCallback` where a percentage says little | A tick at each of its `ticks`, a light impact at an end |
| `RawGlassStepper` | `semanticLabel`, and `semanticFormatterCallback` for a unit | None |
| `RawGlassSelector` | `itemLabels`: an item without one has no name | None |
| `RawGlassPageControl` | `semanticLabel`. It reads the page and the count itself | A tick for each page a finger slides to |
| `RawGlassWheel` | `semanticLabel` and `rowLabel`: without `rowLabel` it reads no value | A tick for each row |
| `RawGlassDatePicker` | None. It reads the dates | None |
| `RawGlassTextField`, `RawGlassSearchField` | `semanticLabel`. A search field has a word of its own | A tick when a hold takes the caret |
| `RawGlassListRow`, `RawGlassReorderHandle` | None. The row's content is read, and the handle says Reorder | None |
| `RawGlassSwipeActions` | None. It reads each action's title | A light impact when a full swipe takes over, a tick when it lets go |
| `RawGlassSectionIndex` | None. It reads the titles | A tick for each title |
| `RawGlassSliverRefreshControl` | None | A light impact as the refresh starts |

To add one of your own, call `MotionHaptic.selection.play(context)` where the value changes.
`MotionHaptic` comes from `package:apple_liquid_glass/motion.dart`, and a `MotionHapticScope` above
turns your haptics off together with the core's.

## Before you ship

The rest is yours to check:

- **Disabled.** Draw it. The core takes no touch and says so to a screen reader, and the look stays
  as it was unless you read `WidgetState.disabled`.
- **Focus.** Show `WidgetState.focused`. A control has it for a keyboard and not for a finger, a text
  field for as long as it is edited.
- **Room for a finger.** A target grows to 44 points only inside the parent's box. A small button in a
  tight row stays small.
- **Colors.** `GlassColors.systemRed` and its kin change with the light and dark setting. Call
  `resolveFrom(context)` before you give one to a `Paint` or an `Icon`: unresolved it fails an assert
  in debug, and in release it stays the light one.
- **Right to left.** The rects are already mirrored. An arrow or a word in your painter is not.
- **Text size and contrast.** `GlassTextScale.of` and `MediaQuery.highContrastOf` say what the reader
  asked for.
- **Your own motion.** Reduce Motion calms the core. An animation that you add has to ask for
  itself.

## Test it

The helpers of `apple_liquid_glass_test` look for the core, so they work on your controls as they do
on the glass ones. This is the bus app from above. The window gives it room, because the letters of
Flutter's test font are wider than any real ones:

```dart
testWidgets('three riders to the airport', (tester) async {
  const GlassTestWindow('roomy', size: Size(800, 900)).apply(tester);
  await tester.pumpWidget(const GlassTestApp(home: NightLine()));
  await tester.setGlassSlider(find.byType(LineMap), 6);
  await tester.stepGlassStepper(find.byType(TransitStepper));
  expect(find.text('PAY 13.50'), findsOneWidget);
});
```

`setGlassSlider` drags the thumb with a finger, at the place where the core has it. No helper looks at
your painter. Whether it draws the thumb under that finger is for a [golden](testing/goldens) to show.
