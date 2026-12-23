---
title: Content on glass
names: GlassBackdropFill, GlassBackdropFillDetails, GlassMaterialContext, GlassMaterialScope, GlassPresentationBoundary, GlassStackHost, GlassStackedPresence, GlassVibrancy, GlassVibrantFill
---

# Content on glass

Text, icons and fills that stay readable on glass and let it show through. Colors for tinted glass, cells that shift the glass under them, and what a presentation of your own has to reset.

*Recording: A panel of glass with four room buttons on it. Unlit rooms are cells a shade off the glass, with the photo behind still showing through them. A tap lights one up in solid yellow.*

```dart
@override
Widget build(BuildContext context) => GlassSurface(
  role: GlassRole.panel,
  shape: const LiquidRoundedSuperellipse(radius: 34),
  child: GlassMaterialScope(
    glass: const AlwaysStoppedAnimation(1),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: SizedBox(
        width: 272,
        child: Wrap(
          spacing: 10,
          runSpacing: 10,
          children: _rooms.map(_cell).toList(),
        ),
      ),
    ),
  ),
);

Widget _cell(String room) {
  final lit = _lit.contains(room);
  return GestureDetector(
    onTap: () => _press(room),
    child: GlassClip(
      shape: const LiquidRoundedSuperellipse(radius: 22),
      child: lit
          ? ColoredBox(color: _lamp, child: _label(room, _onLamp))
          : GlassVibrantFill(
              color: GlassColors.secondarySystemBackground.resolveFrom(
                context,
              ),
              vibrancy: const GlassVibrancy(light: -26, dark: 34),
              child: _label(room, GlassTheme.colorsOf(context).label),
            ),
    ),
  );
}
```

The unlit cells have no color. Each one is the glass itself, moved a little toward black in light
mode and toward white in dark mode, so the flowers behind the panel run on through it. The lit ones
are a plain solid color, and read as lit because nothing shows through.

## Pick a text color that reads

Regular glass follows the appearance, so on untinted glass the label colors work as they do on a
page. `GlassTheme.colorsOf` gives them resolved, from `label` down to `quaternaryLabel`.

On tinted glass the tint decides:

*Recording: Six capsules of tinted glass. Moss, plum and rust carry white text, lemon, sky and sand carry black.*

```dart
Widget build(BuildContext context) {
  final contentOn = GlassTheme.contentColorOf(context);
  return Wrap(
    alignment: WrapAlignment.center,
    spacing: 12,
    runSpacing: 12,
    children: [
      for (final MapEntry(key: name, value: tint) in _tints.entries)
        GlassSurface(
          glass: Glass.regular(tint: tint),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
            child: Text(
              name,
              style: TextStyle(
                color: contentOn(tint),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
    ],
  );
}
```

`GlassTheme.contentColorOf` returns a function you can ask about every fill in a `build`. It answers
white, or black where white would get lost, and under Increase Contrast it changes to black sooner.
On your app's accent it answers the theme's `primaryContrastingColor`, if you have set one.

On clear glass the page shows through at full strength. Give the text on it a color that holds
against anything that may scroll past, and a heavier weight.

## Fill a cell without covering the glass

A gray fill on glass turns it into plastic. `GlassVibrantFill` shifts the glass under it instead:

| The content sits on | The fill draws |
| --- | --- |
| Glass | what lies under it, shifted by `vibrancy` |
| An opaque fill | `color` |
| Something between the two, as a sheet docks | `color`, fading in over the shifted glass |
| Anything, under Reduce Transparency | `color` |

`GlassVibrancy` is the shift: how many of the 255 levels each channel moves, once for light mode and
once for dark. Negative goes toward black. The room buttons shift by -26 in light and 34 in dark.
The cards of a [list](widgets/list) in a sheet shift by about 15, which is quieter.

**Resolve the color first** `color` takes a color that is ready to paint. A system color such as `GlassColors.systemFill` has
  one value for light and one for dark, and an unresolved one stops a debug build with "A
  GlassDynamicColor was read before it was resolved". Pass
  `GlassColors.systemFill.resolveFrom(context)`. The `fallback` of a `GlassBackdropFill` wants the
  same.

