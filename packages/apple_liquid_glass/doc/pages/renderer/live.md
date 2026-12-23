---
title: Glass that moves
names: LiquidGlassLayerFrame, LiquidGlassShapeFrame, LiquidGlassVisibility
---

# Glass that moves

Move, stretch, tint and fade glass by writing a value every frame. No widget rebuilds and nothing lays out again.

*Recording: A finger pulls a glass player pill over a photo of an aurora. The pill follows, stretches along the pull, and springs back when the finger lets go.*

```dart
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

class const PlayerPill({super.key}) extends StatefulWidget {
  @override
  State<PlayerPill> createState() => _PlayerPillState();
}

class _PlayerPillState()
    extends State<PlayerPill>
    with SingleTickerProviderStateMixin {
  static const _size = Size(260, 88);
  static const _shape = LiquidRoundedSuperellipse(radius: 44);

  final _frame = ValueNotifier(const LiquidGlassShapeFrame(shape: _shape));
  late final AnimationController _home = AnimationController.unbounded(
    vsync: this,
  )..addListener(() => _place(_from * _home.value));
  var _pull = Offset.zero;
  var _from = Offset.zero;

  void _place(Offset pull) {
    _pull = pull;
    final along = pull.dx.abs() / 1000;
    final across = pull.dy.abs() / 1000;
    _frame.value = LiquidGlassShapeFrame(
      shape: _shape,
      rect: pull * 0.6 & _size,
      scaleX: 1 + along - across,
      scaleY: 1 + across - along,
    );
  }

  void _letGo(DragEndDetails _) {
    _from = _pull;
    _home.animateWith(
      SpringSimulation(
        SpringDescription.withDurationAndBounce(bounce: 0.5),
        1,
        0,
        0,
      ),
    );
  }

  @override
  void dispose() {
    _home.dispose();
    _frame.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onPanDown: (_) => _home.stop(),
    onPanUpdate: (drag) => _place(_pull + drag.delta),
    onPanEnd: _letGo,
    child: LiquidGlassLayer(
      child: LiquidGlass.live(
        frame: _frame,
        child: SizedBox.fromSize(size: _size, child: const Transport()),
      ),
    ),
  );
}

class const Transport({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const IconTheme(
    data: IconThemeData(size: 34, color: Color(0xFFFFFFFF)),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        Icon(CupertinoIcons.backward_fill),
        Icon(CupertinoIcons.play_fill, size: 42),
        Icon(CupertinoIcons.forward_fill),
      ],
    ),
  );
}
```

## Use it

`LiquidGlass.live` takes its shape from a listenable. Hold a `ValueNotifier` of a
`LiquidGlassShapeFrame`, write a new frame whenever something changes, and the glass draws it:

```dart
final frame = ValueNotifier(
  const LiquidGlassShapeFrame(shape: LiquidOval()),
);

Widget build(BuildContext context) => LiquidGlassLayer(
  child: LiquidGlass.live(
    frame: frame,
    child: const SizedBox.square(dimension: 96),
  ),
);
```

