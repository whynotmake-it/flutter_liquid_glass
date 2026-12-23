---
title: Arrangements and panes
names: GlassArrangement, GlassPane
---

# Arrangements and panes

Lays two children side by side, stacked, one alone or one over the other, by the size of the window, and gives each the safe area of its own part.

*Recording: A music player in a window 1000 points wide: the cover with glass playback controls takes the left 60 percent, the list of coming songs the rest.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/arrangement/_player.dart';

class const PlayerScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final wide = GlassEnvironment.of(context).isRegularWidth;
    return GlassArrangement(
      layout: GlassArrangementLayout.split(
        axes: {if (wide) Axis.horizontal else Axis.vertical},
        primary: const GlassSplitProperties(
          width: GlassDimensionRange(
            minimum: GlassDimension.absolute(320),
            preferred: GlassDimension.fractional(0.6),
          ),
          height: GlassDimensionRange(
            preferred: GlassDimension.fractional(0.42),
          ),
        ),
      ),
      primary: const NowPlaying(),
      secondary: const UpNext(),
    );
  }
}
```

`NowPlaying` and `UpNext` are in a file beside this one.

## Use it

`GlassArrangement` is for two parts of one screen: a video and its comments, a cover and its queue, a
canvas and its inspector. It places a `primary` and a `secondary` child and gives each a safe area
that fits where it stands. It draws nothing: no divider, no background, no glass.

Reach for a [split view](widgets/split-view) when the narrow window should turn into a stack of
pages with a back button, or when a hand should move the line.

`layout` is a `GlassArrangementLayout`. The default splits the room in equal halves in a regular
window and shows only the primary in a compact one. Regular and compact are the window's [size
class](guide/environment) across: tablet and desktop windows are regular from 668 points, a phone
only in a wide landscape.

The types that size a split, such as `GlassSplitProperties`, live in a library of their own:

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
```

## Side by side, or stacked

The same player on a phone:

*Recording: The player on a phone: the cover on top, the list of songs under it.*

A split follows the window's horizontal size class, and `axes` says along which axes it may split:

| `axes` | Regular window | Compact window |
| --- | --- | --- |
| `Axis.horizontal`, the default | side by side, primary leading | one child alone |
| `Axis.vertical` | the primary alone | stacked, primary on top |

Give both and it behaves as the horizontal one alone. So for side by side in one and stacked in the
other, choose the axis from `GlassEnvironment.isRegularWidth`, as the player does.

**It is the window that counts** An arrangement in a narrow part of a wide window still splits. Wrap it in a
  `GlassEnvironmentOverride` with a compact size class where it should follow its own width. The
  columns of a [split view](widgets/split-view) already give their content the class of their width.

### Which child stays alone

In a split along the horizontal axis, the child with the higher `layoutPriority` does, and the primary
on a tie. A vertical one always keeps the primary. The hidden child keeps its state, is laid out at
zero size, paints nothing, takes no touch and is skipped by screen readers.

```dart
const GlassArrangementLayout.split(
  secondary: GlassSplitProperties(layoutPriority: 1),
)
```

A child can ask what became of it. `GlassArrangement.maybeStateOf` gives its `GlassArrangementState`,
and rebuilds the child only when that changes. A player can stop drawing its animated cover while
nobody sees it:

```dart
Builder(
  builder: (context) {
    final shown = GlassArrangement.maybeStateOf(context)?.shown ?? true;
    return TickerMode(enabled: shown, child: const Player());
  },
)
```

- `placement`: `GlassArrangementPlacement`. Which of the two children it is.
- `shown`: `bool`. Whether the child shows: false for the child a collapsed split hides.
- `onTop`: `bool`. Whether the child is drawn over the other: an overlay's primary.

## Set the widths

`GlassSplitProperties` holds a `width` for side by side and a `height` for stacked, each a
`GlassDimensionRange` with a minimum, a preferred length and a maximum. Set it on one child and the
other takes the rest. If both have one, the primary's counts. A range without a preferred length
starts from half.

*Recording: A photo editor with an inspector 340 points wide at the right. A finger drags the warmth slider and the photo warms.*

```dart
@override
Widget build(BuildContext context) => GlassArrangement(
  layout: const GlassArrangementLayout.split(
    secondary: GlassSplitProperties(
      width: GlassDimensionRange(preferred: GlassDimension.absolute(340)),
    ),
  ),
  primary: Canvas(_warmth),
  secondary: Navigator(
    onGenerateRoute: (settings) =>
        GlassPageRoute<void>(builder: (context) => Inspector(_warmth)),
  ),
);
```

A length is a `GlassDimension`:

- `GlassDimension.fractional` is a share of the arrangement, 0.6 for 60 percent.
- `GlassDimension.absolute` is in points.
- `GlassDimension.intrinsic` is the child's own width or height. A list or anything else that scrolls
  has none, and asking for it fails an assertion.
- `GlassDimension.automatic` leaves it to the arrangement: equal halves.

The preferred length is held under the maximum first and over the minimum last, so the minimum wins
where they disagree.