A fill only knows it is on glass if something above it says so. A [sheet](widgets/sheet) does, and
nothing else in the package. On a panel of your own, put a `GlassMaterialScope` around the content.
Without it the fill is a plain `color`:

```dart
const GlassSurface(
  role: GlassRole.panel,
  child: GlassMaterialScope(
    glass: AlwaysStoppedAnimation(1),
    child: RoomList(),
  ),
)
```

For a highlight that comes and goes, pass a `strength` between 0 and 1. At 0 the fill reads nothing
and costs nothing. As a sheet docks, such a fill changes from glass to `color` at the halfway point
instead of fading over.

### Follow it yourself

`GlassMaterialContext.of` tells any widget what it sits on. `GlassMaterialContext.isGlass` is a yes
or no and rebuilds the widget when it flips. `GlassMaterialContext.glass` is the exact share, which
moves on every frame while a sheet docks. Outside every scope the answer is
`GlassMaterialContext.opaque`.

```dart
final onGlass = GlassMaterialContext.of(context).isGlass;
final line = onGlass
    ? const Color(0x40FFFFFF)
    : GlassColors.separator.resolveFrom(context);
```

## Put glass on a solid card

The other way around, a glass button on a card of one solid color has nothing to show but that
color. Say so, and it is drawn over the color directly. It copies and blurs nothing, which adds up
in a list with a button on every card:

```dart
final card = GlassColors.secondarySystemBackground.resolveFrom(context);
final invite = DecoratedBox(
  decoration: ShapeDecoration(
    color: card,
    shape: const LiquidRoundedSuperellipse(radius: 20),
  ),
  child: GlassMaterialScope.opaque(color: card, child: const InviteRow()),
);
```

`GlassMaterialScope.opaque` resolves a system color by itself. The decoration can't, so the sample
resolves it once for both.

What you paint between the color and the glass no longer shows through, a separator for example.
Leave `color` out where the card holds a picture or a gradient, and the glass reads the screen as
usual. Lifted lenses, such as a switch's thumb, always read it.

## Recolor what lies under

*Recording: A photo of a coast, its right part shown as an orange film negative. A finger drags a glass handle along the edge between them and develops more of the picture.*

```dart
static const _negative = <double>[
  -1, 0, 0, 0, 255, //
  0, -1, 0, 0, 225, //
  0, 0, -1, 0, 195, //
  0, 0, 0, 1, 0, //
];
var _developed = 0.42;

@override
Widget build(BuildContext context) => LayoutBuilder(
  builder: (context, box) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    dragStartBehavior: DragStartBehavior.down,
    onHorizontalDragUpdate: (drag) => setState(() {
      final moved = _developed + drag.delta.dx / box.maxWidth;
      _developed = moved.clamp(0.1, 0.9);
    }),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Positioned.fill(
          left: box.maxWidth * _developed,
          child: const GlassBackdropFill(
            matrix: _negative,
            fallback: Color(0x99C46A2B),
          ),
        ),
        Positioned(
          left: box.maxWidth * _developed - _Handle.width / 2,
          top: 0,
          bottom: 0,
          child: const Center(child: _Handle()),
        ),
      ],
    ),
  ),
);
```

`GlassBackdropFill` is what a vibrant fill is made of: a box that shows everything drawn under it
through a color matrix. The matrix is the one `ColorFilter.matrix` takes, so inverting, night mode, a
sepia print or a single channel are all twenty numbers away. It paints `fallback` instead under a
flat renderer, which reads nothing from the screen, and while Reduce Transparency is on.

The box asks the renderer to draw it. A renderer of yours gets a `GlassBackdropFillDetails` with the
matrix, the fallback and the strength; `GlassBackdropFillDetails.matrixAt` and
`GlassBackdropFillDetails.fallbackAt` give both at any share.

## Start a presentation of your own

What a panel says about its content must not leak into something shown over it. A popover opened from
yellow glass isn't on yellow glass. The package's sheets, menus and alerts reset that by themselves.
For a presentation you write, wrap its content:

```dart
GlassPresentationBoundary(
  level: GlassInterfaceLevel.elevated,
  child: GlassSurface(role: GlassRole.panel, child: child),
)
```

