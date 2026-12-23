---
title: Typography
words: TextTheme, font, font family, text style, dynamic type, san francisco
names: GlassDefaultTextStyle, GlassTextMeasure, GlassTextRole, GlassTextScale, GlassTextTheme, glassLabelTextOf
---

# Typography

Apple's thirteen text styles, each with its own size at every text size setting, drawn with the weights, optical sizes and tracking iOS gives its system font.

*Recording: A note with a caption, a large title and a line of body text over a slider with twelve stops. As a finger drags the slider to the largest size, the caption grows to more than three times its size and the title to less than twice.*

The slider is the text size setting. The caption grows from 12 to 43 points, the title only from 34 to 60.

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const TextSize({super.key}) extends StatefulWidget {
  @override
  State<TextSize> createState() => _TextSizeState();
}

class _TextSizeState() extends State<TextSize> {
  static const _body = GlassTextRole.body;

  var _setting = 3.0;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(
              _body.sizes[_setting.round()] / _body.size,
            ),
          ),
          child: const TrailNote(),
        ),
      ),
      GlassSlider(
        value: _setting,
        max: _body.sizes.length - 1,
        ticks: _body.sizes.length,
        onChanged: (setting) => setState(() => _setting = setting),
        semanticLabel: 'Text size',
      ),
    ],
  );
}

