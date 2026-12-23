---
title: Theme
words: ThemeData, dark mode, dark theme, light mode, accent color, primary color
names: GlassColorScheme, GlassResolvedColorScheme, GlassStyle, GlassTheme, GlassThemeData
---

# Theme

One value holds the accent, the text colors, the fonts and the look of every component, and an app moves from one theme to another on a spring.

*Recording: An order page in iOS's blue and green. A tap on the paintbrush turns it to a beet red accent, green switches and sliders, cream rows, a heavier title and a squarer button, and a second tap turns it back.*

```dart
Widget build(BuildContext context) => GlassScope(
  theme: _branded ? harvest : ios,
  child: BoxPage(onBrand: () => setState(() => _branded = !_branded)),
);
```

A `GlassThemeData` holds what differs from iOS. Every field is optional, and a theme with none of
them set is iOS as it is. The page above has no colors in it. Only the theme above it changes.

## Theme an app

Build the theme once, outside `build`, and give it to the `GlassScope` at the root:

`website/demos/lib/demos/guide_theme/brand.dart`

```dart
const _beet = GlassDynamicColor.withBrightness(
  color: Color(0xFFB4235A),
  darkColor: Color(0xFFFF6FA0),
);
const _leaf = GlassDynamicColor.withBrightness(
  color: Color(0xFF3F7D3A),
  darkColor: Color(0xFF8CCB6E),
);

final harvest = GlassThemeData(
  primaryColor: _beet,
  colorScheme: const GlassColorScheme(
    label: GlassDynamicColor.withBrightness(
      color: Color(0xFF3B1A28),
      darkColor: Color(0xFFFFEDE0),
    ),
  ),
  textTheme: const GlassTextTheme(
    headline: TextStyle(fontWeight: FontWeight.w800),
  ),
  styles: [
    GlassSwitch.styleFrom(activeTrackColor: _leaf),
    GlassSlider.styleFrom(activeTrackColor: _leaf),
    GlassButton.styleFrom(shape: const LiquidRoundedSuperellipse(radius: 14)),
    GlassListSection.styleFrom(
      backgroundColor: const GlassDynamicColor.withBrightness(
        color: Color(0xFFFFFBF2),
        darkColor: Color(0xFF38202A),
      ),
      iconColor: _leaf,
      titleTextStyle: const TextStyle(fontWeight: FontWeight.w600),
    ),
    const GlassNavigationBarStyle(
      largeTitleTextStyle: TextStyle(
        fontWeight: FontWeight.w900,
        letterSpacing: -1.5,
      ),
    ),
  ],
);
```

- `primaryColor`: `Color?`. The accent, UIKit's `tintColor`; `GlassColors.systemBlue` when null.
- `primaryContrastingColor`: `Color?`. The text and glyphs on a fill of `primaryColor` (Flutter: `CupertinoThemeData.primaryContrastingColor`, `ColorScheme.onPrimary`), such as a prominent button's label, the selected row of a tab sidebar, a prominent bar item, an alert's default action and a calendar's chosen day when it is today.
- `fontFamily`: `String?`. The font of every label, or null for the system font.
- `textTheme`: `GlassTextTheme?`. The app's text styles, one per `GlassTextRole`.
- `colorScheme`: `GlassColorScheme?`. The app's semantic colors.
- `styles`: `List<GlassStyle<Object>>`. The looks of the components, one per style type; of two with one type, the later wins.

`primaryColor` is the accent. It paints prominent buttons and bar items, slider fills, progress
bars, list icons, the selected tab and the chosen date, so an app that sets one thing sets this.
Plain bar items stay in the label color, as on iOS. The other fields say what text looks like and
what one kind of component looks like everywhere.

### Text on the accent

White text on yellow can't be read, so a component picks white or black by how light the fill under
it is. Every system accent but yellow takes white. With Increase Contrast on, black comes sooner,
and in the dark every system accent takes it. Set `primaryContrastingColor` when your brand has its
own answer for text on the accent.

### Styles

`styles` holds one style for each kind of component, found by its type: a `GlassSwitchStyle` for
every switch, a `GlassListStyle` for every list. Of two with the same type, the later one counts.
The [customization page](guide/customization) lists them all.

## Who wins

A component asks three places for each field and takes the first answer:

