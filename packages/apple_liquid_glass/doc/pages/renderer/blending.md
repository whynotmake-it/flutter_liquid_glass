---
title: Blending
names: LiquidGlassBlendGroup
---

# Blending

Shapes in a LiquidGlassBlendGroup reach for each other and join like drops of water once they are close enough.

*Recording: A finger pulls one of two joined glass drops away. The bridge between them thins and snaps, and forms again as the drop returns.*

```dart
Widget build(BuildContext context) => LiquidGlassLayer(
  child: LiquidGlassBlendGroup(
    blend: 40,
    child: SizedBox.expand(
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.translate(
            offset: const Offset(-52, 0),
            child: const _Drop(CupertinoIcons.sun_max_fill),
          ),
          Transform.translate(
            offset: const Offset(52, 0) + _pulled,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onPanUpdate: (drag) => setState(() => _pulled += drag.delta),
              child: const _Drop(CupertinoIcons.moon_fill),
            ),
          ),
        ],
      ),
    ),
  ),
);
```

Wrap the shapes in a `LiquidGlassBlendGroup` below their `LiquidGlassLayer`. The group lays nothing
out: its child is any widget, and every `LiquidGlass` in it, however deep, joins in. You move the
shapes with ordinary widgets, and the glass between them follows.

## Set the distance

`blend` is how far apart two edges start to notice each other, in logical pixels. The default is 20.

- Closer than `blend`, facing edges bulge toward each other.
- Closer than half of it, they join.
- At 0 the shapes only unite where they overlap, with a sharp crease.

*Live glass on the page: A round and a square glass shape with a slider for how far they reach for each other*

Drag either shape. Slide one along the other: edges that lie side by side stay straight, and only the gap between them rounds.

The distance and the shape of the neck are measured on iOS 27. There, `spacing` of a glass container
means the same.

## Split a button into more

Shapes that lie on each other are one drop. Move them apart and they separate, so a menu of actions
can start as a single button.

*Recording: A tap on a round plus button sends three more drops out of it. Another tap draws them back in.*

```dart
Widget build(BuildContext context) => LiquidGlassLayer(
  child: LiquidGlassBlendGroup(
    blend: 28,
    child: Stack(
      alignment: Alignment.center,
      children: [
        for (final (index, icon) in _actions.indexed)
          AnimatedSlide(
            offset: _open ? Offset((index - 1) * 1.35, -1.3) : Offset.zero,
            duration: Duration(milliseconds: 500 + index * 60),
            curve: Curves.easeInOutCubic,
            child: _Drop(icon, shown: _open),
          ),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _open = !_open),
          child: AnimatedRotation(
            turns: _open ? 0.125 : 0,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOutCubic,
            child: const _Drop(CupertinoIcons.add, shown: true),
          ),
        ),
      ],
    ),
  ),
);
```

The three drops stay in the tree while they are under the button. If a shape grows or shrinks
instead, use a live frame and give it a `LiquidGlassShapeFrame.restingSize`: the group sizes its lens
by its smallest shape, and a tiny one would flatten the bend of all the others until it has grown.

## What a group shares

- **The layer's glass.** Settings belong to the layer. To blend regular with regular and clear with
  clear in one row, nest the layers as [Layers and shapes](renderer/layers) shows.
- **One lens.** The smallest shape sizes the bevel for all, the way iOS 27 does it. A shape that fades
  out by `LiquidGlassVisibility` counts for as much of it as is still visible.
- **Tints stay their own.** Where two tinted shapes meet, the colors cross over. See
  [Tint and color](renderer/color).

A shape joins the nearest group above it. Groups inside groups are therefore separate, and shapes of
the same layer outside the group don't blend with it. A group in the child of another `LiquidGlass`
draws on a layer of its own, on top of that glass.

## The limit of 16

A blend group draws its first 16 shapes. The 17th and later ones are not drawn, wherever they lie, and
a debug build prints a warning, once per layer. Shapes outside a group count only where they lie close
to each other: spread over the page, a layer draws any number of them.

*Recording: Three wreaths of glass drops. The one of 16 is whole, the one of 20 lacks its last four, and 20 drops on two layers are whole again.*

Rows of buttons never get near this. Particles, wreaths and grids do. Give them more layers, split
where a missing bridge is least visible: glass on different layers does not blend.

## What moving a shape costs

Moving one shape against the others draws the outline of the group again, in that frame. Moving the
whole group, as a scroll does, only moves the finished outline. So keep a group to the shapes that
meet, and put glass that never touches it outside.

## Reference

- `child`: `Widget`. The child widget containing liquid glass shapes.
- `blend`: `double`, by default `20`. How far apart, in logical pixels, two shapes of the group start to blend, as the spacing of a UIKit glass container does: edges facing each other closer than `blend` bulge toward each other, and closer than half of it they join; edges that run side by side stay straight.

- LiquidGlassBlendGroup: A widget that groups multiple liquid glass shapes for blending.
