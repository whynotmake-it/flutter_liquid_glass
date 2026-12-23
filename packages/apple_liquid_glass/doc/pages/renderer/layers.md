---
title: Layers and shapes of glass
names: LiquidGlass, LiquidGlassLayer, LiquidGlassPlace, LiquidOval, LiquidRoundedRectangle, LiquidRoundedSuperellipse, LiquidShape
---

# Layers and shapes of glass

A LiquidGlassLayer decides what glass looks like, the LiquidGlass shapes on it decide where it is. How to nest them, stack them and clip what lies on them.

*Recording: A finger pans a photo of a rocky coast. Four glass shapes stay in place over it: a title, a share button and two zoom buttons.*

```dart
const LiquidGlassLayer(
  child: Padding(
    padding: EdgeInsets.all(20),
    child: Stack(
      children: [
        Align(alignment: Alignment.topLeft, child: _Title()),
        Align(
          alignment: Alignment.topRight,
          child: _Button(CupertinoIcons.share),
        ),
        Align(
          alignment: Alignment.bottomRight,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              _Button(CupertinoIcons.plus),
              _Button(CupertinoIcons.minus),
            ],
          ),
        ),
      ],
    ),
  ),
),
```

Two widgets draw glass:

- `LiquidGlassLayer` is one kind of glass. It holds the settings and reads what lies under it, once,
  for all of its shapes.
- `LiquidGlass` is one shape of it, with a child on top. It draws on the nearest layer above it,
  however far up that is, and there has to be one.

So one layer around the screen's controls is enough, as above. The widgets between a layer and its
shapes lay out as they always do.

- **The layer decides** the kind of glass (`LiquidGlassLayer.settings`), and with it how far glass
  blurs and bends, what it reads (`LiquidGlassLayer.backdrop`), and whether its shapes are one
  fused body (`LiquidGlassLayer.field`).
- **Each shape decides** its outline (`LiquidGlass.shape`), its color (`LiquidGlass.tint`), where it
  is and how large, how visible it is, and its glow.

## Pick a shape

`LiquidShape` is a closed set of three:

- `LiquidRoundedSuperellipse` has the continuous corners of iOS: one `radius`, or
  `LiquidRoundedSuperellipse.vertical` with a radius for the top pair and another for the bottom
  pair. `LiquidRoundedSuperellipse.capsule` is as round as its box allows.
- `LiquidRoundedRectangle` has circular corners of one radius.
- `LiquidOval` fills its box with an ellipse.

*Live glass on the page: A panel of regular glass over flowers with sliders for the radius of its top and bottom corners and for its height*

38 above and 54 below are the corners of a floating iOS sheet on an iPhone 16 Pro. A radius past half the shorter side draws as half of it.

A shape is also an `OutlinedBorder`. Use the same one in a `ShapeDecoration` or a `ClipPath` with a
`ShapeBorderClipper` and it matches the glass. The glass ignores its `side`. Two shapes of one kind
lerp into each other. Start such an animation from half the shorter side of the box and not from
`capsule`: its radius is 10000, so it would stay a capsule until the last few frames.

For any other outline, see [Outlines of any form](renderer/outlines).

## Paint in the right order

A layer draws all of its glass first and its child after that. A widget between the layer and its
shapes that paints, such as a colored box, therefore covers the glass. Put it under the layer or in
the child of a shape.

```dart
Stack(
  children: [
    const Library(),
    LiquidGlassLayer(
      child: Align(
        alignment: Alignment.bottomCenter,
        child: LiquidGlass(
          shape: LiquidRoundedSuperellipse.capsule,
          child: const Text('Sorted by date'),
        ),
      ),
    ),
  ],
)
```

The child of a shape is content on the glass. It stays sharp, it is clipped to the shape, and it
fades with it. `LiquidGlass.clipBehavior` changes the clip: `Clip.none` lets a badge hang over the
edge, `Clip.antiAlias` smooths a photo that fills the shape.

## Put glass on glass

Glass sees what is painted under its layer. For a lens that bends the labels of a bar, stack two
layers, the bar's and the lens's:

*Recording: A clear lens slides along a glass bar with the four seasons on it. The words bend at its edge.*

```dart
child: Stack(
  alignment: Alignment.center,
  children: [
    LiquidGlassLayer(
      child: LiquidGlass(
        shape: LiquidRoundedSuperellipse.capsule,
        child: SizedBox(
          height: 84,
          child: Row(
            children: [
              for (final name in _names)
                Expanded(
                  child: Text(
                    name,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: CupertinoColors.label.resolveFrom(context),
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
    Align(
      alignment: Alignment(_x, 0),
      child: const LiquidGlassLayer(
        settings: LiquidGlassSettings.ios27Clear(),
        child: LiquidGlass(
          shape: LiquidRoundedSuperellipse.capsule,
          child: SizedBox(width: 176, height: 112),
        ),
      ),
    ),
  ],
),
```

Shapes on one layer never see each other, since the layer reads the page once.

A `LiquidGlass` in the child of another one gets a layer of its own, with the settings of the layer
around it. Nothing has to be added for a button on a glass card, and the button shows the card
through it.

## Mix two kinds in one row

A clear button can stand between regular ones that fuse with each other. Nest one layer in the
other, take the `LiquidGlassPlace` between the two, and `wrap` what belongs to the outer one. The
[blend group](renderer/blending) lies between the layers as well, so it holds only the wrapped
buttons:

*Recording: A row of five round buttons. The two on each side are regular glass and fused with each other, and a clear play button stands alone in the middle.*

