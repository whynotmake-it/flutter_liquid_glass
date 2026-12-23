---
title: MotionValue
words: AnimationController, AnimatedBuilder, Tween
names: ControlledValue, MotionConverter, MotionDriven, MotionSelection, MotionTransaction, MotionTransactionKey, MotionValue, MotionValueAnimation, RenderListenable, RenderListening, TextStyleMotionConverter, withAnimation, withSpring, withTransaction, withoutAnimation
---

# MotionValue

A number, an offset, a color or a type of your own that travels to its target and can be sent elsewhere at any moment.

*Recording: A finger throws the top photo of a stack to one side. It swings out, slips under the others, and the rest move up.*

```dart
void _drag(DragInteractionDetails details) =>
    _cards.first.place.target = details.translation;

void _release(DragInteractionDetails details) {
  final top = _cards.first;
  final lands = Projection.normal.landing(
    top.place.value.dx,
    details.velocity.dx,
  );
  top.place.velocity = details.velocity;
  withSpring(Spring.snappy, () {
    top.place.target = Offset.zero;
    if (lands.abs() < 160) return;
    setState(() => _cards.add(_cards.removeAt(0)));
    for (final (depth, card) in _cards.indexed) {
      card.depth.target = depth.toDouble();
    }
  });
}
```

Every card above has two values, a `place` and a `depth`. While a finger drags, the place of the
first card follows it. When it lets go, that place and the depths of all four get new targets inside
one `withSpring`, and the thrown card keeps the speed of the hand on its way to the back.

## Target, value, velocity

A `MotionValue` is made with the value it starts at and has three properties you will use:

- `target` is where it goes. Set it inside `withSpring` and the value moves there. Set it anywhere
  else and the value is there at once.
- `value` is where it is now, the one to draw.
- `velocity` is how fast it goes, per second. Read it, or set it from a finger before you give a new
  target.

```dart
final width = MotionValue<double>(120);

withSpring(Spring.snappy, () => width.target = 240);
width.value; // 120 now, and a little more in the next frame
width.target; // 240
```

Setting the target it already has does nothing, so it is safe to set it from a callback that runs
often.

Keep a value in a field of your `State`, never in `build`: a new one would start over at every
rebuild. You don't dispose it. Without listeners it takes no part in any frame, and its `value` is
worked out when you ask. A listener you add yourself is still yours to remove.

**Write the type** Write `MotionValue<double>(120)`. Without the type, `MotionValue(120)` is a value of `int`, and
  `MotionValue(Colors.teal)` one of `MaterialColor`. Neither knows how to move, and the constructor
  throws.

## Say how it changes

The animation comes from what stands around the change:

| Around the change | What happens |
| --- | --- |
| `withSpring` | moves on the spring, from its present speed |
| `withAnimation` | moves on the animation you pass: a `TimingCurve`, a `MotionSimulation`, a `Spring` |
| `withoutAnimation` | jumps, even inside a `withSpring` further out |
| nothing | jumps |

A spring and a simulation start with the speed the value has. A plain `TimingCurve` drops it, see
[Springs and curves](motion/springs).

One call animates everything changed inside it, on any widget and any page. The function runs right
away and to its end, so do the waiting first: what it changes after an `await` jumps. Of two nested
calls the inner one decides, unless one of them is `withoutAnimation`.

`delay` starts the change later. The target reads new at once, and a change that comes before the
delay is over replaces it, so fast taps don't pile up:

*Recording: Seven bars of a chart spring to new heights one after another when another week is picked.*

```dart
late final _bars = [
  for (final height in _weeks[_week]!) MotionValue<double>(height),
];

void _show(String week) {
  setState(() => _week = week);
  for (final (day, bar) in _bars.indexed) {
    withSpring(
      Spring.bouncy,
      () => bar.target = _weeks[week]![day],
      delay: day * 0.045,
    );
  }
}
```

`completion` runs when everything changed in the call has come to rest, and gets `true`. If a later
change takes one of the values over, it runs right then with `false`:

