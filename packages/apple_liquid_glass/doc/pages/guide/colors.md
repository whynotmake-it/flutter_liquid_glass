---
title: Colors
words: ColorScheme, CupertinoColors, system colors, dynamic color
names: GlassColors, GlassDynamicColor, GlassTintAdjustment, GlassTintAdjustmentMode, GlassTintDimming
---

# Colors

iOS 27's system colors with a value for light, dark, Increase Contrast and raised surfaces, how to make and resolve one of your own, and why the accent turns gray under an alert.

*Recording: Eighteen swatches, from systemBlue to systemGray6. Each has four fields with their hex values: light and dark on top, light and dark with Increase Contrast below.*

Left is light, right is dark. The lower half is what Increase Contrast turns them into. The demo reads the values from GlassColors.

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/colors/_hex.dart';

class const Accents({super.key}) extends StatelessWidget {
  static const _colors = {
    'systemBlue': GlassColors.systemBlue,
    'systemGreen': GlassColors.systemGreen,
    'systemRed': GlassColors.systemRed,
    'systemOrange': GlassColors.systemOrange,
    'systemYellow': GlassColors.systemYellow,
    'systemMint': GlassColors.systemMint,
    'systemTeal': GlassColors.systemTeal,
    'systemCyan': GlassColors.systemCyan,
    'systemIndigo': GlassColors.systemIndigo,
    'systemPurple': GlassColors.systemPurple,
    'systemPink': GlassColors.systemPink,
    'systemBrown': GlassColors.systemBrown,
    'systemGray': GlassColors.systemGray,
    'systemGray2': GlassColors.systemGray2,
    'systemGray3': GlassColors.systemGray3,
    'systemGray4': GlassColors.systemGray4,
    'systemGray5': GlassColors.systemGray5,
    'systemGray6': GlassColors.systemGray6,
  };

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(24),
    children: [
      Wrap(
        spacing: 14,
        runSpacing: 18,
        alignment: WrapAlignment.center,
        children: [
          for (final MapEntry(key: name, value: color) in _colors.entries)
            Swatch(name, color),
        ],
      ),
    ],
  );
}

