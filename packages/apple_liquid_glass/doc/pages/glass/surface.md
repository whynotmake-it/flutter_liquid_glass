---
title: GlassSurface
words: Container, Card, glass card, glass container, glassmorphism, frosted glass
names: Glass, GlassBody, GlassClip, GlassCornerRadii, GlassFrame, GlassLens, GlassLensContent, GlassLensKind, GlassRole, GlassSurface, glassCornerRadii
---

# GlassSurface

One body of glass behind any widget. It is what the package's own controls are made of, and where glass of your own starts.

*Recording: Three drops of colored glass over a page of letters. A finger drags the pink one into the yellow one, and the two run together, their colors mixing at the seam. Let go, it springs home.*

```dart
@override
Widget build(BuildContext context) => GestureDetector(
  behavior: HitTestBehavior.opaque,
  onPanDown: (touch) => _grab(touch.localPosition),
  onPanUpdate: (touch) => _follow(touch.localPosition),
  onPanEnd: (_) => _release(),
  onPanCancel: _release,
  child: GlassGroup(
    merge: const GlassMerge.spacing(40),
    child: Stack(
      fit: StackFit.expand,
      children: [
        for (final drop in _drops)
          GlassSurface.live(
            frame: drop.frame,
            glass: Glass.clear(tint: drop.color),
            child: const SizedBox.expand(),
          ),
      ],
    ),
  ),
);
```

Each drop above is a `GlassSurface`. A surface puts glass behind its child, clips the child to it and
takes the child's size, so it goes wherever a `DecoratedBox` would:

```dart
const GlassSurface(
  child: Padding(
    padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
    child: Text('3 new trips'),
  ),
)
```

How it is drawn is up to the renderer that the [`GlassScope`](guide/scope) at the root of the
app sets: liquid glass, fake glass or a flat fill ([Renderers](guide/renderers)). With no scope
above it, a surface is flat. When the renderer changes, the child keeps its state.

## Pick the glass

*Recording: Four capsules over a photo of flowers: regular glass frosts it, clear glass lets it through, and each again filled with dark blue.*

```dart
_sample('Regular', const Glass.regular()),
_sample('Regular, tinted', const Glass.regular(tint: _tint), ink: _white),
_sample('Clear', const Glass.clear(), ink: _white),
_sample('Clear, tinted', const Glass.clear(tint: _tint), ink: _white),
```

`Glass.regular` is what bars, buttons and menus are made of. It frosts what lies under it, so a label
stays readable over a busy page. `Glass.clear` passes the page through almost untouched. Keep it for
photos, video and maps, and give what stands on it a contrast of its own, such as white text.

A `tint` fills either one. Use a translucent color to keep some of the glass, and a dynamic color
such as `GlassColors.systemBlue` to follow light and dark. `Glass.withTint` makes the same glass in
another color, and `Glass.lerp` goes from one glass to another. Two tints blend. A tint that only one
of them has comes in at the halfway point, where regular also turns into clear.

`role` says what the body is for, and the renderer picks a look by it:

- `bar`: A tab bar, toolbar or navigation bar platter.
- `control`: A button or another free-standing control.
- `panel`: A card that floats over the page: a menu, popover, alert or sheet.
- `lens`: A selection that slides over its control, or a switch's or slider's thumb that lifts into a clear lens under the finger.
- `track`: A plain fill that draws no glass: a switch's or segmented control's track, a slider's track and fill, a disabled search field.

Liquid and fake glass draw a control, a panel and a bar alike and go by size instead: regular glass
frosts more and casts a deeper shadow as it grows from a button to a sheet. Flat glass leaves the
shadow off a bar. A track is a flat fill under each of them, and a [lens](glass/lenses) is a
platter that lifts into clear glass.

## Let a touch lift it

*Recording: A finger presses a now playing card, which grows and leans after it, lit under the fingertip. Then taps on the play button turn it into a pause button and back.*