class const TrailNote({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Center(
    child: ListView(
      shrinkWrap: true,
      children: const [
        GlassDefaultTextStyle(
          role: GlassTextRole.caption1,
          child: Text('Stage 4'),
        ),
        GlassDefaultTextStyle(
          role: GlassTextRole.largeTitle,
          style: TextStyle(fontWeight: FontWeight.w700),
          child: Text('Passo Giau'),
        ),
        GlassDefaultTextStyle(
          role: GlassTextRole.body,
          child: Text('Water at the hut, none after it.'),
        ),
      ],
    ),
  );
}
```

A `GlassTextRole` says what a text is, a title or a caption, and iOS's own table says how large that
is for this reader. Flutter on iOS multiplies every size by one number. iOS itself has a curve for
each style: small text grows a lot and large text a little, so a page still fits at the largest
setting.

## Set a text

Put a `GlassDefaultTextStyle` over it:

```dart
const GlassDefaultTextStyle(
  role: GlassTextRole.headline,
  child: Text('Water at the hut'),
)
```

The components use these roles already: a list row's title is `body`, its subtitle `subheadline`, a
navigation bar's title `headline`. Under a `GlassScope` a plain `Text` has the size and the curve of
`body`.

Give what differs as `style`, on the `GlassDefaultTextStyle` itself:

```dart
GlassDefaultTextStyle(
  role: GlassTextRole.largeTitle,
  style: const TextStyle(fontWeight: FontWeight.w700),
  maxLines: 1,
  overflow: TextOverflow.ellipsis,
  child: Text(title),
)
```

**Give a weight to the style, not to the Text** With the system font on Apple platforms a `GlassDefaultTextStyle` sets the weight on the font's own
  axis, together with the size. A `fontWeight` on a `Text` below it doesn't reach that axis, so the
  text keeps the weight of its role. The color of a `Text` works as always.

## The roles

*Recording: The thirteen text styles, each written in its own size, with its size and line height in points beside it.*

Sizes and line heights at the default setting, in points. The recordings on this site are set in Inter.

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const Roles({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
    children: [
      for (final role in GlassTextRole.values)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: GlassDefaultTextStyle(
                  role: role,
                  maxLines: 1,
                  child: Text(role.name),
                ),
              ),
              GlassDefaultTextStyle(
                role: GlassTextRole.footnote,
                style: TextStyle(
                  color: GlassTheme.colorsOf(context).secondaryLabel,
                ),
                child: Text('${role.size.round()} / ${role.lineHeight}'),
              ),
            ],
          ),
        ),
    ],
  );
}
```

The two extra large titles are bold and `headline` is semibold. The rest are regular. The
sizes, weights and line heights are measured at every one of the twelve settings on iOS 27.2 and
agree with the table Apple publishes.

A role is also plain data. `GlassTextRole.size` and `GlassTextRole.lineHeight` are for the default
setting, `GlassTextRole.sizes` and `GlassTextRole.lineHeights` list all twelve, and
`GlassTextRole.sizeFor` and `GlassTextRole.lineHeightFor` give them at the reader's:

```dart
Widget build(BuildContext context) {
  final line = GlassTextRole.body.lineHeightFor(MediaQuery.textScalerOf(context));
  return SizedBox(height: 3 * line, child: child);
}
```

## Dynamic Type

A reader picks one of seven sizes, or one of five more under Accessibility. This is what they do to
each role, in points:

| Role | Smallest | Default | Largest | Largest under Accessibility |
| --- | --- | --- | --- | --- |
| `GlassTextRole.extraLargeTitle` | 33 | 36 | 42 | 52 |
| `GlassTextRole.extraLargeTitle2` | 25 | 28 | 34 | 44 |
| `GlassTextRole.largeTitle` | 31 | 34 | 40 | 60 |
| `GlassTextRole.title1` | 25 | 28 | 34 | 58 |
| `GlassTextRole.title2` | 19 | 22 | 28 | 56 |
| `GlassTextRole.title3` | 17 | 20 | 26 | 55 |
| `GlassTextRole.headline` | 14 | 17 | 23 | 53 |
| `GlassTextRole.body` | 14 | 17 | 23 | 53 |
| `GlassTextRole.callout` | 13 | 16 | 22 | 51 |
| `GlassTextRole.subheadline` | 12 | 15 | 21 | 49 |
| `GlassTextRole.footnote` | 12 | 13 | 19 | 44 |
| `GlassTextRole.caption1` | 11 | 12 | 18 | 43 |
| `GlassTextRole.caption2` | 11 | 11 | 17 | 40 |

The setting comes from the `TextScaler` of the `MediaQuery`, as everywhere in Flutter, and a role
reads its place on the curve off it. Between two settings, which Android has, the size lies between
two entries of the table.

Text of another size inside a role grows by that role's factor. A role inside another role starts
over from the setting, so nothing is scaled twice.

Where there's no room to grow, cap it. The components do: the title in a navigation bar and the text
of an alert stop at some setting, as iOS's do.

```dart
const GlassDefaultTextStyle(
  role: GlassTextRole.caption1,
  maxTextScale: 1.35,
  child: Text('Stage 4'),
)
```

The cap is on the setting, counted by how far body text has grown. It isn't on the caption's own
size. At a cap of 1.25 a `caption2` reaches about 1.39 times its size, since its curve is steeper.

## Measure what you draw

A layout that depends on whether a text fits needs the size it will be drawn at. `GlassTextScale`
holds the scale of one place, and resolves, measures and draws with it, so the three agree:

```dart
class Fitting extends StatelessWidget {
  const Fitting(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    const role = GlassTextRole.body;
    final scale = GlassTextScale.of(context, role: role, max: 1.5);
    final style = GlassTheme.textStyleOf(context, role);
    final measured = scale.measure(
      text,
      style,
      textDirection: Directionality.of(context),
      maxWidth: 200,
    );
    return scale.apply(
      Text(
        measured.lines > 2 ? 'See the note' : text,
        style: scale.resolve(style),
      ),
    );
  }
}
```

`GlassTextScale.measure` returns a `GlassTextMeasure`, the size and the number of lines.
`GlassTextScale.measureSpan` does the same for a span without widgets in it.
`GlassTextScale.isAccessibilitySize` is true on the five largest settings, where iOS stacks what
stood side by side. `GlassTextScale.fixed` is text that never grows, such as the count in a badge.

## What the system font needs

Text in San Francisco looks wrong in Flutter when only its size is right. iOS changes the font with
the size, and Flutter doesn't. On iOS and macOS `GlassTextScale.resolve` adds what is missing,
at the size the text is drawn:

- **Optical size.** The letters are cut for that size: open and sturdy when small, tighter and
  finer when large.
- **Tracking.** The space between letters goes with the size: 0 at 12 points, -0.43 at 17,
  -0.45 at 20, +0.38 at 28, and back to 0 from 80 up.
- **Weight.** The font's own values where they differ from Flutter's: 510 for medium, 590 for
  semibold, 860 for heavy and 1000 for black.
- **Bold Text.** Two steps heavier with that setting on: regular draws as semibold, semibold as
  heavy.

`GlassDefaultTextStyle` and every component go through it. A `letterSpacing` or `fontVariations` of
your own stays. A plain `Text` right under a `GlassScope` doesn't go through it: it draws as Flutter
draws it, and takes a weight or a size of its own.

On other platforms and in other fonts it leaves the style alone. Apple's font isn't there, and
another font has its own spacing.

## Your fonts

One font for everything is `GlassThemeData.fontFamily`. A `GlassTextTheme` changes one role at a
time, its font too:

```dart
const GlassThemeData(
  fontFamily: 'Inter',
  textTheme: GlassTextTheme(
    title1: TextStyle(fontFamily: 'Fraunces', fontWeight: FontWeight.w700),
    headline: TextStyle(fontWeight: FontWeight.w800),
  ),
  styles: [
    GlassNavigationBarStyle(
      largeTitleTextStyle: TextStyle(fontFamily: 'Fraunces'),
    ),
  ],
)
```

What you give is laid over the role, so it keeps the role's size and its curve. A size you give
counts at the default setting and grows on the same curve. The changes reach the components:
`headline` is the title of a navigation bar and the header of a list section. A component's own text
style, in its `style`, comes last and wins.

A few texts have a font of their own on iOS and no role: the large title of a navigation bar, the
labels of a segmented control and those in a tab bar. They take the `fontFamily`, but the text theme
leaves them. Change them in the component's style, as the large title above.

## Text a screen reader hears

A component that takes a widget for its label reads the text out of it, so `Text('Save')` needs no
second label. `glassLabelTextOf` is that function, for a component of your own:

```dart
class Chip extends StatelessWidget {
  const Chip({required this.label, this.semanticLabel, super.key});

  final Widget label;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel ?? glassLabelTextOf(label),
    excludeSemantics: true,
    child: label,
  );
}
```

It finds a `Text`, an `Icon` with a label or a `Semantics` through padding, rows and the like. It
doesn't look inside your own widgets, since they haven't been built yet, and returns null there.

## Reference

- `role`: `GlassTextRole`. The text style.
- `child`: `Widget`. The subtree the style applies to.
- `style`: `TextStyle?`. The site's own style, merged over the role's before it is resolved: the weight, size and color the text below takes.
- `maxTextScale`: `double?`. The largest factor the text size setting scales the role by, or null for none.
- `textAlign`: `TextAlign?`. How the text below aligns.
- `maxLines`: `int?`. The most lines the text below takes.
- `overflow`: `TextOverflow?`. How the text below ends where it overflows.

- GlassDefaultTextStyle: Merges a `GlassTextRole` into the default text style of `child`, scaled on that role's own Dynamic Type curve.
- GlassTextMeasure: The size of a text laid out at a `GlassTextScale` and the number of lines it takes (`GlassTextScale.measure`, `GlassTextScale.measureSpan`).
- GlassTextRole: Apple's Dynamic Type text styles, each on its own size curve.
- GlassTextScale: The text scale glass text draws at, and the one way glass widgets resolve, measure and scale text at it.
- GlassTextTheme: The app's overrides of the text styles, one per `GlassTextRole`; a null role keeps the system's.
- glassLabelTextOf: The text a screen reader would read for a label widget, or null when the widget holds none.