```dart
withSpring(
  Spring.smooth,
  () => height.target = 0,
  completion: (finished) {
    if (finished) onClosed();
  },
);
```

If the call changed no value, `completion` runs at once.

The change can also be a `setState`, and then it's the layout that moves. See
[Layouts that animate](motion/layout). `completion` doesn't wait for a layout.

## Draw it

A value is a `ValueListenable`, so everything in Flutter that takes one works. These do it without a
build per frame:

- `MotionTransition` moves, scales, turns, fades and blurs a child. See
  [Transitions](motion/transitions).
- `MotionDriven` sets the properties of render objects: paddings, decorations, clips.
- A `CustomPainter` with `repaint: value` paints it. Put a `RepaintBoundary` around the
  `CustomPaint`, so that only it paints again. A painter reads values and never sets them. A debug
  build throws when one does, as soon as something like a `MotionTransition` has been on the screen.
- `asAnimation` makes an `Animation<double>` of a value of doubles, for `FadeTransition` and the
  like. Its status is `forward` while the value moves, in either direction, and `completed` at rest.

A `MotionDriven` takes a `template`, a function that returns single-child widgets around an empty
place. It reads the values it needs. When one of them moves, the same render objects get their new
properties, and `child` stays as it is:

*Recording: A tap turns a photo print with a white margin into a bare photo with round corners. Three quick taps turn it back and forth.*

```dart
final _margin = MotionValue(const EdgeInsets.fromLTRB(12, 12, 12, 40));
final _corner = MotionValue(BorderRadius.circular(3));
final _paper = MotionValue(const Color(0xFFFFFFFF));
var _framed = true;

void _toggle() {
  _framed = !_framed;
  withSpring(const Spring(duration: 0.6, bounce: 0.35), () {
    _margin.target = _framed
        ? const EdgeInsets.fromLTRB(12, 12, 12, 40)
        : EdgeInsets.zero;
    _corner.target = BorderRadius.circular(_framed ? 3 : 44);
    _paper.target = _framed
        ? const Color(0xFFFFFFFF)
        : const Color(0x00FFFFFF);
  });
}

@override
Widget build(BuildContext context) => GestureDetector(
  onTap: _toggle,
  child: SizedBox(
    width: 200,
    height: 230,
    child: MotionDriven(
      template: () => DecoratedBox(
        decoration: BoxDecoration(
          color: _paper.value,
          borderRadius: _corner.value,
        ),
        child: Padding(
          padding: _margin.value.clamp(
            EdgeInsets.zero,
            EdgeInsetsGeometry.infinity,
          ),
          child: ClipRRect(borderRadius: _corner.value),
        ),
      ),
      child: Image(image: Photo.dunes.image, fit: BoxFit.cover),
    ),
  ),
);
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

The template holds widgets that make one render object with one child, such as `Padding`,
`DecoratedBox`, `ClipRRect` or `SizedBox`. A `Container` is built from several and throws. While the
values move, the chain keeps its shape: a template that adds a `Padding` halfway throws too.

A spring that overshoots goes past zero as well, and `Padding` takes no negative inset. Clamp what
can't be negative where you read it, as the print does with its margin.

## Derive one value from others

`MotionSelection` computes something from any number of values. It notes which ones the function
reads and tells its listeners once a frame, only when the result has changed:

```dart
final tilt = MotionSelection(() => offset.value.dx / 900);
final isFar = MotionSelection(() => offset.value.distance > 200);
```

`isFar` is a good thing to rebuild on: the drag moves in every frame, and it changes twice. Give
`equals` for a result that needs more than `==`, such as `listEquals` for a list.

It follows what the function reads from a `MotionValue`, a `KeyframeValue`, a `MotionSignal` or
another selection. A function that reads `MotionValue.target` follows where things go instead of where
they are. A plain field or a `ValueNotifier` isn't followed: when only that changes, no listener is
told.

`isSettled` tells whether the values under it are at rest. Ask it while something listens to the
selection; before that it answers true.

## Pick a type

These types work as they are:

| Type | Moves as |
| --- | --- |
| `double` | itself; `MotionConverter.length` and `MotionConverter.opacity` say what it measures |
| `Offset`, `Size`, `Rect`, `Radius` | their lengths |
| `EdgeInsets`, `BorderRadius` | their sides and corners |
| `Alignment` | x and y |
| `Color` | sRGB channels, kept from 0 to 1 when a spring overshoots |
| `TextStyle` | size, weight, spacing, height and color; see [Text](motion/text-and-symbols) |

`MotionConverter.of` is what looks them up, and it throws for any other type. For a type of your own,
write a converter to and from a few doubles, and each of them gets the spring:

```dart
typedef Arc = ({double start, double sweep});

