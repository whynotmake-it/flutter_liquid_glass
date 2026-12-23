---
title: Backdrop filters
words: BackdropFilter, ImageFilter, blur, progressive blur, gaussian blur
names: LiquidGlassBackdropEffect, LiquidGlassBackdropFilter, LiquidGlassBackdropFilterHost, LiquidGlassBackdropFilterLayer, LiquidGlassFilterEffect, LiquidGlassFrostBand, LiquidGlassFrostFill, LiquidGlassFrostFilterEffect, LiquidGlassFrostTaper, LiquidGlassHardFrostBand, LiquidGlassImageFilterEffect, LiquidGlassMaskFade, LiquidGlassSeededMaskLayer, LiquidGlassShaderFilterEffect, LiquidGlassSoftFrostBand, RenderLiquidGlassBackdropFilter
---

# Backdrop filters

Frost, recolor or bend what lies under a widget, with a blur, a color matrix or a shader of your own. It draws from copies of the page, as glass does.

*Recording: A list of trip photos scrolls under a header that frosts whatever passes below it.*

```dart
class const TripsHeader({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => const LiquidGlassBackdropFilter(
    effect: LiquidGlassFilterEffect.frost(sigma: 14),
    child: ColoredBox(
      color: Color(0x66FFFFFF),
      child: SizedBox(
        height: 92,
        width: double.infinity,
        child: Center(
          child: Text(
            'Trips',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: Color(0xFF10201A),
            ),
          ),
        ),
      ),
    ),
  );
}
```

## Use it

`LiquidGlassBackdropFilter` filters what lies under it and paints its child on top. It has no edge, no
rim and no refraction: use it for a header, a dimmed panel or a caption over a photo, where a whole
glass shape would be too much.

It differs from Flutter's `BackdropFilter` in two ways:

- **It filters its own box.** A `BackdropFilter` filters everything inside the nearest clip, which
  without a clip is the whole screen. A clip above this one, such as the rounded card below, cuts it
  further.
