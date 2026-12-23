---
title: Performance
names: LiquidGlassGroundLayer, debugPaintLiquidGlassGeometry
---

# Performance

What a frame of glass costs, what makes it cheap, and how to see the difference on your own screen.

*Recording: A finger swipes between a page with a mountain lake and a page with garden flowers. Each page carries its glass toolbar along.*

Each page says that it is opaque. As long as it moves by whole pixels, its glass is moved with it and not drawn again.

```dart
class const Ground({super.key, required final Color color, super.child})
    extends SingleChildRenderObjectWidget {
  @override
  RenderObject createRenderObject(BuildContext context) => RenderGround(color);

  @override
  void updateRenderObject(BuildContext context, RenderGround renderObject) =>
      renderObject.color = color;
}

class RenderGround(var Color _color) extends RenderProxyBox {
  Color get color => _color;
  set color(Color value) {
    if (value == _color) return;
    _color = value;
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    context.addLayer(LiquidGlassGroundLayer(offset & size, color: _color));
    super.paint(context, offset);
  }
}
```

## What a frame of glass costs

A piece of glass that has to be drawn afresh goes through three steps:

1. **Read.** Get what lies behind it, as a copy or from the screen.
2. **Blur.** Make blurred versions of that.
3. **Shade.** Run the glass shader over every pixel it covers: bend, tint, light the edge.

The first two are paid once for each read, however many pieces of glass share it. So what sets a frame's
price is how many reads it takes and how large each of them is. The number of glass widgets matters far less.

These are counts from [frame reports](renderer/frame-report) of one page, a list that scrolls under
buttons of 56 points on a view of 402 x 874 points at 3 pixels a point:

| What floats over the list | Reads | Passes | Pixels copied | Pixels shaded |
| --- | --- | --- | --- | --- |
| One button | 1 | 3 | 28k | 110k |
| Three buttons in three corners, a layer each | 2 | 6 | 135k | 540k |
| The same three on one layer as large as the screen | 1 | 3 | 791k | 3,162k |
| A button on a panel 220 points high | 2 | 3 | 231k | 1,383k |

And with the list at rest while something else on the screen draws frames:

| What floats over the list | Passes | Pixels shown from an image |
| --- | --- | --- |
| One button | 0 | 31k |
| Three buttons, a layer each | 0 | 228k |
| The same three on one layer | 0 | 2,605k |
| A button on a panel | 0 | 778k |

A screen where nothing draws at all costs nothing.

## Read copies and not the screen