class const Swatch(
  final String name,
  final GlassDynamicColor color, {
  super.key,
}) extends StatelessWidget {
  static const _cell = SizedBox(height: 40);

  List<(Color, Color)> get _pairs => [
    (color.color, color.darkColor),
    (color.highContrastColor, color.darkHighContrastColor),
  ];

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 106,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRSuperellipse(
          borderRadius: BorderRadius.circular(18),
          child: Column(
            children: [
              for (final (light, dark) in _pairs)
                Row(
                  children: [
                    for (final color in [light, dark])
                      Expanded(
                        child: ColoredBox(color: color, child: _cell),
                      ),
                  ],
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        GlassDefaultTextStyle(
          role: GlassTextRole.footnote,
          style: const TextStyle(fontWeight: FontWeight.w600),
          child: Text(name),
        ),
        GlassDefaultTextStyle(
          role: GlassTextRole.caption2,
          style: TextStyle(color: GlassTheme.colorsOf(context).secondaryLabel),
          child: Column(
            children: [
              for (final (light, dark) in _pairs)
                Row(
                  children: [
                    for (final color in [light, dark])
                      Expanded(child: Text(hexOf(color))),
                  ],
                ),
            ],
          ),
        ),
      ],
    ),
  );
}
```

`hexOf` is in a file beside this one.

A `GlassColors` constant is one color with several values. Which one you see depends on where it is
drawn: in light or dark, with or without Increase Contrast, on the page or on a sheet above it. The
values are measured on iOS 27.2.

They aren't the ones in Flutter's `CupertinoColors`, which are older. Nearly every accent changed
with the redesign: `systemBlue` is 0088FF where Cupertino has 007AFF, and `systemPurple` is far
closer to pink. Separators are fainter, and the gray labels are stronger under Increase Contrast.

## Colors by job

Pick a color by what it's for and the dark appearance comes with it.

*Recording: Two cards, one light and one dark. Each lists six label colors as text and twelve fills, separators and backgrounds as swatches, with the values.*

A percentage is the alpha. Colors without one are opaque.

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/colors/_hex.dart';

class const Roles({super.key}) extends StatelessWidget {
  static const _labels = {
    'label': GlassColors.label,
    'secondaryLabel': GlassColors.secondaryLabel,
    'tertiaryLabel': GlassColors.tertiaryLabel,
    'quaternaryLabel': GlassColors.quaternaryLabel,
    'placeholderText': GlassColors.placeholderText,
    'link': GlassColors.link,
  };

  static const _surfaces = {
    'systemFill': GlassColors.systemFill,
    'secondarySystemFill': GlassColors.secondarySystemFill,
    'tertiarySystemFill': GlassColors.tertiarySystemFill,
    'quaternarySystemFill': GlassColors.quaternarySystemFill,
    'separator': GlassColors.separator,
    'opaqueSeparator': GlassColors.opaqueSeparator,
    'systemBackground': GlassColors.systemBackground,
    'secondarySystemBackground': GlassColors.secondarySystemBackground,
    'tertiarySystemBackground': GlassColors.tertiarySystemBackground,
    'systemGroupedBackground': GlassColors.systemGroupedBackground,
    'secondarySystemGroupedBackground':
        GlassColors.secondarySystemGroupedBackground,
    'tertiarySystemGroupedBackground':
        GlassColors.tertiarySystemGroupedBackground,
  };

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Wrap(
        spacing: 16,
        runSpacing: 16,
        alignment: WrapAlignment.center,
        children: [
          for (final brightness in Brightness.values.reversed)
            GlassTraitsOverride(
              data: GlassTraitsOverrideData(brightness: brightness),
              child: const RoleCard(_labels, _surfaces),
            ),
        ],
      ),
    ],
  );
}

class const RoleCard(
  final Map<String, Color> labels,
  final Map<String, Color> surfaces, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Color resolved(Color color) => GlassDynamicColor.resolve(color, context);
    Widget row(String name, Color color, Widget? swatch) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.5),
      child: Row(
        spacing: 10,
        children: [
          ?swatch,
          Expanded(
            child: Text(
              name,
              maxLines: 1,
              style: TextStyle(
                fontSize: swatch == null ? 17 : 12,
                color: resolved(swatch == null ? color : GlassColors.label),
              ),
            ),
          ),
          Text(
            hexOf(resolved(color)),
            style: TextStyle(
              fontSize: 11,
              color: resolved(GlassColors.secondaryLabel),
            ),
          ),
        ],
      ),
    );
    return Container(
      width: 356,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: ShapeDecoration(
        color: resolved(GlassColors.systemBackground),
        shape: RoundedSuperellipseBorder(
          borderRadius: BorderRadius.circular(28),
          side: BorderSide(color: resolved(GlassColors.separator)),
        ),
      ),
      child: Column(
        children: [
          for (final MapEntry(key: name, value: color) in labels.entries)
            row(name, color, null),
          const SizedBox(height: 8),
          for (final MapEntry(key: name, value: color) in surfaces.entries)
            row(
              name,
              color,
              Container(
                width: 36,
                height: 26,
                decoration: ShapeDecoration(
                  color: resolved(color),
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(9),
                    side: BorderSide(
                      width: 0.5,
                      color: resolved(GlassColors.separator),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
```

`hexOf` is in a file beside this one.

- **Labels** are for text and glyphs, from `label` for a title to `quaternaryLabel` for a watermark.
  All but `label` and `link` are translucent, so they take on some of what lies under them.
- **Fills** go under things that stand on a page. The larger the thing, the fainter its fill:
  `systemFill` for a thin bar, `secondarySystemFill` for a gray button, `tertiarySystemFill` for a
  field or a segmented control, `quaternarySystemFill` for a wide area.
- **Backgrounds** come in two sets of three. The plain set starts from white. The grouped set starts
  from light gray and puts white cards on it, as Settings does. Take the next one in the same set
  for each layer you put on top.
- **Separators** are translucent, or `opaqueSeparator` where lines cross.

In the dark a background can't cast a visible shadow, so iOS makes raised surfaces lighter instead.
`systemBackground` is black on a page and 1C1C1E on a sheet. A presentation sets that level for its
content by itself.

## Use one

A component takes a dynamic color as it is and resolves it where it draws. Flutter's own widgets
don't know about it, so resolve it for them:

```dart
class Ground extends StatelessWidget {
  const Ground({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: GlassDynamicColor.resolve(GlassColors.systemBackground, context),
    child: child,
  );
}
```

`GlassDynamicColor.resolve` takes any `Color` and gives a plain one back unchanged, so you can call
it on a color you were handed. `GlassDynamicColor.maybeResolve` also takes null.

Resolve before you change it. `GlassColors.label.withValues(alpha: 0.5)` can't know which of its
values to fade: in debug it throws, and in release it fades the light one.

For text you rarely need any of this. Under a `GlassScope` plain text is already in the label color,
and `GlassTheme.colorsOf` gives the four label colors resolved, with your theme's in place.

## Make one

Give it as many values as you have:

```dart
const paper = GlassDynamicColor.withBrightness(
  color: Color(0xFFFFFBF2),
  darkColor: Color(0xFF38202A),
);

const rust = GlassDynamicColor.withBrightnessAndContrast(
  color: Color(0xFFC2542D),
  darkColor: Color(0xFFFF8A5B),
  highContrastColor: Color(0xFF8E3412),
  darkHighContrastColor: Color(0xFFFFB494),
);
```

The unnamed constructor takes all eight, with the raised ones. A theme that moves from one dynamic
color to another moves every value, so `GlassDynamicColor.lerp` gives a dynamic color back.

A resolved dynamic color still knows its other values, and it never equals a plain `Color` with the
same channels. `GlassDynamicColor.plain` drops them, for a test or a key that compares colors.

- `color`: `Color`. The light value.
- `darkColor`: `Color`. The dark value.
- `highContrastColor`: `Color`. The light value under increased contrast.
- `darkHighContrastColor`: `Color`. The dark value under increased contrast.
- `elevatedColor`: `Color`. The light value of elevated content.
- `darkElevatedColor`: `Color`. The dark value of elevated content.
- `highContrastElevatedColor`: `Color`. The light value of elevated content under increased contrast.
- `darkHighContrastElevatedColor`: `Color`. The dark value of elevated content under increased contrast.
- `a`: `double`. The alpha channel of this color.
- `r`: `double`. The red channel of this color.
- `g`: `double`. The green channel of this color.
- `b`: `double`. The blue channel of this color.
- `colorSpace`: `ColorSpace`. The color space of this color.
- `value`: `int`. A 32 bit value representing this color.
- `alpha`: `int`. The alpha channel of this color in an 8 bit value.
- `red`: `int`. The red channel of this color in an 8 bit value.
- `green`: `int`. The green channel of this color in an 8 bit value.
- `blue`: `int`. The blue channel of this color in an 8 bit value.
- `opacity`: `double`. The alpha channel of this color as a double.

## Color on glass

Glass has no fixed color. It takes one from what lies under it, and a tint goes over that:

*Recording: Four glass tiles over a mountain photo: regular, clear, regular tinted orange and clear tinted orange.*

```dart
static const _glass = {
  'Glass.regular()': Glass.regular(),
  'Glass.clear()': Glass.clear(),
  'regular, systemOrange': Glass.regular(tint: GlassColors.systemOrange),
  'clear, systemOrange': Glass.clear(tint: GlassColors.systemOrange),
};
```

`Glass.regular` is the glass of bars, buttons and menus. `Glass.clear` lets nearly everything
through, for controls over photos and video, and needs content that reads by itself. Both take a
`tint`, which may be dynamic. Tint one thing on a page, the one people come for.

A fill on glass can go further and shift the glass under it instead of covering it, as a sheet's
rows do. That is vibrancy: `GlassVibrantFill` takes a color for opaque ground and a `GlassVibrancy`
for glass, and shows the one that fits where it is. [Content on glass](glass/content) explains it.

## The accent under an alert

*Recording: A packing list with a blue button in its bar and another at the bottom. An alert opens, every blue thing on the page turns gray, and closing the alert brings the blue back.*

```dart
import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const PackingList({super.key}) extends StatelessWidget {
  static const _things = [
    (CupertinoIcons.camera_fill, 'Camera', '2 batteries'),
    (CupertinoIcons.map_fill, 'Trail map', 'Folded'),
    (CupertinoIcons.umbrella_fill, 'Rain jacket', 'Red'),
    (CupertinoIcons.flame_fill, 'Stove', '1 can'),
  ];

  void _ask(BuildContext context) => unawaited(
    showGlassAlert(
      context: context,
      title: const Text('Clear the list?'),
      message: const Text('Four things go.'),
      actions: const [
        GlassAlertAction.cancel(child: Text('Keep')),
        GlassAlertAction.destructive(child: Text('Clear')),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Packing'),
      trailing: [
        GlassBarItem.prominent(
          label: const Text('Clear'),
          onPressed: () => _ask(context),
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              for (final (icon, title, detail) in _things)
                GlassListRow(
                  leading: Icon(icon),
                  title: Text(title),
                  detail: Text(detail),
                ),
            ],
          ),
          const SizedBox(height: 300),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: GlassButton.prominent(
              onPressed: () {},
              child: const Text('Add something'),
            ),
          ),
        ],
      ),
    ),
  );
}
```

While an alert, an action sheet or a popover is up, the accent of everything under it turns gray, so
the only color left is in the thing that asks. It switches when the presentation is halfway in and
back when it is halfway out.

The components do this through `GlassTheme.tintOf`. Use it for the accent in your own widgets and
they turn gray along with the rest. It needs a `GlassScope` above the navigator; without one nothing
dims.

```dart
class Star extends StatelessWidget {
  const Star({super.key});

  @override
  Widget build(BuildContext context) =>
      Icon(CupertinoIcons.star_fill, color: GlassTheme.tintOf(context));
}
```

`GlassTintAdjustment` pins it for one part, for a logo that must keep its color:

```dart
const GlassTintAdjustment(
  mode: GlassTintAdjustmentMode.normal,
  child: Logo(),
)
```

- `normal`: The tint as it is.
- `dimmed`: The tint dimmed to grey (`GlassTintAdjustment.dim`), as a window shows it under an alert, an action sheet or a popover.

`GlassTintAdjustment.of` tells you the mode, and `GlassTintAdjustment.dim` gives the gray of a
color: its luminance, at 80 percent of its alpha.

For a presentation of your own, put its content in a `GlassTintDimming` with its progress. Place it
inside the `GlassPresentationBoundary`, so the content itself keeps its accent:

```dart
GlassPresentationBoundary(
  level: GlassInterfaceLevel.elevated,
  child: GlassTintDimming(progress: animation, child: child),
)
```

## Colors of a text field

The caret, the round handles at the ends of a selection and the selection itself have colors of
their own: `GlassColors.caret`, `GlassColors.selectionHandle` and `GlassColors.selection`. They go
with the default blue. With another accent, `GlassTheme.caretColorOf`,
`GlassColors.selectionHandleFor` and `GlassColors.selectionFor` give the matching ones.

`GlassColors.dimmingOpacityOf` is how dark the black behind an alert or a sheet is: 20 percent in
light, 48 in dark.

## Reference

- GlassColors: The iOS system colors.
- GlassDynamicColor: A color with a value for every appearance: light or dark, standard or increased contrast, base or elevated.
- GlassTintAdjustment: Sets how the tint shows in `child`, whatever is presented over it.
- GlassTintAdjustmentMode: How the tint shows at a place.
- GlassTintDimming: The content `child` of a presentation that dims the tint of what was shown before it while its `progress`, 0 to 1, is past half its way in.