```dart
Widget build(BuildContext context) => GlassSurface.interactive(
  shape: const LiquidRoundedSuperellipse(radius: 26),
  child: SizedBox(
    width: 280,
    height: 84,
    child: Row(
      children: [
        const SizedBox(width: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image(
            image: Photo.aurora.image,
            width: 56,
            height: 56,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(child: _Title()),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => setState(() => _playing = !_playing),
          child: Semantics(
            button: true,
            label: _playing ? 'Pause' : 'Play',
            child: SizedBox.square(
              dimension: 64,
              child: Icon(
                _playing
                    ? CupertinoIcons.pause_fill
                    : CupertinoIcons.play_fill,
                size: 26,
              ),
            ),
          ),
        ),
      ],
    ),
  ),
);
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

`GlassSurface.interactive` answers a finger as a glass button does. It grows, stretches along a drag,
leans toward the finger and glows under it, then settles. When a scroll view takes the finger, the
card lets go.

It only watches the touch, so what lies on it still works. A `GestureDetector`, like the play button
on this card, gets its tap while the card lifts along. A control of this package answers for itself:
a finger on a `GlassButton` presses that button, and the card under it stays still.

A surface lifts whether or not something happens when you tap it, and it tells a screen reader
nothing. Give the tap and its semantics to the child. If the whole surface is one button, start from
[`RawGlassButton`](widgets/button) instead, which brings both. [Touch](glass/touch) has the glow
and the lift in parts, for a press of your own.

## Move it

`GlassSurface.live` follows a `GlassFrame`: where the body is drawn, how it is stretched, its tint,
its glow. Nothing rebuilds while it moves. A frame moves the drawing and leaves the layout alone.

The frame comes out of a `MotionSelection`, a function of [motion values](motion/values) that runs
again whenever one of them moves. This is one drop of the demo at the top. It stretches by its own speed:

`website/demos/lib/demos/surface/drops.dart`

```dart
late final center = MotionValue(home);

late final frame = MotionSelection(() {
  final speed = center.velocity;
  return GlassFrame(
    shape: const LiquidOval(),
    rect: Rect.fromCircle(center: center.value, radius: radius),
    scaleX: 1 + math.min(speed.dx.abs() / 6000, 0.16),
    scaleY: 1 + math.min(speed.dy.abs() / 6000, 0.16),
  );
});
```

`GlassGroup` around the three makes them one piece of glass where they come within 40 points. For
islands that come, go and change places, use a [container](glass/containers), which builds on the
same thing.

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

- **Touches stay with the layout.** The box that was laid out takes the finger, wherever the body is
  drawn.
- **Springs overshoot.** `drawnOpacity`, `drawnTintAmount` and `drawnLift` are the values a renderer
  draws, held between 0 and 1.
- **A tint in a frame is a plain color.** Resolve a dynamic one with `GlassDynamicColor.resolve`
  first. The `tint` of a `Glass` resolves by itself.

`GlassSurface.written` takes any `ValueListenable` of frames. It is for an owner that knows the frame
only after layout, as a bar knows its capsules once its items are placed. If a motion value can tell
you, use `live`.

## Draw along with it

`GlassBody.of` answers where a frame draws its body in a box. A painter that follows the same frames
stays on the glass while it moves, scales and stretches:

```dart
class Seam(final ValueListenable<GlassFrame> frame) extends CustomPainter {
  this : super(repaint: frame);

  @override
  void paint(Canvas canvas, Size size) {
    final body = GlassBody.of(frame.value, size);
    body.paintIn(canvas, Offset.zero, (canvas) {
      canvas.drawPath(
        body.edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = const Color(0x80FFFFFF),
      );
    });
  }