final class ArcConverter extends MotionConverter<Arc> {
  const ArcConverter();

  @override
  int get dimensions => 2;

  @override
  double restFor(double swing) => 0.002;

  @override
  void write(Arc value, List<double> out) {
    out[0] = value.start;
    out[1] = value.sweep;
  }

  @override
  Arc read(List<double> values) => (start: values[0], sweep: values[1]);
}

final Arc quarter = (start: 0, sweep: pi / 2);
final slice = MotionValue(quarter, converter: const ArcConverter());
```

`restFor` is how close to the target counts as there. A spring gets ever closer without arriving, so
something has to say when the last bit is too small to see: a tenth of a point for a length, 0.002
for an opacity, a five-hundredth of the way for a bare `double`, a tenth at most. `restDistance`, a
function you give the constructor of one value, overrides it.

The same distance is one step of a value that creeps along a line. While linear curves alone move it, the
value asks for a frame each time it has gone that far, and the clock sleeps in between. A bare `double`
doesn't say what it measures, so its step is 0.0001, which nearly always means every frame. Say how far
shows, here one pixel of a phone with three to a point:

```dart
const barWidth = 300.0;
final played = MotionValue<double>(0, restDistance: () => 1 / 3 / barWidth);

void play() => withAnimation(
  const TimingCurve.linear(duration: 180),
  () => played.target = 1,
);
```

## Change it at a given time

`target` reads the clock and the transaction around it. Every value also has the same commands with
the time as an argument, which is what [a motion class](motion/motions), a painter and a test
use:

| Command | What it does |
| --- | --- |
| `retarget(t, target)` | goes to the target on a spring |
| `animate(t, target)` | the same on the `animation` you pass, a curve for one |
| `snap(t, value)` | is there, at rest |
| `setVelocity(t, velocity)` | changes the speed; a curve under way goes on as a spring |
| `setPresentation(t, value)` | puts the drawn value somewhere, with the target as it was |
| `shift(from, to)` | moves the ground under it, when the coordinates change |
| `settle(t)` | is at rest on its target from `t` on, even if it was still moving |

`valueAt` and `velocityAt` read the course at any time after the last command. That makes a value
its own chart: the pictures on [Springs and curves](motion/springs) are drawn from one. `reach(t)`
answers how far from its target it can still swing after `t`.

## Let a parent own the value

A control such as a switch shows the value its parent passes and tells the parent what a person
chose. Mix `ControlledValue` into its `State` and you get the behavior of the package's own controls: when the
parent doesn't take the new value, the control moves back; when the parent sets another one while a
finger is on it, the control waits until the finger leaves.

- `buildControl` is what you override in place of `build`.
- `syncFromWidget` returns the motion to the widget's value.
- `notifyChanged` calls the parent, at a moment when it may rebuild.
- `valueClock` is the clock of your motion.
- `userDriving` says that a finger moves the value now. It is false until you override it, and
  without it the control doesn't wait.

[Build a control](motion/own-control) goes through one.

## Send more along with a change

A layout that hears the spring of a change can hear other things too. A `MotionTransactionKey` is a
typed slot, `withTransaction` fills it around the change, and a layout reads it in the frame the
change lands in:

```dart
final backwards = MotionTransactionKey<bool>(false);

void previousMonth() => withSpring(
  Spring.smooth,
  () => withTransaction(backwards, true, () => setState(() => month--)),
);