This comes before everything else on the page. Without [the composer](renderer/composer) each glass reads
the screen, and one such read takes the whole frame offscreen. On a Pixel 6a a list scrolling under glass took
44 to 60 % less GPU time with it, and [other scenes](renderer/composer#turn-it-on) between 43 and 70 %.

```dart
void main() {
  installLiquidGlassComposer();
  runApp(const MyApp());
}
```

Then look for glass that still reads the screen: glass that is turned, that lies over a platform view, or that
lies over or inside a plain `BackdropFilter`. A debug build names it in the log. For that same list, turning
one button by a tenth of a radian added a pass over all 3.2 million pixels of the screen, in every frame.

## Size a layer to its glass

A layer reads one rectangle around all of its shapes. That is what you want for a row of buttons: one read, one
blur, one pass of the shader. It is wrong for three buttons in three corners, as the first table shows. Three
layers took twice the passes and a sixth of the pixels.

- Shapes side by side go on one layer.
- Shapes far apart get a layer each. The composer joins those that are close enough for it to pay.
- Rows of a list have a layer each, and share a read where nothing in a row paints under its glass. A
  `CustomPaint` or a render object of your own in the row can
  [keep them apart](renderer/composer#let-list-rows-share-a-read).

## Keep the page still

A copy is held while nothing under the glass repaints. Resting glass over a held copy is shaded once and
kept as an image. What moves beside it, between two buttons that share a copy, changes nothing. Anything
that repaints under the glass ends that, so find out what does:

- **Isolate what moves.** A spinner or a progress bar without a `RepaintBoundary` repaints with the page around
  it, and to the glass that is a new page.
- **Stop what nobody sees.** An endless animation that has scrolled out of view still asks for frames, and each
  frame draws the screen with its glass.
- **Don't rebuild the page for a value.** A `setState` high in the tree builds the page again in every frame of
  a drag, and the phone pays for that on top of the glass. Put the value in a `ValueNotifier`, and drive glass
  with [`LiquidGlass.live`](renderer/live).

```dart
Stack(
  children: [
    const RepaintBoundary(child: Library()),
    Align(
      alignment: Alignment.bottomRight,
      child: LiquidGlassLayer(
        child: LiquidGlass(shape: const LiquidOval(), child: child),
      ),
    ),
  ],
)
```

## Say that a page is opaque

When a page slides over another, the glass on it sees something new in every frame, unless it knows that the
page hides what lies below. Nothing in a painted rectangle says so, not even one that fills the screen. A
`LiquidGlassGroundLayer` does: a rectangle of one opaque color, drawn as a layer of its own.

The render object in the demo on top paints one before its child. Glass over it reads what lies on the page
and nothing below. While the page moves by whole device pixels with everything on it, the glass keeps what it
drew and moves along. A step by a fraction of a pixel draws it anew, so round the offset of a page you slide
yourself.

The page may also stand still while its cards scroll. Glass on a card then moves along with it, as long as it
shows the card and the one color around it. A list has to scroll by whole pixels for that, which the
[`WholePixelScrollPhysics`](motion/scroll#scroll-by-whole-pixels) of `apple_liquid_glass` do.

The color has to be opaque, which a debug build asserts, and the render object always needs compositing. All
of this is the composer's work. Without it the layer is a colored rectangle.

The page scaffold, tabs and sheets of `apple_liquid_glass` already mark their ground. An opaque page you paint
yourself needs a `LiquidGlassGroundLayer` there too.

## Choose cheaper glass

- **Move a layer as one.** One shape moving against the others on its layer has their outlines drawn
  again in every frame, in a `LiquidGlassBlendGroup` or not. If the whole layer moves, the outlines are kept.
- **Dim glass with `LiquidGlassVisibility`.** Under an `Opacity` that stays part way, glass draws a new image of
  what lies under it in every frame that changes there. A short fade in or out is fine.
- **Keep shadows few and small.** Each one costs on top of the glass that casts it.
- **Don't make the blur small to save time.** Impeller blurs at half the resolution once the sigma reaches
  about 6 device pixels, which is 2 points on most phones. Just below that, a blur costs more than one just
  above. The iOS 27 kinds choose theirs for the device.
- **Glass over one color** needs no read. Pass `LiquidGlassBackdrop.solid` as `LiquidGlassLayer.backdrop`.
- **On low power, draw no glass.** [Fake glass](renderer/fake-glass) reads and blurs as full glass does. A box
  in an opaque color reads nothing.

## Prepare the first frame

The first glass on screen needs its shaders loaded and their GPU pipelines made. `precacheLiquidGlass` before
`runApp` does the loading. With `warmUp: true` it also draws every shader once offscreen, so that the pipelines
exist. The system caches them on disk, so this helps the first launch after an install and costs a little on
every other. Turn it on if a mid-range Android phone stutters there.

## Measure on a phone

Counts tell you what a change did. Only a device tells you whether it matters:

1. Run a profile build on the slowest phone you support. Debug builds, simulators and desktops say little.
2. Show the [report overlay](renderer/frame-report) and look for `backdrop`, then for the largest `levels` and
   `glass`.
3. Take the overlay away and time the frames in DevTools.

A phone that gets warm while the report shows few passes is busy on the CPU. Look for rebuilds before you
take away glass.

**A look at the outlines** `debugPaintLiquidGlassGeometry`, from `rendering.dart`, draws the texture a layer keeps its outlines in, in
place of the glass. The outlines are stored cut into tiles, so it shows whether a layer keeps any and not what
they look like. It is for work on the renderer, in debug builds.

## Reference

- LiquidGlassGroundLayer: The opaque ground of a page, a sheet or a card: a layer that fills `rect` with one opaque `color`.
- debugPaintLiquidGlassGeometry: Whether to paint the liquid glass geometry texture for debugging purposes.