  @override
  bool shouldRepaint(Seam oldDelegate) => frame != oldDelegate.frame;
}
```

`paintIn` moves the canvas into the body's own coordinates, where `edge`, `bounds` and `radius` are.
In the box's coordinates the same body is `edgeInBox`, `drawnRect` and `drawnRadius`. `childToBox`
is the transform the child rides on, and null while it is drawn where it was laid out. `silhouette`
is the form a shadow is cast from.

A shape can ask for more radius than its box has room for. `glassCornerRadii` gives the radii that
are really drawn, as a `GlassCornerRadii` with `top` and `bottom`.

## Lay something over it

A surface clips its child. For something that lies over the glass without being its child, such as a
progress bar across the bottom of a card, `GlassClip` cuts it to the same edge:

```dart
Stack(
  children: [
    const GlassSurface(shape: cardShape, child: TrackTile()),
    Positioned.fill(
      child: GlassClip(
        shape: cardShape,
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Container(width: played, height: 3, color: brand),
        ),
      ),
    ),
  ],
)
```

`GlassClip.live` follows the frames of a body that moves.

## Accessibility

- **Focus and hover.** Give `states` the control's states. A surface in `WidgetState.focused` draws a
  ring outside its edge in `focusColor` while the keyboard is in use, and one in `WidgetState.hovered`
  brightens by `hoverColor`. A transparent color turns either off.
- **Reduce Motion.** An interactive surface glows and holds still.
- **Reduce Transparency.** Liquid and fake glass turn into a wide blur under a flat face. Flat glass
  turns opaque.
- **Show Borders.** With that setting on, every surface gets a one point line around its edge.

## Reference

- `child`: `Widget`. The content drawn over the body.
- `shape`: `LiquidShape`, by default `LiquidRoundedSuperellipse.capsule`
- `outline`: `ShapeBorder?`. The outline of a still body that no `LiquidShape` describes, in the box `child` takes, or null to draw the shape: one of Flutter's borders, such as a [`StarBorder`](https://api.flutter.dev/flutter/painting/StarBorder-class.html), or any path as a `GlassPathBorder`.
- `role`: `GlassRole`, by default `GlassRole.control`. The glass family of the surface.
- `glass`: `Glass`, by default `const Glass.regular()`. The glass it is made of.
- `lens`: `GlassLens`, by default `const GlassLens.selection()`. What a `GlassRole.lens` body asks of its glass; other roles ignore it.
- `states`: `ValueListenable<Set<WidgetState>>?`. The states of the control the body belongs to, or null for a body that shows neither the keyboard focus nor the pointer over it.
- `focusColor`: `Color?`. The color of the focus ring, or null for the renderer's; a transparent one draws none.
- `hoverColor`: `Color?`. The color the hover response adds to the body, or null for the renderer's; a transparent one shows none.

`outline` gives a still surface any border or path for an edge: see [Outlines](glass/outlines).
`lens` belongs to `GlassRole.lens`: see [Lenses](glass/lenses).

- Glass: The glass a surface is made of: regular or clear, and an optional tint.
- GlassBody: Where a frame draws its body in the box its surface was laid out in, as live glass draws it (`LiquidGlassBody`), and the shape it draws there.
- GlassClip: Clips its child to a glass body, so content laid over the glass ends where the renderer draws the glass's edge.
- GlassCornerRadii: The radii a shape's top and bottom corners draw at in a box.
- GlassFrame: One frame of one glass surface: where its body is drawn, how far it is lifted, the tint it turns to and how a touch lights it.
- GlassLens: What a lens body (`GlassRole.lens`) asks of the glass it lifts into, beyond its frames: how its glass shows what lies under it, as the control that owns the lens measured it.
- GlassLensContent: How the renderer of a lens body (`GlassRole.lens`) shows what its control draws over the lens: the selected look of the items under it.
- GlassLensKind: What a lens body (`GlassRole.lens`) is, which decides how its glass shows what lies under it.
- GlassRole: The UIKit glass family a surface belongs to.
- GlassSurface: A glass body behind `child`, drawn by the ambient `GlassRenderer`.
- glassCornerRadii: The radii `shape`'s top and bottom corners draw at in a box of `size`: radii that overflow a side scaled down together, as Flutter scales them (`scaleRadii`), and an oval's half its short side; none in an empty box.