bool get isGoingBack => MotionTransaction.layoutValue(backwards);
```

`MotionTransaction.layoutAnimation` is the animation of the same change, and
`MotionTransaction.layoutWait` how long it still waits on the clock you pass, for a render object that
places its children itself. All three are kept for that one frame, and only while a `MotionLayout` or
another `MotionResolveHost` is on the screen; without one `layoutValue` answers the default.

A render object that paints a value should listen with `addRenderListener` in place of
`addListener`. It then also hears a change made after layout, in time for the same frame's paint.
`RenderListening` adds the method to every `Listenable`; `RenderListenable` is what a value is.

## Reference

- `value`: `T`. What is on screen at the clock's time: the presentation.
- `converter`: `MotionConverter<T>?`. Maps the value to the components the animation moves.
- `restDistance`: `ValueGetter<double>?`. How far a component may still swing before it counts as at rest: the rest given at construction, asked now, else the converter's for the largest swing since the value last rested (`MotionConverter.restFor`).
- `clock`: `MotionClock?`. The clock of the ambient `target`, `value` and `velocity`, which also steps the value and publishes it to its listeners: the clock given at construction, else the owning motion's clock, else `MotionClock.instance`.
- `spring`: `Spring`, by default `Spring.smooth`. The spring the value moves on, resolved for Reduce Motion; a delayed change switches to its spring when it starts.

- ControlledValue: State mixin for a controlled widget whose parent owns the authoritative value (such as a switch or slider).
- MotionConverter: Maps a value of type `T` to the doubles an animation moves and back.
- MotionDriven: Drives any chain of single-child render-object widgets from motion values without building.
- MotionSelection: A value derived from motions, such as a card's shadow from its lift and scale: what a renderer, a transition or a widget reads.
- MotionTransaction: What the `withAnimation`, `withSpring`, `withoutAnimation` and `withTransaction` bodies leave for layout: a layout host reads `layoutAnimation`, the animation of the frame's layout changes, to slide what it lays out on the app's animation, `layoutWait`, how long it waits before they start, and `layoutValue`, what else the changes carry.
- MotionTransactionKey: A typed value that a change carries to the layout it causes, as it carries its spring: `withTransaction` sets it around the change, and a layout host reads it with `MotionTransaction.layoutValue` in the frame the change lands in.
- MotionValue: A value that moves to its target on a `Spring`, a `TimingCurve` or an app's `MotionSimulation`: what is on screen, where it is heading and how fast it goes.
- MotionValueAnimation: A `MotionValue` of a double read as a Flutter [`Animation`](https://api.flutter.dev/flutter/animation/Animation-class.html), for what the SDK animates from one: a `FadeTransition`'s opacity, a `RotationTransition`'s turns, an `AnimatedBuilder`.
- RenderListenable: A listenable that a render object also hears in the frame's resolve phase, after layout and before paint, so what draws it shows this frame's presentation.
- RenderListening: Listening to any [`Listenable`](https://pub.dev/documentation/listen/latest/listen/Listenable-class.html) as a render object does.
- TextStyleMotionConverter: A `MotionConverter` for [`TextStyle`](https://api.flutter.dev/flutter/painting/TextStyle-class.html) that interpolates `fontSize`, `fontWeight`, `letterSpacing`, `wordSpacing`, `height`, `decorationThickness`, `color` and the OpenType `variationAxes` (such as `wght`, `opsz` or `GRAD`) while keeping the non-numeric fields of `base` (`fontFamily`, `decoration`, `fontFeatures` and the like).
- withAnimation: Animates every motion value whose target `changes` sets, using `animation` (a `Spring`, a `TimingCurve` or an app's `MotionSimulation`).
- withSpring: Animates every motion value whose target `changes` sets, on `spring`.
- withTransaction: Gives `key` the `value` for the changes `changes` makes: the layout they cause reads it with `MotionTransaction.layoutValue` in the frame they land in, beside the spring of an enclosing `withSpring`.
- withoutAnimation: Makes every motion value whose target `changes` sets jump there, even inside an enclosing `withAnimation` or `withSpring`.