1. its own `style`, given to the widget;
2. the theme's style of that type;
3. iOS's default.

It asks field by field. A switch that sets only its thumb still gets its track from the theme:

```dart
GlassTheme(
  data: GlassThemeData(
    styles: [GlassSwitch.styleFrom(activeTrackColor: brand)],
  ),
  child: GlassSwitch(
    value: true,
    onChanged: (_) {},
    semanticLabel: 'Pump',
    style: GlassSwitch.styleFrom(thumbColor: const Color(0xFFFFF3D6)),
  ),
)
```

A field that depends on the state is asked state by state. This style colors a pressed button and
says nothing about the others, so those fall through to the theme and then to iOS:

```dart
const GlassButtonStyle(
  backgroundColor: WidgetStateMapper({
    WidgetState.pressed: GlassColors.systemOrange,
  }),
)
```

Text styles merge attribute by attribute, so a weight keeps the size and the font below it. A style
inside a style, such as the `itemStyle` of a bar, merges the same way.

## Theme one part

`GlassTheme` changes the theme for what lies under it. It adds to the theme above rather than
replacing it: what it leaves null stays. Flutter's `CupertinoTheme` replaces.

*Recording: Two cards with a slider and a button, the left one blue and the right one orange. A finger drags the orange slider down and up.*

```dart
Widget build(BuildContext context) => Row(
  mainAxisSize: MainAxisSize.min,
  spacing: 20,
  children: [
    const RoomCard('Nursery', light: 0.4),
    GlassTheme(
      data: GlassThemeData(
        primaryColor: GlassColors.systemOrange,
        styles: [
          GlassSlider.styleFrom(inactiveTrackColor: const Color(0x33FF8D28)),
        ],
      ),
      child: const RoomCard('Sauna', light: 0.8),
    ),
  ],
);
```

A sheet, an alert or a popover shown from the orange card is orange too. It takes the nested theme
of the place it was shown from, even though it is drawn far above it.

`GlassTheme` applies a change at once. To animate one, change the theme of the `GlassScope`.

## Change it while the app runs

Give the `GlassScope` another theme and everything moves to it on `themeSpring`. Colors, corners,
sizes and text styles pass through what lies between. Some things have no middle. The theme's
`fontFamily` changes at the start of the move, and these jump halfway through it:

- a builder;
- a field only one of the two themes sets;
- a style only one of them has.

The last two are easy to run into. A theme that says "orange" and one that says nothing have no two
colors to go between, so the accent cuts. Name iOS's own value in the plain theme and it moves. The
recording above does that:

```dart
const plain = GlassThemeData(primaryColor: GlassColors.systemBlue);
const warm = GlassThemeData(primaryColor: GlassColors.systemOrange);
```

A widget rebuilds only while something it reads is moving, so a new accent doesn't rebuild the text.
Under Reduce Motion the new theme is there in the next frame.

## Dark mode

There is no dark theme. A color that differs in the dark carries both values, as a
`GlassDynamicColor`, and resolves itself where it's drawn:

```dart
const beet = GlassDynamicColor.withBrightness(
  color: Color(0xFFB4235A),
  darkColor: Color(0xFFFF6FA0),
);
```

A plain `Color` stays the same in both. Whether it is dark comes from the system, and an app can
override it for itself or for one part:

```dart
GlassScope(
  theme: harvest,
  traits: const GlassTraitsOverrideData(brightness: Brightness.dark),
  child: app,
)
```

A single part takes a `GlassTraitsOverride`. A bar over a photo has a `brightness` of its own in its
style. See [Colors](guide/colors) for the values and [Traits](guide/traits) for the rest of what
the system decides.

## Read it in your own widgets

Your widgets can follow the theme too. Each of these gives one part and rebuilds the widget only
when that part changes:

| Call | Gives you |
| --- | --- |
| `GlassTheme.tintOf` | The accent as it should be painted here: resolved, and gray under an alert |
| `GlassTheme.colorsOf` | The four label colors, resolved |
| `GlassTheme.contentColorOf` | A function from a fill to the text color that reads on it |
| `GlassTheme.textStyleOf` | The style of a text role, at the default text size |
| `GlassTheme.caretColorOf` | The caret of a text field |
| `GlassTheme.primaryColorOf`, `GlassTheme.primaryContrastingColorOf` | What a theme set, or null |
| `GlassTheme.fontFamilyOf`, `GlassTheme.colorSchemeOf` | What a theme set, or null |
| `GlassTheme.styleOf` | The theme's style of one type, or null |
| `GlassTheme.of`, `GlassTheme.maybeOf` | The whole theme. The widget rebuilds when any of it changes |

