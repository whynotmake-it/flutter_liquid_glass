---
title: Tint and color
words: tint color, saturation
names: LiquidGlassColorModel, LiquidGlassDirectColorModel, LiquidGlassIos27ColorModel, LiquidGlassIos27LensColorModel
---

# Tint and color

Give a shape its own tint, choose the face glass wears, and set how it colors the page and lights its rim.

*Recording: A finger pushes a red and a blue drop of glass into a yellow one. The colors flow over into each other where the drops join.*

```dart
Widget build(BuildContext context) => LiquidGlassLayer(
  child: LiquidGlassBlendGroup(
    blend: 36,
    child: SizedBox.expand(
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (final (index, (color, offset)) in _drops.indexed)
            Transform.translate(
              offset: offset,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onPanUpdate: (drag) => setState(
                  () => _drops[index] = (color, offset + drag.delta),
                ),
                child: LiquidGlass(
                  tint: color,
                  shape: const LiquidOval(),
                  child: const SizedBox.square(dimension: 116),
                ),
              ),
            ),
        ],
      ),
    ),
  ),
);
```

Color comes from two places. A tint belongs to one shape. The face, which decides how the page looks
through the glass, belongs to the layer.

## Tint a shape

`LiquidGlass.tint` is a color, and its alpha is how strongly it shows. Shapes that blend keep their
own tints and cross over where they meet.

*Live glass on the page: A tinted capsule over an aurora with its color, the strength of the tint and a choice of regular or clear glass*

On iOS glass one tint becomes a range of tones, so the page still shows through a fully opaque tint:

*Recording: The same orange glass over black, dark gray, light gray and white. It gets lighter with what lies under it.*

One opaque orange over four grays.

| | Over black | Over white |
| --- | --- | --- |
| Light glass, and clear glass always | darker, about three quarters of the color on regular glass | the color itself |
| Dark glass | the color itself | paler |

A gray tint follows a law of its own. Because of that, gray and colored tints are different looks,
and a layer draws at most [three looks](renderer/layers#when-to-add-a-layer).

## Choose a face

`LiquidGlassSettings.ios27Regular` and the other iOS kinds bring their face with them. Custom glass
names one, a `LiquidGlassColorModel`, and wears it over whatever edge you give it:

*Live glass on the page: Glass over flowers with a choice of five faces*

The blur is off here, so that only the face changes.

- `LiquidGlassColorModel.ios27Regular` washes the page toward white or black, the way buttons and
  bars do. It follows the size of the shape, the slider and Increase Contrast.
- `LiquidGlassColorModel.ios27Clear` is almost transparent and the same at every size.
- `LiquidGlassColorModel.ios27Lens` changes no color. `LiquidGlassColorModel.ios27SmallLens` only
  lifts black to a tenth of white.
- `LiquidGlassColorModel.direct` is yours to set.

No face carries a brightness. Light or dark comes from the nearest `LiquidGlassTheme`, so glass never
disagrees with its neighbors.

## Set the colors yourself

The direct model applies your numbers at every size of the glass, in light and in dark:

*Live glass on the page: Glass over flowers with sliders for saturation, gamma and vibrancy*

- `saturation` strengthens or grays what shows through, the tint included. Vivid colors always get more
  than you ask for, up to 0.4, so at 0 they are muted and not quite gray.
- `transmissionGamma` is the power each channel of the page is raised to. Above 1 the glass darkens the
  middle tones, below 1 it lightens them. Black and white stay.
- `vibrancy` brightens colorful parts and leaves gray ones alone. It counts the tint as well. Fake
  glass leaves it out.

Without a `blur` of its own, glass with the direct model or a lens face blurs and fills as regular
glass does.

## Light the rim

Four more values draw the edge of the direct model. Left null, each is regular glass's in the current
appearance.

*Live glass on the page: Glass over sand dunes with sliders for the light, the dark line and the inner shadow of its rim*

| Value | What it draws | Null means |
| --- | --- | --- |
| `glintStrength` | the light on the rim, 1.2 points wide, along the top and the bottom edge | 0.6 |
| `contourStrength` | the dark line around the outside, 0.75 points wide | 0.43 light, 0.88 dark |
| `contourDirectionality` | how far that line fades at the top and the bottom: at 0 it runs all around, at 1 it stays only at the sides | 0.77 light, 1 dark |
| `bevelShadowStrength` | the shadow the rim casts on the face, below the top edge | 0.036 |

The glint takes the color of the page instead of adding white. The rim is fitted to captures of
iOS 27; the iOS faces draw the light of iOS itself and have none of these values.

### Glint brighter than white

The glint aims past the white of a normal display. Whether that reaches the eye depends on the
surface Flutter draws into:

- **iOS**: set `FLTEnableWideGamut` to `true` in `Info.plist`. The surface then holds values up to
  about 1.25. They reach the display once the app sets `wantsExtendedDynamicRangeContent` on the
  Flutter view's `CAMetalLayer`.
- **macOS**: `FLTEnableWideGamut` keeps the full range on displays that have it.
- **Android**: the surface has 8 bits a channel, so the glint stops at white.

## Reference

### LiquidGlassColorModel.direct

- `saturation`: `double`, by default `1`. The saturation of what the glass shows: `1` keeps a muted color, `0` greys it.
- `transmissionGamma`: `double`, by default `1`. The gamma each channel of what the glass shows is raised to.
- `vibrancy`: `double`, by default `0`. How far full glass brightens the colorful parts of what it shows: every channel rises by this times the difference between the pixel's highest and lowest channel, so greys stay as they are.
- `glintStrength`: `double?`. The strength of the glint, or null for regular glass's.
- `contourStrength`: `double?`. The strength of the dark contour, or null for regular glass's in the theme's brightness.
- `contourDirectionality`: `double?`. How far the contour follows the light axis, or null for regular glass's in the theme's brightness.
- `bevelShadowStrength`: `double?`. The strength of the inner shadow the rim casts, or null for regular glass's.

The values are the fields of `LiquidGlassDirectColorModel`. The iOS faces take no parameters. Read
back, regular and clear glass are a `LiquidGlassIos27ColorModel` with `clear`, and the lenses' faces a
`LiquidGlassIos27LensColorModel` with `small`.

- LiquidGlassColorModel: The face and rim of custom glass (`LiquidGlassSettings.custom`).
- LiquidGlassDirectColorModel: The `LiquidGlassColorModel` that applies its numbers directly (`LiquidGlassColorModel.direct`).
- LiquidGlassIos27ColorModel: The face of iOS 27 regular or clear glass (`LiquidGlassColorModel.ios27Regular`, `LiquidGlassColorModel.ios27Clear`).
- LiquidGlassIos27LensColorModel: The face of a lens iOS 27 lifts out of a held control (`LiquidGlassColorModel.ios27Lens`, `LiquidGlassColorModel.ios27SmallLens`).
