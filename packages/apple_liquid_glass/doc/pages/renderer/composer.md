---
title: The composer
names: LiquidGlassBackdrop, LiquidGlassReadBackdrop, LiquidGlassSolidBackdrop, LiquidGlassUnderlay, LiquidGlassUnderlayEffects, debugLiquidGlassReadsCopies, debugWarnLiquidGlassBackdropReads, installLiquidGlassComposer
---

# The composer

Draws glass from copies of the page, so that no frame has to stop and read the screen. It is off by default, and one line turns it on.

*Recording: Four round glass buttons stay in the corners while a list of photos scrolls under them.*

```dart
class const TripsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const Stack(
    children: [
      PhotoList(),
      Positioned(left: 16, top: 16, child: RoundButton(CupertinoIcons.back)),
      Positioned(right: 16, top: 16, child: RoundButton(CupertinoIcons.search)),
      Positioned(left: 16, bottom: 16, child: RoundButton(CupertinoIcons.map)),
      Positioned(right: 16, bottom: 16, child: RoundButton(CupertinoIcons.add)),
    ],
  );
}

class const RoundButton(final IconData icon, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => LiquidGlassLayer(
    child: LiquidGlass(
      shape: const LiquidOval(),
      child: SizedBox.square(
        dimension: 64,
        child: Icon(icon, size: 26, color: const Color(0xFFFFFFFF)),
      ),
    ),
  );
}
```

## Turn it on

Do it unless your app has a single piece of glass. It is one call, in `main`:

```dart
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/composer.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installLiquidGlassComposer();
  await precacheLiquidGlass();
  runApp(const MyApp());
}
```

Install it before `precacheLiquidGlass`. Installed later it still works, though a warm-up that already ran
runs again for the composer's shaders. From then on it plans every frame of every view, and there is no way
to take it out again. Nothing else in your code changes.

`apple_liquid_glass` installs it for you.

These are the savings its first version was measured at on a Pixel 6a, against the same glass reading the
screen, both in one launch of the app:

| What moved | GPU time |
| --- | --- |
| A slider's thumb | 70 % less |
| A switch | 63 % less |
| The selection of a tab bar | 43 % less |
| A list under glass | 44 to 60 % less |

Where there is nothing to draw full glass with, as on the web, installing it changes nothing.

## What a read of the screen costs

Glass shows what lies behind it, so it has to get hold of that first. Flutter's `BackdropFilter` reads the
screen, and glass without the composer does the same. On Impeller that is expensive in a way that has
nothing to do with the size of the glass:

1. One read anywhere, and Impeller draws the whole frame into an offscreen texture instead of the screen.
2. At each read it stops, resolves what it has drawn so far, filters it, and starts a new pass on top.
3. At the end the offscreen texture is drawn to the screen.

A phone's GPU works in tiles and pays for every such stop by writing the whole screen out to memory and
loading it back. Four small buttons in four corners are four stops.

## What a copy costs

The composer runs after Flutter has painted a frame and before the frame goes to the engine. At that point
the page exists as a tree of layers. For each piece of glass the composer finds the layers under it and
draws them again, only as far as the glass reaches, into a small texture. The glass is painted over that,
in the frame's own pass. The screen itself is never read, so the frame is never split.

That gives three kinds of source, and the plan picks one for each read:

| Source | When | What it costs |
| --- | --- | --- |
| **The layers, replayed** | what lies under the glass changes in this frame | the page drawn twice in the area of the glass |
| **A held image** | what lies under the glass rests | a texture lookup |
| **The screen** | no copy can be drawn | the whole frame goes offscreen |

A copy is made in the frame that shows it. Glass is never a frame behind the list it lies on.