A chip in the accent, with text that reads on it:

```dart
class NewChip extends StatelessWidget {
  const NewChip({super.key});

  @override
  Widget build(BuildContext context) {
    final fill = GlassTheme.tintOf(context);
    return ColoredBox(
      color: fill,
      child: Text(
        'New',
        style: TextStyle(color: GlassTheme.contentColorOf(context)(fill)),
      ),
    );
  }
}
```

## A style of your own

A theme can hold styles the library has never heard of. Extend `GlassStyle` with two methods:
`merge` fills in what this style leaves null, and `lerp` gives the style between two. Then your
component is themed, nested and animated like the others.

```dart
import 'dart:ui' show lerpDouble;

@immutable
class TagStyle extends GlassStyle<TagStyle> {
  const TagStyle({this.color, this.radius});

  final Color? color;
  final double? radius;

  @override
  TagStyle merge(TagStyle? other) => TagStyle(
    color: color ?? other?.color,
    radius: radius ?? other?.radius,
  );

  @override
  TagStyle lerp(TagStyle? other, double t) {
    if (other == null || this == other) return this;
    return TagStyle(
      color: GlassDynamicColor.lerp(color, other.color, t),
      radius: GlassStyle.lerpNullable(lerpDouble)(radius, other.radius, t),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is TagStyle && other.color == color && other.radius == radius;

  @override
  int get hashCode => Object.hash(color, radius);
}

class Tag extends StatelessWidget {
  const Tag(this.name, {this.style, super.key});

  final String name;
  final TagStyle? style;

  static const _defaults = TagStyle(color: GlassColors.systemFill, radius: 8);

  @override
  Widget build(BuildContext context) {
    final look = GlassTheme.resolveStyle(context, style, _defaults);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: GlassDynamicColor.resolve(look.color!, context),
        borderRadius: BorderRadius.circular(look.radius!),
      ),
      child: Text(name),
    );
  }
}
```

`GlassTheme.resolveStyle` is the three-place lookup from above. `GlassTheme.givenStyle` leaves the
defaults out, for a component that wants to know whether anybody set a field.

The helpers on `GlassStyle` do the parts that are easy to get wrong: `GlassStyle.mergeStates` and
`GlassStyle.mergeTextStyles` for a `merge`, `GlassStyle.lerpStyle`, `GlassStyle.lerpShape` and
`GlassStyle.lerpNullable` for a `lerp`, and `GlassStyle.allOrNull` and
`GlassStyle.enabledOrDisabled` for a `styleFrom` that takes plain values.

**Equality matters** The scope compares styles to decide who rebuilds. Without `==` and `hashCode`, or with a builder
  created in `build`, every rebuild of the app looks like a new theme. A static method given as the
  builder is always equal to itself.

## Reference

- `data`: `GlassThemeData`. The theme.
- `child`: `Widget`. The subtree the theme applies to.

### Label colors

`GlassThemeData.colorScheme` takes a `GlassColorScheme`, four colors of text and glyphs. Fills,
backgrounds and separators belong to the components, so you change those in a style.
`GlassTheme.colorsOf` gives them back resolved, as a `GlassResolvedColorScheme`.

- `label`: `Color?`. Primary text, in place of `GlassColors.label`.
- `secondaryLabel`: `Color?`. Secondary text, in place of `GlassColors.secondaryLabel`.
- `tertiaryLabel`: `Color?`. Tertiary text and disabled labels, in place of `GlassColors.tertiaryLabel`.
- `quaternaryLabel`: `Color?`. Quaternary text, in place of `GlassColors.quaternaryLabel`.

- GlassColorScheme: The app's overrides of the iOS semantic colors.
- GlassResolvedColorScheme: The text colors at a place: a `GlassColorScheme` over the native colors, every one set and resolved for the traits there.
- GlassStyle: The look of one component, kept in a `GlassThemeData` under its type `T`.
- GlassTheme: Sets the look of the glass widgets below it.
- GlassThemeData: The look of the glass widgets below a `GlassTheme`.