- **It can draw from a copy.** With [the composer](renderer/composer) installed it filters a copy of
  what lies under it, as glass does, with [a few exceptions](#where-it-reads-the-screen). Without it, it
  draws what a `BackdropFilter` in a `ClipRect` draws.

```dart
ClipRSuperellipse(
  borderRadius: BorderRadius.circular(24),
  child: const LiquidGlassBackdropFilter(
    effect: LiquidGlassFilterEffect.frost(sigma: 20),
    child: SizedBox(width: 280, height: 120),
  ),
)
```

If a page has glass and the composer, use this widget for every `BackdropFilter` on it. One plain
filter takes the whole frame offscreen, and glass that lies over it or inside it has to read the screen too.

## Pick an effect

*Recording: Three cards over a photo of flowers: one frosted, one frosted in gray, one sharp and gray.*

```dart
import 'package:flutter/widgets.dart';
import 'package:liquid_glass_renderer/liquid_glass_renderer.dart';

const _gray = [
  0.21, 0.72, 0.07, 0.0, 0.0, //
  0.21, 0.72, 0.07, 0.0, 0.0, //
  0.21, 0.72, 0.07, 0.0, 0.0, //
  0.0, 0.0, 0.0, 1.0, 0.0,
];

const _filter = ColorFilter.matrix(_gray);

final effects = {
  'Frost': const LiquidGlassFilterEffect.frost(sigma: 12),
  'Frost without color': LiquidGlassFilterEffect.frost(
    sigma: 12,
    colorMatrix: _gray,
  ),
  'Color filter': const LiquidGlassFilterEffect.image(_filter, reach: 0),
};

class const EffectCard({
  super.key,
  required final String name,
  required final LiquidGlassFilterEffect effect,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRSuperellipse(
    borderRadius: BorderRadius.circular(30),
    child: LiquidGlassBackdropFilter(
      effect: effect,
      child: SizedBox(
        width: 214,
        height: 190,
        child: Align(
          alignment: const Alignment(0, 0.8),
          child: Text(
            name,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: Color(0xFFFFFFFF),
              shadows: [Shadow(color: Color(0x99000000), blurRadius: 8)],
            ),
          ),
        ),
      ),
    ),
  );
}

class const EffectRow({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 18,
    runSpacing: 18,
    alignment: WrapAlignment.center,
    children: [
      for (final MapEntry(:key, :value) in effects.entries)
        EffectCard(name: key, effect: value),
    ],
  );
}
```

| Effect | Use it for | Drawn from a copy |
| --- | --- | --- |
| `LiquidGlassFilterEffect.frost` | a blur, with a color matrix after it if you want one | in the frame, by the renderer's own shader |
| `LiquidGlassFilterEffect.shader` | your own fragment shader | in the frame while the page moves, as a held image while it rests |
| `LiquidGlassFilterEffect.image` with a `ColorFilter` | recoloring without a blur | the same as a shader |
| `LiquidGlassFilterEffect.image` with any other `ImageFilter` | what the others can't do | into an image, made again in every frame in which the page moves |

The last row is the one to avoid over a scrolling list. A blur you have as an `ImageFilter.blur` is a
frost here.

The frost over a copy is close to Impeller's blur and not equal to it. In a test over colored stripes on
a Mac the two were at most 5 of 255 levels apart, and 0.6 on average.

An image filter and a shader need a `reach`: how far past the box they read, in logical pixels. That is
three sigmas for a blur and 0 for a color filter. Flutter can't tell the renderer, so you do. Too small a
reach and the copy ends where the filter still reads.

`LiquidGlassBackdropFilter.enabled` turns the filter off and leaves the child where it is.

### Where it reads the screen

Some filters can't use a copy, and read the screen even with the composer:

- any filter that is turned or skewed,
- a frost that is scaled over a quarter more along one axis than along the other,
- a shader, or an image filter that is not a color filter, under any scale at all,
- a shader with a `LiquidGlassBackdropFilter.blendMode` other than `BlendMode.srcOver`.

## Run your own shader

Write the shader as you would for `ImageFilter.shader`, with one more uniform after the size:

```glsl
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;       // the size of the input, set by the engine
uniform vec4 uRect;       // your filter's box in fragments, set by the renderer
uniform float uStrength;  // yours, from float index 6

uniform sampler2D uInput; // what lies under the filter, set by the engine

out vec4 color;

void main() {
  highp vec2 at = FlutterFragCoord().xy;
  highp vec2 middle = 0.5 * (uRect.xy + uRect.zw);
  highp vec2 away = (at - middle) / (uRect.zw - uRect.xy);
  color = texture(uInput, (at - away * uStrength) / uSize);
}
```

```dart
Future<LiquidGlassFilterEffect> loadMagnifier() async => LiquidGlassFilterEffect.shader(
  await FragmentProgram.fromAsset('shaders/magnify.frag'),
  reach: 0,
  floats: const [24],
);
```

`LiquidGlassShaderFilterEffect.floats` fill your uniforms from index 6 on, and
`LiquidGlassShaderFilterEffect.images` your samplers after `uInput`.

Place everything against `uRect`. Fragment zero is the corner of the screen when the shader filters the
backdrop and another place when it filters a copy, so a ripple around a fixed coordinate would jump
between the two. The size of `uRect` also tells how many fragments a logical pixel has.

**Do the math in highp** Some phone GPUs run `mediump` with 16 bits, where the largest number is 65504. The square of a distance
in pixels passes that at 256 pixels, and the effect breaks there and nowhere else.

On Skia and on the web your shader doesn't run, and the child draws with nothing filtered under it. A
frost and an image filter work there.

## Fade a page out at its edge

Under most navigation bars on iOS 27 there is no line. The page blurs and fades there, more so toward the
edge of the screen. That is a band: a frost whose strength falls across it, with a fade of the page's
color on top.

*Recording: A list of workshop notes scrolls under a large title. Near the top the rows blur and dissolve into the cream page.*

```dart
  LiquidGlassFrostBand get _band => LiquidGlassFrostBand.soft(
    sigma: 6,
    edge: AxisDirection.up,
    fadeColor: page,
    fadeStart: 0.35,
  );

class RenderSoftEdge(var LiquidGlassFrostBand _band, var double _ratio)
    extends RenderProxyBox
    with LiquidGlassBackdropFilterHost {
  final _filter = LayerHandle<LiquidGlassBackdropFilterLayer>();

  @override
  LiquidGlassBackdropFilterLayer? get backdropFilterLayer => _filter.layer;

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final rect = offset & size;
    final layer =
        (_filter.layer ??= LiquidGlassBackdropFilterLayer(
            effect: _band,
            clip: rect,
          ))
          ..effect = _band
          ..clip = rect;
    context.pushLayer(layer, (context, offset) {
      _band.paintOver(context.canvas, rect, devicePixelRatio: _ratio);
    }, offset);
    super.paint(context, offset);
  }

  @override
  void dispose() {
    _filter.layer = null;
    super.dispose();
  }
}
```

A band is an effect of the layer and not of the widget, because someone has to paint its fade. The
render object above does all of it:

1. It mixes in `LiquidGlassBackdropFilterHost` and returns its layer from
   `LiquidGlassBackdropFilterHost.backdropFilterLayer`. A layer held by a render object without the
   mixin fails an assertion in a debug build.
2. It pushes a `LiquidGlassBackdropFilterLayer` with the band as its effect and its own box as the clip.
3. It paints the fade inside the layer, with `LiquidGlassFrostBand.paintOver`, and its child after it.

Keep everything but the fade out of the layer. With the composer, glass over the band draws the frost and
the fade in its own read, and whatever else the layer holds is missing from that frame.

`LiquidGlassFrostBand.presence` fades the frost in and out and leaves the fade to you:
`LiquidGlassFrostBand.paintOver` always paints it whole, so put it in an opacity layer of the same value.

`LiquidGlassFrostBand.soft` dissolves into the page. `LiquidGlassFrostBand.hard` holds its fade all the
way and ends in a line one device pixel wide, `LiquidGlassHardFrostBand.lineColor`.

- `sigma`: `double`. The sigma, in logical pixels, of the Gaussian that blurs what lies under the band where its mask is whole.
- `edge`: `AxisDirection`. The edge of the screen the band lies along: [`AxisDirection.up`](https://api.flutter.dev/flutter/painting/AxisDirection.html#up) or [`AxisDirection.down`](https://api.flutter.dev/flutter/painting/AxisDirection.html#down).
- `fadeColor`: `Color`. The color the band fades what lies under it toward, straight.
- `fadeStart`: `double`. Where the band's mask starts to fall, as a fraction of the way across the band from `edge`: the mask is whole up to it.
- `fadeEnd`: `double`, by default `1`. Where the band's mask is gone, as a fraction of the way across the band from `edge`.
- `taper`: `LiquidGlassFrostTaper`, by default `LiquidGlassFrostTaper.followsMask`. How the blur narrows from `sigma` as the band's mask falls.
- `fill`: `LiquidGlassFrostFill`, by default `LiquidGlassFrostFill.none`. The wide blur mixed into the band's own.
- `presence`: `double`, by default `1`. How much of the band shows, 0 to 1.

The hard one has these besides:

- `sigma`: `double`. The sigma, in logical pixels, of the Gaussian that blurs what lies under the band where its mask is whole.
- `edge`: `AxisDirection`. The edge of the screen the band lies along: [`AxisDirection.up`](https://api.flutter.dev/flutter/painting/AxisDirection.html#up) or [`AxisDirection.down`](https://api.flutter.dev/flutter/painting/AxisDirection.html#down).
- `fadeColor`: `Color`. The color the band fades what lies under it toward, straight.
- `lineColor`: `Color`. The color of the hairline along the band's side away from `edge`, straight. It holds whatever the mask, as the fade does.
- `saturation`: `double`. The saturation of what lies under the band.
- `lighten`: `double`. How much lighter what lies under the band is drawn, added as a fraction of full intensity.
- `frostStart`: `double`, by default `1`. Where the band's mask starts to fall, as a fraction of the way across the band from `edge`: it is whole up to it.
- `frostFloor`: `double`, by default `1`. The band's mask at its side away from `edge`, where it has fallen from `frostStart` on: 1 for a mask whole all across.
- `taper`: `LiquidGlassFrostTaper`, by default `LiquidGlassFrostTaper.followsMask`. How the blur narrows from `sigma` as the band's mask falls.
- `fill`: `LiquidGlassFrostFill`, by default `LiquidGlassFrostFill.none`. The wide blur mixed into the band's own.
- `presence`: `double`, by default `1`. How much of the band shows, 0 to 1.

Both have a mask, whole at the edge of the screen and falling away from it. `LiquidGlassFrostTaper` says
how much of the blur is left at four points of that mask, and `LiquidGlassFrostTaper.followsMask` narrows
it evenly. `LiquidGlassFrostFill` mixes in a second, wider blur, as iOS 27's scroll edge does.

- `sigma`: `double`. The blur of the fill, in logical pixels.
- `lighten`: `double`. How far a channel moves toward the fill where the fill is lighter.
- `darken`: `double`. How far a channel moves toward the fill where the fill is darker.
- `cover`: `double`. How much of the result the fill covers.
- `fills`: `bool`. Whether the fill changes what the band shows.

`LiquidGlassFrostBand.fadeShader` is the fade alone in a color you choose, for a mask.

If you use `apple_liquid_glass`, its [scroll edge](widgets/scroll-edge) is this band with iOS's
numbers.

## Fade content that has glass in it

`ShaderMask` draws its child into a layer of its own, and a filter or glass inside that reads its
backdrop finds the layer empty. `LiquidGlassSeededMaskLayer` is a mask that puts what lies under it into
the layer first, while something inside needs it. Each `LiquidGlassMaskFade` in its
`LiquidGlassSeededMaskLayer.fades` is a rect and a shader, laid out from the rect's top left corner.
Where the shader is opaque, the content is erased:

```dart
class RenderFadedTop extends RenderProxyBox {
  final _mask = LayerHandle<LiquidGlassSeededMaskLayer>();

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final top = offset & Size(size.width, 40);
    final layer = _mask.layer ??= LiquidGlassSeededMaskLayer();
    layer
      ..seedClip = offset & size
      ..fades = [
        (
          rect: top,
          shader: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF000000), Color(0x00000000)],
          ).createShader(Offset.zero & top.size),
        ),
      ];
    context.pushLayer(layer, super.paint, offset);
  }

  @override
  void dispose() {
    _mask.layer = null;
    super.dispose();
  }
}
```

Putting the page in takes a read of the screen. With the composer it happens only in frames in which
something inside reads its backdrop, and `LiquidGlassSeededMaskLayer.seeded` says whether this is one.
Without it, it happens in every frame that has a fade. Meanwhile everything the layer holds is cut to
`LiquidGlassSeededMaskLayer.seedClip`, so give it the viewport and not less.

## Without the composer

Several filters over one page each read it again. `LiquidGlassBackdropFilter.grouped` joins the nearest
`BackdropGroup`, and `LiquidGlassBackdropFilter.backdropGroupKey` joins filters by a key, as they do for
Flutter's own filter. With the composer both are ignored: each filter has a copy of its own, and the
composer decides which of the rest share a read of the screen.

## Reference

### `LiquidGlassBackdropFilter`

- `effect`: `LiquidGlassFilterEffect`. What the filter does to what lies under it.
- `blendMode`: `BlendMode`, by default `BlendMode.srcOver`. How the filtered backdrop composites over the backdrop, as [`BackdropFilter.blendMode`](https://api.flutter.dev/flutter/widgets/BackdropFilter/blendMode.html) does.
- `enabled`: `bool`, by default `true`. Whether the filter is drawn: false paints [`child`](https://api.flutter.dev/flutter/widgets/SingleChildRenderObjectWidget/child.html) alone, as [`BackdropFilter.enabled`](https://api.flutter.dev/flutter/widgets/BackdropFilter/enabled.html) does.
- `backdropGroupKey`: `BackdropKey?`. The backdrop the filter shares with every other read of the key, as [`BackdropFilter.backdropGroupKey`](https://api.flutter.dev/flutter/widgets/BackdropFilter/backdropGroupKey.html) does, or null for one of its own.
- `child`: `Widget?`. The widget below this widget in the tree.

`RenderLiquidGlassBackdropFilter` is its render object, for a widget of yours that adds to it.

### `LiquidGlassFilterEffect.frost`

- `sigma`: `double`. The blur's sigma, in logical pixels.
- `colorMatrix`: `List<double>?`. The color matrix applied after the blur, row by row, as [`ui.ColorFilter.matrix`](https://api.flutter.dev/flutter/dart-ui/ColorFilter/ColorFilter.matrix.html) takes it; null for none.

### `LiquidGlassFilterEffect.image`

- `filter`: `ImageFilter`. The filter.
- `reach`: `double`. How far past its clip, in logical pixels, `filter` reads what lies under it.

### `LiquidGlassFilterEffect.shader`

- `program`: `FragmentProgram`. The fragment program the renderer makes its shaders from.
- `reach`: `double`. How far past the filter's rect, in logical pixels, the shader reads.
- `floats`: `List<double>`, by default `const []`. The shader's uniforms after `uSize` and `uRect`, from float index 6.
- `images`: `List<Image>`, by default `const []`. The shader's samplers after the input, from the second.

### `LiquidGlassBackdropFilterLayer`

- `effect`: `LiquidGlassBackdropEffect`. What the layer does to what lies under `clip`.
- `clip`: `Rect`. Where the filter applies, in this layer's coordinates.
- `blendMode`: `BlendMode`, by default `BlendMode.srcOver`. How the filtered backdrop composites over the backdrop, as [`BackdropFilterLayer.blendMode`](https://api.flutter.dev/flutter/rendering/BackdropFilterLayer/blendMode.html) does.

### The kinds of effect

- LiquidGlassFilterEffect: A `LiquidGlassBackdropEffect` that filters what lies under its clip and adds nothing over it, as `LiquidGlassBackdropFilter` and `RenderLiquidGlassBackdropFilter` draw it: any image filter (`LiquidGlassFilterEffect.image`), a blur and a color matrix the renderer can draw with a shader of its own (`LiquidGlassFilterEffect.frost`), or a fragment shader of the app's (`LiquidGlassFilterEffect.shader`).
- LiquidGlassFrostBand: The band of a scroll edge: what lies under it frosted, and a fade over the frost, along the top or the bottom edge of the screen.

Each constructor of these two makes a type of its own, which you meet when you switch over an effect:

- LiquidGlassFrostFilterEffect: A Gaussian blur followed by a color matrix (`LiquidGlassFilterEffect.frost`). Where the frame's composer is installed, the renderer draws it from an unblurred copy at a fraction of the screen's pixels, frosted by a shader as it is drawn, wherever a copy serves and the frost is narrow enough for the shader; otherwise the copy is filtered.
- LiquidGlassImageFilterEffect: A `LiquidGlassFilterEffect` that is any image filter (`LiquidGlassFilterEffect.image`).
- LiquidGlassShaderFilterEffect: A fragment shader of the app's (`LiquidGlassFilterEffect.shader`).

- LiquidGlassHardFrostBand: The hard `LiquidGlassFrostBand`, a navigation bar's (`LiquidGlassFrostBand.hard`).
- LiquidGlassSoftFrostBand: The soft `LiquidGlassFrostBand`, which dissolves into what lies under it (`LiquidGlassFrostBand.soft`).

- LiquidGlassBackdropEffect: What a `LiquidGlassBackdropFilterLayer` does to what lies under it.
- LiquidGlassBackdropFilter: Applies `effect` to what is painted under it, within its own bounds, and paints [`child`](https://api.flutter.dev/flutter/widgets/SingleChildRenderObjectWidget/child.html) over that: what a [`BackdropFilter`](https://api.flutter.dev/flutter/widgets/BackdropFilter-class.html) inside a [`ClipRect`](https://api.flutter.dev/flutter/widgets/ClipRect-class.html) draws.
- LiquidGlassBackdropFilterHost: A render object that holds a `LiquidGlassBackdropFilterLayer`.
- LiquidGlassBackdropFilterLayer: A backdrop filter of `effect` over `clip`.
- LiquidGlassFilterEffect: A `LiquidGlassBackdropEffect` that filters what lies under its clip and adds nothing over it, as `LiquidGlassBackdropFilter` and `RenderLiquidGlassBackdropFilter` draw it: any image filter (`LiquidGlassFilterEffect.image`), a blur and a color matrix the renderer can draw with a shader of its own (`LiquidGlassFilterEffect.frost`), or a fragment shader of the app's (`LiquidGlassFilterEffect.shader`).
- LiquidGlassFrostBand: The band of a scroll edge: what lies under it frosted, and a fade over the frost, along the top or the bottom edge of the screen.
- LiquidGlassFrostFill: A wide blur a `LiquidGlassFrostBand` mixes into its own, as iOS 27's scroll edge does: each channel moves toward the fill by `lighten` where the fill is lighter and by `darken` where it is darker, then the fill covers `cover` of the result.
- LiquidGlassFrostFilterEffect: A Gaussian blur followed by a color matrix (`LiquidGlassFilterEffect.frost`). Where the frame's composer is installed, the renderer draws it from an unblurred copy at a fraction of the screen's pixels, frosted by a shader as it is drawn, wherever a copy serves and the frost is narrow enough for the shader; otherwise the copy is filtered.
- LiquidGlassFrostTaper: How a `LiquidGlassFrostBand`'s blur narrows as its mask falls: the share of the band's sigma it keeps where the mask is at 0, 1/4, 1/2 and 3/4, linearly between them, and all of it where the mask is whole.
- LiquidGlassHardFrostBand: The hard `LiquidGlassFrostBand`, a navigation bar's (`LiquidGlassFrostBand.hard`).
- LiquidGlassImageFilterEffect: A `LiquidGlassFilterEffect` that is any image filter (`LiquidGlassFilterEffect.image`).
- LiquidGlassMaskFade: One fade of a `LiquidGlassSeededMaskLayer`: its shader, placed at the top left of its rect, erases what the layer holds inside the rect as far as the shader's alpha reaches, as a [`ShaderMaskLayer`](https://api.flutter.dev/flutter/rendering/ShaderMaskLayer-class.html) in [`BlendMode.dstOut`](https://api.flutter.dev/flutter/dart-ui/BlendMode.html#dstOut) does.
- LiquidGlassSeededMaskLayer: Fades what it holds by its `fades`, and keeps the fill of what reads the backdrop inside it.
- LiquidGlassShaderFilterEffect: A fragment shader of the app's (`LiquidGlassFilterEffect.shader`).
- LiquidGlassSoftFrostBand: The soft `LiquidGlassFrostBand`, which dissolves into what lies under it (`LiquidGlassFrostBand.soft`).
- RenderLiquidGlassBackdropFilter: Paints its child over a `LiquidGlassBackdropFilterLayer` of `effect`, clipped to its own bounds: what `LiquidGlassBackdropFilter` (from `widgets.dart`) draws.