- `width`: `GlassDimensionRange`. The child's width where the children stand side by side.
- `height`: `GlassDimensionRange`. The child's height where the children stack.
- `layoutPriority`: `double`. Which child stays where a split that lays its children side by side has a compact width and shows only one: the secondary if its priority is the higher, else the primary.

### Give a child a bar

The pages of a navigator share one bar, as wide as the navigator, and it shows the buttons of one
`GlassNavigationBar` for each page. In a child of an arrangement those buttons therefore go to the ends
of the whole screen, away from their title. Put a `Navigator` around the child and the bar stands over
that part alone, as in the inspector above. A [split view](widgets/split-view) gives both its
columns bars of their own.

## One over the other

`GlassArrangementLayout.overlay` gives both children the whole room, the primary on top. Touches the
primary does not take go through to the secondary.

*Recording: A glass card with the way to a cove lies over a full size photo of the coast.*

```dart
Widget build(BuildContext context) => const GlassArrangement(
  layout: GlassArrangementLayout.overlay(),
  primary: CoveCard(),
  secondary: CovePhoto(),
);
```

A new `layout` takes effect in the frame you set it, without an animation, as iOS does it. Both
children keep their state.

## Panes: a safe area for each part

Split a screen with a plain `Row` and each half still thinks it reaches both sides of the window. A
list in the left half pads its right side for a notch that is at the far end of the screen.

`GlassPane` tells a part which sides it reaches. In the picture the orange is what each half pads:

*Recording: Two rows of two boxes. In a plain Row each box pads both its sides. In GlassPanes only the outer sides are padded and the boxes meet in the middle.*

```dart
child: Row(
  spacing: 2,
  children: [
    Expanded(
      child: GlassPane(right: false, child: Inset('In a GlassPane')),
    ),
    Expanded(
      child: GlassPane(left: false, child: Inset('In a GlassPane')),
    ),
  ],
),
```

The children of a `GlassArrangement` are panes already. Use the widget where you place the parts
yourself. A pane places nothing; it corrects what its child reads:

- the safe area of `MediaQuery`,
- the keyboard, which a pane above the bottom edge does not see,
- the window buttons of an iPad window and the bar column of an iPhone Duo,
- where its bars start.

It doesn't change `MediaQuery.sizeOf`, which gives the size of the window in the children of an
arrangement too. Ask a `LayoutBuilder` for the size of the part.

`covered` is what lies over a side of the pane, such as a sidebar you draw over it. The child's safe
area is at least that wide there.

With a frame at hand, `GlassPane.frame` works the sides out from it. `within` is the size of the box
the frame lies in. This pane also writes the frame's size into the child's `MediaQuery`, and the
display features, such as a fold, in the child's own coordinates:

```dart
Positioned.fromRect(
  rect: frame,
  child: GlassPane.frame(frame, within: window, child: detail),
)
```

- `child`: `Widget`. The part of the window the pane holds.
- `left`: `bool`, by default `true`. Whether the pane reaches the left side of the box around it.
- `top`: `bool`, by default `true`. Whether the pane reaches the top of the box around it.
- `right`: `bool`, by default `true`. Whether the pane reaches the right side of the box around it.
- `bottom`: `bool`, by default `true`. Whether the pane reaches the bottom of the box around it.
- `covered`: `EdgeInsetsGeometry`, by default `EdgeInsets.zero`. How far in from the pane's sides something covers it, such as a sidebar over its leading side: its child's safe area takes at least that much there, and the rows of its bars start past it.

## Place children by the same law

`resolveGlassArrangement` is the rule without the widget. It takes a layout and a size and returns
`GlassArrangementFrames`, for a render object of your own or a test:

```dart
final frames = resolveGlassArrangement(
  const GlassArrangementLayout.split(
    primary: GlassSplitProperties(
      width: GlassDimensionRange(preferred: GlassDimension.fractional(0.4)),
    ),
  ),
  size: const Size(1000, 680),
  regularWidth: true,
);
expect(frames.primary, const Rect.fromLTWH(0, 0, 400, 680));
```

`primary` or `secondary` is null for a child the layout hides, and `primaryOnTop` is true in an
overlay. Pass `textDirection` to put the primary on the right in a right-to-left language, as the
widget does by itself, and `intrinsic` to answer for `GlassDimension.intrinsic`, which is 0 without it.

## Reference

- `primary`: `Widget`. The child that leads, on top in an overlay.
- `secondary`: `Widget`. The other child.
- `layout`: `GlassArrangementLayout`, by default `const GlassArrangementLayout.split()`. How the children are placed.

- `primary`: The child that leads, on top in an overlay, and survives a collapse unless the secondary has the higher layout priority.
- `secondary`: The other child.

- GlassArrangement: Two children laid out by an arrangement: side by side, stacked, one alone, or one over the other.
- GlassPane: A part of the window that its child lays out in as in a window of its own: what the window takes at an edge the pane reaches stays its child's, and an edge it does not reach takes nothing of it.
