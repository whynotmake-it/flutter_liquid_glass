---
title: Kinds of glass
names: LiquidGlassCustomSettings, LiquidGlassIos27LensSettings, LiquidGlassIos27LoupeSettings, LiquidGlassIos27Settings, LiquidGlassSettings
---

# Kinds of glass

The glass of iOS 27, the lenses it lifts out of a control, and glass of your own numbers, all as one value you give a layer.

*Recording: Photos scroll under three glass squares. Regular glass frosts them, clear glass only bends their edges, and custom glass strengthens their colors.*

```dart
static const _kinds = <(String, LiquidGlassSettings)>[
  ('Regular', LiquidGlassSettings.ios27Regular()),
  ('Clear', LiquidGlassSettings.ios27Clear()),
  (
    'Custom',
    LiquidGlassSettings.custom(
      colorModel: LiquidGlassColorModel.direct(saturation: 1.4),
      refractionHeight: 30,
      refractionAmount: 44,
      lens: LiquidGlassLens(dispersion: -0.2),
      blur: 1.5,
    ),
  ),
];
```

`LiquidGlassLayer.settings` takes a `LiquidGlassSettings`. Leave it out and you get iOS 27 regular
glass.

- `LiquidGlassSettings.ios27Regular`: buttons, bars, menus, panels, anything with text on it
- `LiquidGlassSettings.ios27Clear`: controls over photos and video
- `LiquidGlassSettings.ios27Lens`: the lens a finger lifts out of a tab bar or a segmented control
- `LiquidGlassSettings.ios27SwitchThumb`, `LiquidGlassSettings.ios27SliderThumb`: the thumb of a held
  switch or slider
- `LiquidGlassSettings.ios27Loupe`: the loupe over a text field's caret
- `LiquidGlassSettings.custom`: everything else

You don't set the blur, the bend, the light or the color of the iOS kinds. They were measured on
iOS 27 and follow the size of the shape and the system: light or dark, Increase Contrast, the Liquid
Glass slider, Reduce Transparency. The nearest `LiquidGlassTheme` says what the system is set to:
[Following the system](renderer/theme).

## Regular and clear glass

*Live glass on the page: A glass panel over a coast with a choice of regular or clear glass, its height and the position of the system's Liquid Glass slider*

Regular glass changes with its size. Up to 64 points on the shorter side it colors the page as a
control does, from 160 as a panel does, and in between it mixes the two. Its blur grows with the size
and with the slider.

It also casts a shadow, faint up to 64 points and full from 160. `castsShadow: false` leaves it out:

```dart
const LiquidGlassSettings.ios27Regular(castsShadow: false)
```

Clear glass colors the page the same at every size, and casts no shadow. It blurs only once the
slider moves up or Reduce Transparency is on. Its bend follows the size: whole from 93 points on the
shorter side, less on smaller glass.

Both kinds are a `LiquidGlassIos27Settings`, and `clear` tells them apart.

## Lift a lens

The glass iOS lifts out of a held control changes as it rises: its edge bends the page more and more,
and a thumb that rests frosted clears. `lift` runs from 0 at rest to 1. The renderer animates nothing,
so you write the lift of every frame, best through `LiquidGlassLayer.live`, which needs no rebuild:

*Recording: A finger holds a frosted capsule over large words. It clears into a lens while it is held and frosts over when it is let go.*

```dart
late final _lift = AnimationController(
  vsync: this,
  duration: const Duration(milliseconds: 500),
)..addListener(_draw);
final _frame = ValueNotifier(_at(0));

static LiquidGlassLayerFrame _at(double lift) => LiquidGlassLayerFrame(
  settings: LiquidGlassSettings.ios27SwitchThumb(lift: lift),
);

void _draw() => _frame.value = _at(Curves.easeOut.transform(_lift.value));

@override
Widget build(BuildContext context) => GestureDetector(
  behavior: HitTestBehavior.opaque,
  onTapDown: (_) => _lift.forward(),
  onTapUp: (_) => _lift.reverse(),
  onTapCancel: _lift.reverse,
  child: LiquidGlassLayer.live(
    frame: _frame,
    child: const LiquidGlass(
      shape: LiquidRoundedSuperellipse.capsule,
      child: SizedBox(width: 280, height: 184),
    ),
  ),
);
```

*Live glass on the page: A lens over ruled paper with a choice of two kinds, its lift and its width*

- `LiquidGlassSettings.ios27Lens` keeps the colors of the page. At rest it does nothing to the page
  but light its own rim. Lifted, its edge bends the page, pulls in what lies up to 9 points outside,
  and parts red from blue.
- `LiquidGlassSettings.ios27SwitchThumb` rests blurred and lifts clear. Lifted, it bends the page twice
  as far, lightens black and parts no colors.
- `LiquidGlassSettings.ios27SliderThumb` is the switch's thumb without the pull.

None of them casts a shadow. All three are a `LiquidGlassIos27LensSettings` with its `lift`, `small`
for the two thumbs, and `pulls`.

## The loupe

*Live glass on the page: The glass of iOS's text loupe over large words, with a slider for how far it is open*