Theme, traits, motion preferences and renderer carry over when you show it with `showPresentation` or
a `PresentationPortal` ([Presentations](motion/presentations)). A bare `Navigator.push` has only
what lies above the navigator. The material, the text style, the icon color and the interface level
start again. Pass `GlassInterfaceLevel.base` for something that
replaces the page and null for a small helper, such as a tooltip, that belongs to where it opened.

### Stack on a sheet

A sheet opened from a sheet pushes the lower one back and darkens it. A presentation of yours can
take either side.

To sit on top, implement `GlassStackedPresence`, find the host below with
`GlassPresentationBoundary.maybeStackHostOf`, and call `GlassStackHost.stack` as you come in and
`GlassStackHost.unstack` as you leave. A glass sheet below then recedes under you by these values:

- `entry`: `double`. How far the presentation has come in, from 0 to 1.
- `dock`: `double`. How far it is docked, from 0 floating to 1 edge to edge at its largest: a docked presentation presses the one below back as it comes in.
- `recede`: `double`. How far it presses a docked presentation below it back, from 0 to 1: `entry` times `dock` for a presentation that only moves on its own.
- `dimming`: `double`. How strongly it dims what lies under it, from 0 to 1.
- `presence`: `PresenceStatus`. Where it stands: a floating presentation below hides under it once it is `PresenceStatus.shown`.
- `stackedDimming`: `double`. How strongly what is stacked on it dims it, from 0 to 1: it deepens the cover of the presentation below.

To be the one below, pass a `GlassStackHost` as the boundary's `stackHost`, and draw yourself pushed
back while something is stacked. `GlassStackHost.dock` is how far you are docked: 0 while floating,
1 edge to edge, and 0 for anything that isn't a sheet.

## Accessibility

- **Contrast is yours to check** where you pick the tint. `contentColorOf` chooses the better of two
  colors, and a middle gray leaves both of them weak.
- **Reduce Transparency.** Vibrant fills draw their `color`, so choose one that carries the text on
  it, and look at the page once with the setting on.
- **Grayscale and color blindness.** Vibrancy is a small difference in brightness. Mark a chosen cell
  with an icon or a weight as well, as the filled light bulb does.

## Reference

### GlassVibrantFill

- `color`: `Color`. The colour of the fill on an opaque fill.
- `vibrancy`: `GlassVibrancy?`. How the fill shifts the glass under it, or null to leave it as it is.
- `strength`: `ValueListenable<double>?`. How much of the fill shows, 0 to 1, or null for all of it.
- `child`: `Widget?`. The content, laid out as the fill.

### GlassMaterialScope

- `glass`: `ValueListenable<double>`. How much of what the content sits on is glass (`GlassMaterialContext.glass`).
- `child`: `Widget`. The content.

- GlassBackdropFill: A box filled with what lies under it seen through `matrix`, drawn by the renderer above (`GlassRenderer.buildBackdropFill`); a renderer that reads no backdrop fills it with `fallback`.
- GlassBackdropFillDetails: What a renderer needs to fill a box with what lies under it seen through a colour matrix, as iOS 27 draws a cell over a floating sheet's glass.
- GlassMaterialContext: What the content at a context sits on: glass, or an opaque fill.
- GlassMaterialScope: Says what the content below sits on, for `GlassMaterialContext.of`.
- GlassPresentationBoundary: Where a presentation's own place begins: what it carries from where it was shown, and what it starts afresh.
- GlassStackHost: A presentation that others stack on: it draws itself under the `GlassStackedPresence` stacked on it.
- GlassStackedPresence: A presentation stacked on another, as the one below reads it: how far it has come in, how it covers what lies under it.
- GlassVibrancy: How a `GlassVibrantFill` shifts the glass under it: every colour channel moved by `light` levels of 255 in the light appearance and by `dark` in the dark one, negative toward black.
- GlassVibrantFill: A box filled as iOS 27 fills a cell on a sheet's glass: the glass under it shifted by `vibrancy` where the content sits on glass, `color` where it sits on an opaque fill (`GlassMaterialContext`).