The frame goes straight to the render object. In the demo above `build` runs once, however long you
pull, and nothing under the glass is laid out again. The more a page holds, the more
[a rebuild in every frame](renderer/performance#keep-the-page-still) would cost on top of the glass.

A value you write after layout, from a scroll listener or a render object of your own, still shows in
the same frame.

The renderer has no animations and reads no touches. Where the values come from is up to you: an
`AnimationController`, a gesture, a physics simulation, or the springs of
[the motion library](motion/values).

Glass is no target for a touch either, only its child is. A detector around it that should take the whole
surface needs `HitTestBehavior.opaque`, as in the demo. Without it a touch beside the icons falls through.

## What a frame says

A `LiquidGlassShapeFrame` holds everything about one shape that can change in a frame:

| Field | What it says |
| --- | --- |
| `shape` | the outline, the only one you have to give |
| `rect` | where the body is in the box the glass was laid out in; null fills the box |
| `scaleX`, `scaleY` | a scale of the finished body about its center |
| `restingSize` | for a shape of a [blend group](renderer/blending) that grows into place or shrinks away: the size it rests at. The group bends and blurs by it, so the other shapes hold still. Null is the size of the box |
| `tint` | a [tint](renderer/color) for this shape |
| `visibility` | how much of the glass is there, from 0 to 1 |
| `glow` | [light under a finger](renderer/light) |

Frames compare by value, so writing an equal one costs nothing. A frame that differs only in its
place writes only the place.

`LiquidGlass.shape` is null on live glass, since the frame has it. A frame may also change the kind of
shape, from an oval to a rounded rectangle, though only two shapes of one kind lerp into each other.

## Grow a button into a panel

Lay the glass out at its largest and let `LiquidGlassShapeFrame.rect` say how much of the box it
fills now. The child keeps the size it was laid out at, stays centered on the body and is clipped to
it, so its text never wraps differently on the way:

*Recording: A tap on a small glass capsule with a running time grows it into a panel with a title and three buttons. A second tap closes it.*

```dart
static const _open = Size(320, 200);
static const _closed = Rect.fromLTWH(92, 74, 136, 52);

late final _frame = ValueNotifier(_frameAt(0));
late final AnimationController _openness = AnimationController(
  vsync: this,
  duration: const Duration(milliseconds: 420),
)..addListener(() => _frame.value = _frameAt(_openness.value));

LiquidGlassShapeFrame _frameAt(double value) {
  final t = Curves.easeInOutCubicEmphasized.transform(value);
  return LiquidGlassShapeFrame(
    shape: LiquidRoundedSuperellipse(radius: 26 + 18 * t),
    rect: Rect.lerp(_closed, Offset.zero & _open, t),
  );
}
```

Two things follow from the box staying where it is:

- **Touches** land where the glass was laid out. The closed timer opens on a tap anywhere in the open
  panel's box. If that is too much, put the detector around a smaller widget in the child. Buttons in
  the child stay where they were laid out too, so wrap them in an `IgnorePointer` while the panel is
  closed.
- **Neighbors** don't make room. Move them yourself, or lay the glass out again once it rests.

`LiquidGlassShapeFrame.rect` changes the outline, so the corner radius stays what the shape says.
`LiquidGlassShapeFrame.scaleX` and `LiquidGlassShapeFrame.scaleY` scale the finished body about its
center, corners, glow and child included, as a transform does. Squash and stretch are scales; growing
is a rect.

`LiquidGlassShapeFrame.bodyIn` does that arithmetic for you when you draw something that has to stay
on the glass. It returns a `LiquidGlassBody`: `LiquidGlassBody.rect` is the body before its scale,
`LiquidGlassBody.drawnRect` after it, and `LiquidGlassBody.toBox` the matrix from its coordinates to
those of the box, or null where the two are the same.

## Lift a lens

The lenses iOS raises out of a held control are settings of the layer, so a layer can be live too.
`LiquidGlassLayer.live` listens to a `LiquidGlassLayerFrame`. Here one controller drives both: the lift
goes to the layer, the place to the shape.

*Recording: A finger holds the selection on a bar with Day, Week, Month and Year. It lifts into a clear lens, bends the words as it slides over them, and settles on Year.*

```dart
static LiquidGlassLayerFrame _lifted(double lift) => LiquidGlassLayerFrame(
  settings: LiquidGlassSettings.ios27Lens(lift: lift),
);

static LiquidGlassShapeFrame _at(double x, {double lift = 0}) =>
    LiquidGlassShapeFrame(
      shape: _shape,
      rect: Rect.fromLTWH(x + 8, 8, 100, 68).inflate(6 * lift),
    );

void _write() {
  _lens.value = _at(_x, lift: _lift.value);
  _glass.value = _lifted(_lift.value);
}
```

*Live glass on the page: A selection lens over large type, with a slider for its lift*

At 0 the lens rests. As it lifts, its edge starts to bend what lies under it and to pull in its surroundings.

- `settings`: `LiquidGlassSettings`. The layer's glass this frame.
- `field`: `LiquidGlassField?`. The distance field of the one body the layer's shapes form, as `LiquidGlassLayer.field`.
- `contentBlurSigma`: `double`. The sigma, in logical pixels, of a Gaussian blur over the layer's glass and its child together, as glass that appears in place blurs on iOS; zero for none.

`LiquidGlassLayerFrame.contentBlurSigma` is for glass that dissolves: it blurs the glass and its child
together, after the glass is drawn. It needs a copy of the page to do so, which means
[the composer](renderer/composer). Glass that reads the screen draws sharp whatever the value.

Glass in the child of a live layer's shape gets a layer of its own, with the settings of the frame
that was last built. Give it its own `LiquidGlassLayer` if it has to follow.

## Let glass appear

`LiquidGlassVisibility` fades glass the way iOS does. On the way out the refraction flattens to
nothing, the light and the blur fade, and the child fades with them:

*Recording: Four round clear glass buttons over a city at night dissolve into the photo on a tap and form again on the next.*

```dart
child: TweenAnimationBuilder(
  tween: Tween(end: _shown ? 1.0 : 0.0),
  duration: const Duration(milliseconds: 450),
  builder: (context, visibility, tools) =>
      LiquidGlassVisibility(visibility: visibility, child: tools!),
  child: const ToolRow(),
),
```

It works above a layer, between a layer and its shapes, and around one shape. Nested ones multiply:
0.5 inside 0.4 shows 0.2. It has no duration of its own, so animate the number. A frame's own `LiquidGlassShapeFrame.visibility` multiplies in too.
`LiquidGlassVisibility.of` reads the product at a place in the tree.

At 0 the children are still there and still take touches, and a layer with nothing visible stops
reading the page. Take the widget out of the tree, or put an `IgnorePointer` around it, when the
buttons should be gone for the finger as well.

Don't use `Opacity` or `FadeTransition` between a layer and its shapes: that fades the child and leaves
the glass. Around one whole layer they work. Around more than that, say two layers or a layer and a
title, Impeller draws the group into an empty pass of its own, and glass inside finds nothing to read
and turns into a flat plate. Glass that draws from a copy, with [the composer](renderer/composer),
doesn't have that limit.

A fade that stays part way has a price there. Under an `Opacity` of 0.5, a dimmed button over a list draws a new
image of the list in every frame of a scroll. In a `LiquidGlassVisibility` it draws none. A short fade in or
out is fine either way, and a debug build names glass that has drawn such images for 60 frames in a row.

## What it costs

Glass that moves runs its shader in every frame. What comes on top is the outline. The renderer has two
ways to get at it, and picks one by what is on the layer:

- **One shape alone** has its outline worked out by the shader itself. Move it, resize it, fade it, and
  nothing else is drawn.
- **Several shapes**, on one layer or on layers that share a read, have their outlines in a texture. So does one large shape, more than 64
  points on its shorter side, of regular glass or of custom glass that keeps
  `LiquidGlassCustomSettings.refractionFitsShape` on. The texture is drawn again in every frame in which
  an outline or a size changes, or in which the shapes move or fade against each other.

A layer that moves as a whole keeps its texture, and a glow never touches it. A shape that moves by
itself is cheapest on a layer by itself. In a blend group it can't be, see
[what moving a shape costs](renderer/blending#what-moving-a-shape-costs).

## Reference

### `LiquidGlass.live`

- `frame`: `ValueListenable<LiquidGlassShapeFrame>`. The frames of a live shape.
- `child`: `Widget`. What the glass lies behind.
- `clipBehavior`: `Clip`, by default `Clip.hardEdge`. How the child is clipped to the shape.

### `LiquidGlassLayer.live`

- `frame`: `ValueListenable<LiquidGlassLayerFrame>`. The frames of a live layer.
- `child`: `Widget`. The layer's content, among it the `LiquidGlass` shapes it draws.
- `backdrop`: `LiquidGlassBackdrop`, by default `const LiquidGlassBackdrop.read()`. Where the glass takes what it shows through: what lies under the layer, or a solid color, which skips the read where it is opaque. Fake glass reads what lies under it either way.

### `LiquidGlassVisibility`

- `visibility`: `double`. Visibility multiplier applied to descendant glass materials.
- `child`: `Widget`. Subtree containing glass shapes.

- LiquidGlassLayerFrame: One frame of a live `LiquidGlassLayer`: its glass, where its shapes form one body that body's field, and the blur over all it draws. A lifted lens writes its lift here every frame.
- LiquidGlassShapeFrame: One frame of a live `LiquidGlass`: its geometry, what is the shape's own (its tint and how far it has materialized), and its glow. Its look is its layer's.
- LiquidGlassVisibility: Multiplies the material visibility of descendant glass shapes.