`LiquidGlassSettings.ios27Loupe` is only the glass. It wears the look of its open size, 85 points
high, however small it is while it opens, so write `open` from 0 to 1 along with its size. It does
not magnify, because no glass here does: draw the text larger under it yourself, as the
[example loupe](https://github.com/whynotmake-it/flutter_liquid_glass/blob/main/packages/liquid_glass_renderer/example/lib/loupe/liquid_glass_loupe.dart)
does. Reduce Motion takes away its bend and its parted colors, Reduce Transparency only the bend. It
is a `LiquidGlassIos27LoupeSettings`, measured on the iOS 27.2 simulator.

## Glass of your own

`LiquidGlassSettings.custom` puts together a face and an edge. Only the face is required:

```dart
const LiquidGlassSettings.custom(
  colorModel: LiquidGlassColorModel.direct(saturation: 1.3),
  refractionHeight: 24,
  refractionAmount: 40,
  blur: 3,
)
```

- `colorModel` is the face: how the glass colors what shows through it, and its rim.
  [Tint and color](renderer/color) has them all.
- `refractionHeight`, `refractionAmount`, `refractionFitsShape` and `lens` are the edge:
  [Refraction and lenses](renderer/refraction).
- `shadows` is a list of `LiquidGlassShadow`, cast as given at every size:
  [Glow and shadow](renderer/light).
- `blur` is below.

It still follows the system. Light and dark change its color, Reduce Transparency takes away the bend
of its bevel, and the iOS faces keep following Increase Contrast and the slider.

### Set the blur

*Live glass on the page: Custom glass over large words with a slider for its blur*

`blur` is the sigma of a Gaussian blur in logical pixels, the same number as in Flutter's
`ImageFilter.blur`. 0 doesn't blur. Left null, the glass blurs the way its face does on iOS, which
follows the size and the slider and adds the milky fill of regular glass. A number adds no fill.

To compare: where regular glass is drawn with one Gaussian blur, as fake glass is, a shape 94 points
across takes a sigma of 4.5 with the slider at 0, 6.9 in the middle and 18.7 at 1.

`LiquidGlassCustomSettings.copyWith` changes some of the values and keeps the rest. It cannot set
`blur` back to null.

## Reference

### LiquidGlassSettings.custom

- `colorModel`: `LiquidGlassColorModel`. The face and rim of the glass, and its blur where `blur` is null.
- `refractionHeight`: `double`, by default `20`. Width of the refracting bevel in logical pixels, measured inward from the silhouette.
- `refractionAmount`: `double`, by default `60`. How far inside the silhouette, in logical pixels, the outermost pixel of the glass samples the backdrop.
- `refractionFitsShape`: `bool`, by default `true`. Whether small shapes shrink the bevel to fit.
- `lens`: `LiquidGlassLens`, by default `LiquidGlassLens.none`. What the glass does as a lens to what lies under it: its pull, shrink, colour parting and dispersion, about the middle of the layer's glass.
- `blur`: `double?`. How far the glass blurs what it shows, as the sigma of a Gaussian in logical pixels, or null for `colorModel`'s blur and fill, which follow the slider, the size of the glass and the display. A number blurs the whole face as `ImageFilter.blur` of that sigma draws on Impeller and fills nothing; `0` does not blur.
- `shadows`: `List<LiquidGlassShadow>`, by default `const []`. The shadows every shape of the layer casts.

### LiquidGlassSettings.ios27Regular

- `castsShadow`: `bool`, by default `true`. Whether every shape casts the shadow iOS 27 casts under regular glass: a faint contact shadow up to 64 points on the shorter side, the full one from 160. Clear glass casts none.

`LiquidGlassSettings.ios27Clear` takes no parameters. The three lenses take `lift` and the loupe
`open`, both required.

### Fields of the iOS kinds

- `clear`: `bool`. Whether this is `Glass.clear`.
- `castsShadow`: `bool`. Whether every shape casts the shadow iOS 27 casts under regular glass: a faint contact shadow up to 64 points on the shorter side, the full one from 160. Clear glass casts none.

- `lift`: `double`. How far the lens is lifted, from 0 at rest to 1, drawn past either end as that end.
- `small`: `bool`. Whether the lens is a switch's or a slider's thumb.
- `pulls`: `bool`. Whether the lens pulls in its surroundings as it lifts.

- `open`: `double`. How far the loupe is open, from 0 closed to 1, drawn past either end as that end.

- LiquidGlassCustomSettings: Glass of your own (`LiquidGlassSettings.custom`).
- LiquidGlassIos27LensSettings: One of the lenses iOS lifts out of a held control (`LiquidGlassSettings.ios27Lens`, `LiquidGlassSettings.ios27SwitchThumb`, `LiquidGlassSettings.ios27SliderThumb`): a closed set.
- LiquidGlassIos27LoupeSettings: The loupe iOS raises over a text field's caret (`LiquidGlassSettings.ios27Loupe`).
- LiquidGlassIos27Settings: iOS 27 regular or clear glass (`LiquidGlassSettings.ios27Regular`, `LiquidGlassSettings.ios27Clear`).
- LiquidGlassSettings: The whole glass of one `LiquidGlassLayer`: its kind, optics, blur, face, rim, shadows and lens. Every shape on the layer is this glass; a shape picks only its tint.