An image pays off because it is drawn once and then held. Glass under an `Opacity` that stays part way can't
use that over a page that moves: it reads nothing but images, so it draws a new one in every frame that
changes under it. [`LiquidGlassVisibility`](renderer/live#let-glass-appear) fades glass without one.

Four more things follow from planning the whole frame at once:

- **Neighbors share.** Glass that lies together and blurs and bends alike reads one copy, when growing the
  copy costs less than a second one. [Rows of a list](#let-list-rows-share-a-read) do too.
- **Still glass leaves busy glass.** Glass over a video is drawn again in every frame. When it has changed for
  30 frames while a neighbor on the same copy stood still, the neighbor reads on its own, so that it can be
  held as an image. They share again once both change, as in a scroll.
- **Resting glass is finished.** When neither the page nor the glass has changed for 64 milliseconds or
  more, the glass itself is kept as an image and its shader stops running.
- **Glass can ride.** On [an opaque ground](renderer/performance#say-that-a-page-is-opaque) that slides,
  the glass slides along as it was drawn, and so does glass on a card that scrolls over one.

[Reading what lies behind](inside/composer) tells how the plan is made.

## When glass reads the screen anyway

Some things can't be drawn a second time or don't fit a copy. Over them glass falls back to reading the
screen and costs what it costs without the composer:

- a platform view, such as a web view or a map,
- a plain `BackdropFilter`, also one inside a widget of Flutter's, such as `CupertinoNavigationBar`. Glass
  inside the filter reads the screen as well. In your own code, use a
  [`LiquidGlassBackdropFilter`](renderer/backdrop-filters) in its place,
- a layer of a type the composer does not know, see below,
- other glass that reads the screen.

It also reads the screen when it is turned, skewed or mirrored itself. A scale doesn't matter to glass, but it does
to [some filters](renderer/backdrop-filters#where-it-reads-the-screen). A video or another `Texture` is
copied, though anew in each frame, and glass that fades over one reads the screen.

Glass that reads the screen also looks a little different. Regular glass takes on the wide, soft color of
its surroundings, and that needs a copy. Without one it only blurs, so over strong contrast you see more of
what lies right under the glass.

A debug build tells you. Glass or a filter that has read the screen for 60 frames in a row, for a reason
you can do something about, is named in the log once, with the reason and what to change. So is glass that an
`Opacity` has made draw a new image for 60 frames in a row.
Set `debugWarnLiquidGlassBackdropReads` to false to turn both off. The
[frame report](renderer/frame-report) names the cause for every read, in every frame.

**Turning a button turns off its copy** A `Transform.rotate` around a glass button takes the frame offscreen for as long as the button is at an
angle. Turn the icon on the glass and leave the glass straight.

## Teach it a layer of yours

A copy is only right if the composer knows how each layer draws. It knows Flutter's, and a subclass of
one of those is copied as its parent. A type that extends `ContainerLayer` or `OffsetLayer` itself is
unknown. Say once what it does to its children, here for a `ParallaxLayer` that moves them by its
`shift`:

```dart
LiquidGlassUnderlay.registerLayer<ParallaxLayer>(
  (layer) => LiquidGlassUnderlayEffects(
    transform: Matrix4.translationValues(0, layer.shift, 0),
  ),
);
```

- `transform`: `Matrix4`. How the layer moves its children, its offset included.
- `clip`: `RRect?`. The rounded clip of the children, in the transformed coordinates, or null for none.
- `alpha`: `int?`. The opacity of the children, 0 to 255 as [`OpacityLayer.alpha`](https://api.flutter.dev/flutter/rendering/OpacityLayer/alpha.html) takes it, or null for a layer that adds none.
- `blurSigma`: `double`, by default `0`. The sigma of the Gaussian blur of the children, in logical pixels; zero for none.

The registration is for the exact type. The callback runs in every frame that copies such a layer, so read
fields and return. `LiquidGlassUnderlay.unregisterLayer` forgets the type.

Without a registration nothing is drawn wrong. The glass over such a layer or inside it reads the screen,
and the rest of the frame keeps its copies. A layer that doesn't extend `ContainerLayer` can't be
registered.

## Let list rows share a read

Think of a chat where each row holds an avatar and a glass card. All cards can read one copy of the page, as
long as nothing in a row was painted under its card. If something was, that row's glass needs a copy with
the row in it, and each row takes a read of its own.

A layer doesn't say where in its row it draws, so the composer asks the render objects that painted before
the glass. It knows the ones Flutter's own widgets lay out, clip and listen with, `LayoutBuilder` and
`AnimatedSize` among them, and it knows the bounds of a text, an image or a decoration. Two things often
leave it in doubt, and then the rows read apart:

- **A `CustomPaint` before the glass, or a `Material` with an elevation.** A painter may draw outside its size,
  and a shadow does. Put a `RepaintBoundary` around it. Give the `CustomPaint` a size that holds all it draws,
  because glass can miss what is painted outside of both.
- **A render object of a type it doesn't know around the glass,** a `Table`'s or a `ListTile`'s among
  Flutter's own. It may paint under all it holds. If yours only lays out, listens or paints over its
  children, say so once with `LiquidGlassUnderlay.registerRenderObjects`:

```dart
class RenderWholeRow extends RenderProxyBox {
  @override
  void performLayout() {
    super.performLayout();
    size = constraints.constrain(Size(size.width, size.height.ceilToDouble()));
  }
}

void main() {
  installLiquidGlassComposer();
  LiquidGlassUnderlay.registerRenderObjects({RenderWholeRow});
  runApp(const MyApp());
}
```

It holds for exactly the types in the set, since a subclass can paint. Don't name a type that does paint under
its children: what it paints would be missing from the glass in it.
`LiquidGlassUnderlay.unregisterRenderObjects` forgets the types.

In a [frame report](renderer/frame-report), rows that read apart show as one `R` line each, with
`painted over after its lead` under `why apart`.

## Glass over one color

Glass on a plain card has nothing to blur and nothing to bend. A layer reads what lies behind it by
default, which is `LiquidGlassBackdrop.read`. Give it the color of the card and it reads nothing at all,
with or without the composer:

```dart
LiquidGlassLayer(
  backdrop: const LiquidGlassBackdrop.solid(Color(0xFFF2F2F7)),
  child: LiquidGlass(
    shape: LiquidRoundedSuperellipse.capsule,
    child: const Text('Save'),
  ),
)
```

The glass is then painted like any other shape. Anything else that lies between the color and the glass is
not seen, so this is for glass whose surroundings you control. The color has to be opaque: with a translucent
one the glass reads the page as usual. So does [fake glass](renderer/fake-glass), whatever the color.

## Glass in an image of a page

`RenderRepaintBoundary.toImage` draws the glass on the page along with it. The composer plans such an image like
a frame of its own. A page may be longer than the screen: glass that is scrolled out of view is in the image
too, and reads what the image holds under it as a `BackdropFilter` would. One case shows a seam. Glass that the
edge of the screen cuts in half mirrors the page beyond the cut, so scroll it into view before you take the
image.

A `SnapshotWidget` works as well. Flutter's `ZoomPageTransitionsBuilder` shows a page through one while it
moves, and all glass in the snapshot reads what the snapshot holds under it.

## Turn copies off

`installLiquidGlassComposer` takes `readsCopies: false`. The composer then still plans each frame, and all
glass reads the screen. The first call decides, so an app that wants this while a widget library installs
the composer calls it first.

`debugLiquidGlassReadsCopies` flips the same switch while a debug or profile build runs, to compare the two on
one screen. It is on wherever Impeller renders, and off under `flutter test`, so a test about copies turns it
on. A release build ignores it.

## Reference

### `installLiquidGlassComposer`

- `readsCopies`: `bool`, by default `true`

### `LiquidGlassBackdrop`

- LiquidGlassReadBackdrop: The `LiquidGlassBackdrop` of a layer that reads what is painted behind it (`LiquidGlassBackdrop.read`).
- LiquidGlassSolidBackdrop: The `LiquidGlassBackdrop` of a layer over one opaque color (`LiquidGlassBackdrop.solid`).

- LiquidGlassBackdrop: Where the glass of a `LiquidGlassLayer` takes what it shows through.
- LiquidGlassReadBackdrop: The `LiquidGlassBackdrop` of a layer that reads what is painted behind it (`LiquidGlassBackdrop.read`).
- LiquidGlassSolidBackdrop: The `LiquidGlassBackdrop` of a layer over one opaque color (`LiquidGlassBackdrop.solid`).
- LiquidGlassUnderlay: Teaches the frame's composer about layer and render object types of other packages, once it is installed (`installLiquidGlassComposer`).
- LiquidGlassUnderlayEffects: What a layer adds to the scene around its children, outermost first: a `transform`, a rounded `clip`, an opacity of `alpha` and a Gaussian blur of `blurSigma`.
- debugLiquidGlassReadsCopies: Whether glass reads copies of what lies under it in place of its backdrop, where the frame's composer plans its view's glass: without the composer, glass always reads its backdrop.
- debugWarnLiquidGlassBackdropReads: Whether a debug build prints, once for each glass and backdrop filter, that it has read the screen behind it for a second of frames for a cause the app controls, where the frame's composer plans its view.
- installLiquidGlassComposer: Has the glass of every view planned by the renderer's composer, which lets glass and every `LiquidGlassBackdropFilterLayer` read copies of what lies under them and share one read between glass; without it each reads its own backdrop.