```dart
Widget build(BuildContext context) => LiquidGlassLayer(
  child: LiquidGlassBlendGroup(
    child: Builder(
      builder: (context) {
        final regular = LiquidGlassPlace.maybeOf(context)!;
        return LiquidGlassLayer(
          settings: const LiquidGlassSettings.ios27Clear(),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 8,
            children: [
              regular.wrap(const _Button(CupertinoIcons.chevron_left)),
              regular.wrap(const _Button(CupertinoIcons.chevron_right)),
              const _Button(CupertinoIcons.play_fill),
              regular.wrap(const _Button(CupertinoIcons.heart)),
              regular.wrap(const _Button(CupertinoIcons.ellipsis)),
            ],
          ),
        );
      },
    ),
  ),
);
```

`LiquidGlassPlace.maybeOf` is null with no layer above it, and inside the child of another
`LiquidGlass`. Wrap only what lies below the spot where you took the place.

## When to add a layer

Start with one. Add another for:

- **Another kind of glass**, or a solid `LiquidGlassLayer.backdrop` for only some of the shapes.
- **Glass over glass**, as above.
- **Very different sizes.** All shapes of a layer blur as its smallest one does, and a layer draws at
  most three looks. Regular glass up to 64 points across has one look, from 160 points another, and
  every size between them a look of its own. A colored tint and a gray one count apart. A fourth look
  draws as the nearest of the three, and a debug build says so.
- **More than 16 shapes** in one blend group or close together. See
  [the limit of 16](renderer/blending#the-limit-of-16).

Without [the composer](renderer/composer) each layer costs its own read of the page. With it, reads
are shared where they can be.

**Clips and transforms of your own** Glass follows any transform a widget applies, and the clips of Flutter's own widgets. A render object
of yours that clips has to report it in `describeApproximatePaintClip`, as `RenderClipRect` does.
Otherwise the glass can show the page shifted by the inset of the clip. A `Flow` moves its children
at paint time without telling them, so don't put shapes in one.

To fade glass, use `LiquidGlassVisibility`. An `Opacity` between a layer and its shapes fades the
content and leaves the glass.

## Read the layer from below

`LiquidGlassLayer.settingsOf` gives the settings of the nearest layer, for a widget that adapts to the
glass it lies on. `LiquidGlassLayer.maybeSettingsOf` returns null where there is none. On a live layer
both answer with the frame it last built with.

## Reference

### LiquidGlassLayer

- `child`: `Widget`. The layer's content, among it the `LiquidGlass` shapes it draws.
- `settings`: `LiquidGlassSettings`, by default `const LiquidGlassSettings.ios27Regular()`. The glass the layer's shapes draw; a live layer takes its frame's.
- `field`: `LiquidGlassField?`. The distance field of the one body the layer's shapes form, which the layer shades in place of their own outlines (menus, popovers). Its shapes still give their clips, bounds and tints, and the first of them that casts a shadow casts the body's. A live layer takes its frame's.
- `backdrop`: `LiquidGlassBackdrop`, by default `const LiquidGlassBackdrop.read()`. Where the glass takes what it shows through: what lies under the layer, or a solid color, which skips the read where it is opaque. Fake glass reads what lies under it either way.

`LiquidGlassLayer.live` takes the settings and the field from a listenable, and writes each frame
without a build. [Glass that moves](renderer/live) covers it.

- `frame`: `ValueListenable<LiquidGlassLayerFrame>`. The frames of a live layer.
- `child`: `Widget`. The layer's content, among it the `LiquidGlass` shapes it draws.
- `backdrop`: `LiquidGlassBackdrop`, by default `const LiquidGlassBackdrop.read()`. Where the glass takes what it shows through: what lies under the layer, or a solid color, which skips the read where it is opaque. Fake glass reads what lies under it either way.

### LiquidGlass

- `child`: `Widget`. What the glass lies behind.
- `shape`: `LiquidShape`. The outline of the glass; a live shape takes its frame's.
- `tint`: `Color?`. The color the glass is tinted with, its alpha how strongly, or null for none; a live shape takes its frame's. A grey and a colored tint are different looks among a layer's three.
- `clipBehavior`: `Clip`, by default `Clip.hardEdge`. How the child is clipped to the shape.

- `frame`: `ValueListenable<LiquidGlassShapeFrame>`. The frames of a live shape.
- `child`: `Widget`. What the glass lies behind.
- `clipBehavior`: `Clip`, by default `Clip.hardEdge`. How the child is clipped to the shape.

### LiquidShape

- `radius`: `double`
- `side`: `BorderSide`, by default `BorderSide.none`. The border outline's color and weight.

- `top`: `double`
- `bottom`: `double`
- `side`: `BorderSide`, by default `BorderSide.none`. The border outline's color and weight.

- `radius`: `double`. The radius of the corners.
- `side`: `BorderSide`, by default `BorderSide.none`. The border outline's color and weight.

`borderRadius` of the two rounded shapes is the same outline as a `BorderRadius`, for Flutter's clips.

- LiquidGlass: A glass `shape` behind `child`, drawn as the glass of the nearest `LiquidGlassLayer` above it, which there must be, and fused with its neighbours where a `LiquidGlassBlendGroup` lies between them.
- LiquidGlassLayer: One glass: every `LiquidGlass` below it draws as `settings`, from one read of what lies under the layer.
- LiquidGlassPlace: Where glass built at one place of the tree draws: on its nearest `LiquidGlassLayer`, in the `LiquidGlassBlendGroup` between the two if there is one.
- LiquidOval: Represents an ellipse shape that can be used by a `LiquidGlass` widget.
- LiquidRoundedRectangle: Represents a rounded rectangle shape that can be used by a `LiquidGlass` widget.
- LiquidRoundedSuperellipse: Represents a squircle shape that can be used by a `LiquidGlass` widget.
- LiquidShape: Represents a shape that can be used by a `LiquidGlass` widget.
