---
title: Bars, islands and pages
names: ColumnFold, ColumnFoldStep, ColumnForm, GlassArrangementFrames, GlassArrangementLayout, GlassArrangementPlacement, GlassArrangementState, GlassBarButtonKind, GlassBarButtonSpec, GlassBarCapsuleLayout, GlassBarCapsuleSpec, GlassBarItemId, GlassBarItemLayout, GlassBarSegment, GlassBarTitleKind, GlassContainerVariant, GlassDimension, GlassDimensionRange, GlassIslandAppearance, GlassIslandCut, GlassIslandLaw, GlassIslandLeaveMotion, GlassIslandMatches, GlassIslandMaterializes, GlassIslandMomentum, GlassIslandMotion, GlassIslandPlan, GlassIslandStays, GlassIslandTransition, GlassNavigationBarOverflow, GlassOverlayArrangement, GlassPartnerMotionStyle, GlassSplitArrangement, GlassSplitProperties, GlassTabBarMetrics, GlassToolbarOverflow, LargeTitleSnap, NavigationPopMotion, PageFadeOpacity, PageMotion, PageSlideMotion, PartPresence, ScrollAway, SearchMotion, SearchTabGeometry, SearchTabMotion, SplitViewMotion, StackedSearchMotion, TabBarButtonSpan, TabBarGroupGeometry, TabBarGroupSpan, TabBarHidingMotion, TabBarHost, TabBarLayout, TabBarMinimizeMotion, TabCircleMotion, TabSidebarMotion, ZoomPageMotion, ZoomPlacement, glassBarTitleMinWidth, glassBarTitleShows, layoutGlassBar, overflowGlassNavigationBar, overflowGlassToolbar, resolveGlassArrangement, searchTabLayout, tabBarGroupGeometry
---

# Bars, islands and pages

The laws of what stands around the content: which buttons of a bar stay, how a tab bar gives way to a scroll, how glass islands grow out of each other and how a page is thrown back.

*Recording: A list scrolls under a blue glass button that says Compose. The button shrinks a little as the scroll begins, then draws in to a round pencil. Back at the top of the list it opens again. A plot shows the morph against the progress of the scroll.*

```dart
import 'dart:ui' show lerpDouble;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';

class const ScrollsAway({
  required final TabBarMinimizeMotion motion,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  bool _scrolled(ScrollNotification scroll) {
    motion.advance(motion.clock.now);
    final away = motion.scrollAway;
    switch (scroll) {
      case ScrollStartNotification(:final metrics, dragDetails: _?):
        away
          ..last = metrics.pixels
          ..beginDrag();
      case ScrollUpdateNotification(:final metrics, :final dragDetails):
        if (dragDetails == null) away.endDrag(decelerates: true);
        away.scroll(
          metrics.pixels,
          min: metrics.minScrollExtent,
          max: metrics.maxScrollExtent,
          tracking: dragDetails != null,
        );
      case ScrollEndNotification():
        away.endDeceleration();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: motion,
    child: NotificationListener(onNotification: _scrolled, child: child),
  );
}

class const ComposeButton(
  final TabBarMinimizeMotion motion, {
  final VoidCallback? onPressed,
  super.key,
}) extends StatefulWidget {
  static const size = Size(150, 52);

  @override
  State<ComposeButton> createState() => _ComposeButtonState();
}

class _ComposeButtonState() extends State<ComposeButton> {
  late final _glass = widget.motion.select((motion) {
    final Size(:width, :height) = ComposeButton.size;
    return GlassFrame(
      rect: Rect.fromLTRB(
        lerpDouble(0, width - height, motion.morph)!,
        0,
        width,
        height,
      ),
      scaleX: motion.hint,
      scaleY: motion.hint,
      tint: const Color(0xFF0A84FF),
    );
  });
  late final _label = widget.motion.select(
    (motion) => (1 - 2 * motion.morph).clamp(0.0, 1.0),
  );

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: widget.onPressed,
    child: SizedBox.fromSize(
      size: ComposeButton.size,
      child: Stack(
        children: [
          Positioned.fill(
            child: GlassSurface.live(
              frame: _glass,
              child: const SizedBox.expand(),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: MotionTransition(
                  opacity: _label,
                  child: const Padding(
                    padding: EdgeInsets.only(left: 20),
                    child: Text('Compose', maxLines: 1),
                  ),
                ),
              ),
              const SizedBox.square(
                dimension: 52,
                child: Icon(CupertinoIcons.square_pencil, size: 24),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class const ComposeDemo({super.key}) extends StatefulWidget {
  @override
  State<ComposeDemo> createState() => _ComposeDemoState();
}

class _ComposeDemoState() extends State<ComposeDemo> {
  final _motion = TabBarMinimizeMotion();

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.dunes,
    plot: LawPlot(
      law: _motion,
      seconds: 1.5,
      lines: [
        Line('Morph', GlassColors.systemBlue, () => _motion.morph),
        Line('Scrolled', GlassColors.systemOrange, () {
          return _motion.scrollAway.progress;
        }),
      ],
    ),
    child: Stack(
      children: [
        ScrollsAway(
          motion: _motion,
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
            itemCount: 24,
            itemBuilder: (context, index) => _Letter(index),
          ),
        ),
        Positioned(right: 16, bottom: 16, child: ComposeButton(_motion)),
      ],
    ),
  );
}

class const _Letter(final int index) extends StatelessWidget {
  static const _letters = [
    ('Ada', 'The boat is ready for Saturday'),
    ('Kofi', 'Photos from the ridge'),
    ('Mina', 'Dinner moved to eight'),
    ('Jonas', 'Your ticket for the night train'),
    ('Lena', 'Can you water the ferns?'),
  ];

  @override
  Widget build(BuildContext context) {
    final (name, subject) = _letters[index % _letters.length];
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: GlassColors.systemBackground
              .resolveFrom(context)
              .withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(subject, maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }
}
```

`LawStage`, `LawPlot` and `Line` are in a file beside this one.

`Photo` is this site's set of pictures. Put an image of yours in its place.

A law is the movement of one bar or page as a class, without the widget. The library's own run on these laws:
[`GlassTabBar`](widgets/tab-bar), [`GlassNavigationBar`](widgets/navigation-bar) and the rest have them already.
Come here when you draw a bar of your own, or want one piece of their behavior on something else, like the button
above.

Half of the page is motion and half is layout: functions that take sizes and return rects, with no widget
and no clock. [The laws of iOS motion](motion/laws) shows how to host the ones that move.

## Give way to a scroll

The button above gets out of the way as an iPhone's tab bar does. `TabBarMinimizeMotion` has two parts.

`ScrollAway` listens to the scroll. It counts only the scrolls you report to it, and its `progress` runs from 0 to
1 over 64 points. At 1 the bar minimizes. A scroll that stops short goes back to 0, and one that glides to the top
by itself opens the bar again. Turning around in the middle of the page does not. Content that can scroll by less
than 96 points never minimizes anything.

Tell it about the scroll with the notifications Flutter already sends, and bring the motion to the present first.
A scroll your code started only moves `last`, so that a jump does not count as a person's scroll:

`website/demos/lib/demos/laws/compose.dart`

```dart
bool _scrolled(ScrollNotification scroll) {
  motion.advance(motion.clock.now);
  final away = motion.scrollAway;
  switch (scroll) {
    case ScrollStartNotification(:final metrics, dragDetails: _?):
      away
        ..last = metrics.pixels
        ..beginDrag();
    case ScrollUpdateNotification(:final metrics, :final dragDetails):
      if (dragDetails == null) away.endDrag(decelerates: true);
      away.scroll(
        metrics.pixels,
        min: metrics.minScrollExtent,
        max: metrics.maxScrollExtent,
        tracking: dragDetails != null,
      );
    case ScrollEndNotification():
      away.endDeceleration();
  }
  return false;
}
```

`TabBarMinimizeMotion` answers with numbers. `hint` is the scale of the whole bar while a scroll makes up its
mind, down to 0.95. `morph` then runs from 0 to 1 on a spring of 0.3 seconds that swings past a little, and you
draw what lies between your two shapes:

`website/demos/lib/demos/laws/compose.dart`

```dart
late final _glass = widget.motion.select((motion) {
  final Size(:width, :height) = ComposeButton.size;
  return GlassFrame(
    rect: Rect.fromLTRB(
      lerpDouble(0, width - height, motion.morph)!,
      0,
      width,
      height,
    ),
    scaleX: motion.hint,
    scaleY: motion.hint,
    tint: const Color(0xFF0A84FF),
  );
});
```

`setMinimized` opens or closes it from code. `accessoryX` and `accessoryY` carry something that rides along, one
axis after the other. `pressDown`, `pressMove` and `pressUp` are for a finger on the small circle: it opens the bar
as it lifts, or once it has moved 4 points. What starts it all is a `GlassTabBarMinimizeBehavior`:

- `automatic`: The platform's default for the context.
- `never`: The bar never minimizes.
- `onScrollDown`: The bar minimizes when the content scrolls down.
- `onScrollUp`: The bar minimizes when the content scrolls up, mirroring `onScrollDown`; for content aligned to the bottom (a chat).

`TabBarHidingMotion.hide` is the other way for a bar to go: it fades in place, by a `MotionValue` you own that it
sends on a spring of 0.3 seconds. `TabCircleMotion` brings in a circle beside a bar. You say how far `away` it
starts, half its width on iOS, and read `shown` and `slide`.

## Turn one shape into another

*Recording: A glass bar of four tools becomes a tall panel with their names: it narrows first and grows down a moment later. A tap turns it back in the other order. The plot shows the two axes start one after the other.*

```dart
import 'dart:ui' show lerpDouble;

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';

class const ToolPanel(final TabSidebarMotion motion, {super.key})
    extends StatefulWidget {
  @override
  State<ToolPanel> createState() => _ToolPanelState();
}

class _ToolPanelState() extends State<ToolPanel> {
  static const _tools = [
    (CupertinoIcons.crop, 'Crop'),
    (CupertinoIcons.sun_max, 'Light'),
    (CupertinoIcons.drop, 'Color'),
    (CupertinoIcons.wand_stars, 'Fix'),
  ];

  var _open = false;

  late final _glass = widget.motion.select((motion) {
    final across = motion.across.valueAt(motion.now);
    final down = motion.down.valueAt(motion.now);
    return GlassFrame(
      shape: const LiquidRoundedSuperellipse(radius: 24),
      rect: Rect.fromLTWH(
        0,
        0,
        lerpDouble(212, 132, across)!,
        lerpDouble(48, 204, down)!,
      ),
    );
  });
  late final _places = [
    for (var i = 0; i < _tools.length; i++)
      widget.motion.select(
        (motion) => Offset(
          lerpDouble(i * 48.0 + 10, 12, motion.across.valueAt(motion.now))!,
          lerpDouble(0, i * 48.0 + 6, motion.down.valueAt(motion.now))!,
        ),
      ),
  ];
  late final _names = widget.motion.select(
    (motion) => motion.down.valueAt(motion.now).clamp(0.0, 1.0),
  );

  void _toggle() {
    _open = !_open;
    widget.motion.morph(widget.motion.clock.now, toSidebar: _open);
  }

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: widget.motion,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      child: SizedBox(
        width: 212,
        height: 212,
        child: Stack(
          children: [
            Positioned.fill(
              child: GlassSurface.live(
                frame: _glass,
                child: const SizedBox.expand(),
              ),
            ),
            for (final (i, (icon, name)) in _tools.indexed)
              MotionTransition(
                offset: _places[i],
                child: SizedBox(
                  height: 48,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 10,
                    children: [
                      SizedBox(width: 44, child: Icon(icon, size: 22)),
                      MotionTransition(opacity: _names, child: Text(name)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class const SidebarDemo({super.key}) extends StatefulWidget {
  @override
  State<SidebarDemo> createState() => _SidebarDemoState();
}

class _SidebarDemoState() extends State<SidebarDemo> {
  final _motion = TabSidebarMotion(side: 132);

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.alpine,
    plot: LawPlot(
      law: _motion,
      seconds: 1,
      lines: [
        Line('Across', GlassColors.systemBlue, () {
          return _motion.across.valueAt(_motion.now);
        }),
        Line('Down', GlassColors.systemOrange, () {
          return _motion.down.valueAt(_motion.now);
        }),
      ],
    ),
    child: ToolPanel(_motion),
  );
}
```

`LawStage`, `LawPlot` and `Line` are in a file beside this one.

`Photo` is this site's set of pictures. Put an image of yours in its place.

`TabSidebarMotion` runs the two axes of a rect apart, which is how an iPad turns its bar into a sidebar.
`across` starts at once on a spring of 0.2 seconds, `down` follows 0.105 seconds later on 0.4. On the way back the
height goes first, and the width 0.13 seconds after it. `morph` starts either way, and both are `MotionValue`s
from 0 for the bar to 1 for the sidebar. Two axes that start apart read as one body that pours into its new place;
started together they would only scale.

Its `side` is the width of the sidebar, which `fold` changes as the sidebar becomes a rail. That spring is the
library's own.

`SplitViewMotion` holds the two values of a split view, `reveal` for a column that slides in and `share` for one
that changes its width. Both run on springs of the library's own too.

`ColumnFold` is the hand that drags the edge between columns. Give it a `ColumnForm` for each width a column may
rest at, narrowest first:

```dart
final fold = ColumnFold(
  const [ColumnForm(width: 72), ColumnForm(width: 320, min: 260, max: 400)],
  form: 1,
  width: 320,
  position: start.dx,
);

void drag(Offset hand) {
  final folded = fold.update(hand.dx);
  if (folded) MotionHaptic.selection.play(context);
  setState(() => width = fold.width);
}
```

The column follows the hand between 260 and 400, sticks at 260, and folds to 72 once the hand is 50 points past
it. The 50 is the library's choice. `ColumnFold.step` does the same for an arrow key and returns a `ColumnFoldStep`.

## Fit a row of buttons

`layoutGlassBar` places the buttons of a bar in capsules. Describe each with a `GlassBarButtonSpec`, group them
into a `GlassBarCapsuleSpec`, and you get a `GlassBarCapsuleLayout` for each capsule with a `GlassBarItemLayout`
for each button in it:

```dart
const crop = GlassBarButtonSpec('crop', 24, GlassBarButtonKind.icon);
const light = GlassBarButtonSpec('light', 24, GlassBarButtonKind.icon);
const save = GlassBarButtonSpec('save', 36, GlassBarButtonKind.label);

final capsules = layoutGlassBar(
  leading: const [GlassBarCapsuleSpec([crop, light])],
  trailing: const [GlassBarCapsuleSpec([save])],
  width: 402,
  top: 8,
  leadingInset: 16,
  trailingInset: 16,
  metrics: GlassBarMetrics.toolbar,
);
```

The number is the width of the content; the `GlassBarButtonKind` decides the padding around it. The rects are in the
bar's own coordinates: stand a [`GlassIsland`](glass/containers) at each capsule's `rect` and a button at each
item's. Pass `textDirection` for a right-to-left bar, and `center` for the runs of buttons between the two ends.

Capsules stand 12 points apart. A capsule that is `flexible` holds one button and takes the room the others leave.
The `segment` of a capsule tells which run it came from, by its `GlassBarSegment`. An id has to be unique in the
bar, so give a second button with the same one a `GlassBarItemId`.

Nothing here checks that the buttons fit. Ask that first:

- `overflowGlassNavigationBar` puts trailing buttons into a menu first, then all the leading ones at once, and
  returns a `GlassNavigationBarOverflow`.
- `overflowGlassToolbar` starts with the center, then the trailing end, then the leading one, and returns a
  `GlassToolbarOverflow`.

Both take `more`, the button that opens the menu, and priorities, one number for each button: the highest leaves
last. What they return is ready to lay out, with `more` in its place, and `overflowed` lists the ids for your menu.
A trailing side of a single button never goes into it. In a navigation bar the title gives way too, at a point that
depends on its kind:

| `GlassBarTitleKind` | When it gives way |
| --- | --- |
| `GlassBarTitleKind.text` | Before any button goes into the menu |
| `GlassBarTitleKind.menu` | Once the trailing buttons are in the menu, before the leading ones |
| `GlassBarTitleKind.item` | After the leading ones, and it only narrows |

`glassBarTitleShows` answers for a plain title: it truncates down to `glassBarTitleMinWidth`, 75 points, and then
disappears.

### Tab bars

`TabBarLayout.of` sizes a floating tab bar from the width of each tab's content, and gives a `TabBarButtonSpan` for
each tab. On a phone, up to three tabs make a bar as wide as they need, and four or more take all the width that is
`available`. The wide bar is as wide as its tabs, however many. A circle or an accessory beside the tabs changes that, so
name it with a `TabBarHost`.

| `GlassTabBarMetrics` | `compact` | `wide` |
| --- | --- | --- |
| Used by | A phone upright, a narrow window | A phone on its side, a wide window |
| Height | 62 | 44 |
| From the bottom | 21 | 20 |
| From the sides, at least | 21 | 38 |
| Title | Under the glyph | Beside it |

`GlassTabBarMetrics.of` picks one for a [`GlassEnvironment`](guide/environment) and the width of the bar.
`tabBarGroupGeometry` gives a `TabBarGroupGeometry` with every rect around the bar: the circle it shrinks into, the
circle beside it, large and small, and the accessory above or beside it.

### Two panes

`resolveGlassArrangement` divides a page in two. A `GlassArrangementLayout.split` stands its panes side by side in a
regular width, which is iOS's word for a wide one, and shows one of them in a compact width. Split along
`Axis.vertical` it stacks them in a compact width instead. A `GlassArrangementLayout.overlay` lays one over the
other. They are the classes `GlassSplitArrangement` and `GlassOverlayArrangement`.

```dart
final frames = resolveGlassArrangement(
  const GlassArrangementLayout.split(
    primary: GlassSplitProperties(
      width: GlassDimensionRange(
        minimum: GlassDimension.absolute(320),
        preferred: GlassDimension.fractional(0.4),
      ),
    ),
  ),
  size: const Size(1000, 680),
  regularWidth: true,
);
```

`frames` is a `GlassArrangementFrames`: here a `primary` of 400 points and a `secondary` with the 600 that are left.
A pane that does not show has no rect. Lengths are a `GlassDimension`, and a `GlassDimensionRange` holds the
preferred one between a least and a most. The `layoutPriority` of `GlassSplitProperties` says which pane stays when
there is room for one, the primary on a tie. [`GlassArrangement`](widgets/arrangement)
tells each pane which it is with a `GlassArrangementState` and its `GlassArrangementPlacement`.

## Grow glass out of glass

An island is one piece of glass in a [`GlassContainer`](glass/containers). When the container gains or loses one,
`GlassIslandLaw` decides what it does. `GlassIslandLaw.insertion` and `GlassIslandLaw.removal` return a
`GlassIslandPlan`:

| Plan | What the island does |
| --- | --- |
| `GlassIslandStays` | Moves to the island that has its id now |
| `GlassIslandMatches` | Grows out of a neighbor, or shrinks into one |
| `GlassIslandMaterializes` | Comes in from up to 16 points larger, out of a blur of 10 |
| `GlassIslandCut` | Is there at once |

The neighbor is the nearest island within the container's `spacing`. One with a third of the area or less does not
count, so a large panel never grows out of a small dot. An island without an id has no neighbor: it always
materializes. You choose between the last three with a `GlassIslandTransition`.

The timing is a `GlassContainerVariant`:

| Variant | Spring | A new island waits to show |
| --- | --- | --- |
| `GlassContainerVariant.standard` | 0.5 s, damping 0.7 | 0.1 to 0.3 s, longer the farther it goes |
| `GlassContainerVariant.toolbar` | 0.416 s, damping 0.75 | 0.083 to 0.249 s |
| `GlassContainerVariant.search` | 0.25 s, damping 0.9 | 0.1 to 0.3 s |

Only an island that grows out of a neighbor waits. Its shape already moves meanwhile, so the two bodies are seen as
one that stretches. The neighbor reacts: it swells by about a fifth, 16 points at most, and is pushed toward the
newcomer by a sixth of the distance between their centers. `GlassPartnerMotionStyle` holds
that reaction and `GlassIslandAppearance` the look of coming and going, where a match starts at a fifth of the smaller
size. Pass your own to a container:

```dart
GlassContainer(
  variant: const GlassContainerVariant(
    spring: Spring.response(0.8, dampingRatio: 0.6),
    appearance: GlassIslandAppearance(partnerScale: 0.5, blur: 4),
  ),
  spacing: 24,
  child: Row(children: islands),
)
```

To run an island outside a container, `GlassIslandMotion` is the whole body. Tell it the `size` it is laid out at;
`materialize`, `fadeIn`, `slide`, `growFrom`, `react`, `leave` and `comeBack` each take a time, and `frame` is what to
give to [`GlassSurface.live`](glass/surface). `GlassIslandLeaveMotion` is a
body on its way out, and a `GlassIslandMomentum` hands its place and speed over when somebody changes their mind
halfway.

## Search

`SearchMotion` is a field taking the focus. Its `progress` moves the field, brings in the close button from 1.2 times
its size and sends the other items out. A focus that raises the keyboard waits for it: call `focusAfterKeyboard`,
then `keyboardRose` once it moves, with `SearchMotion.keyboardLag`, and the field starts those 0.015 seconds behind
it. If no keyboard comes within 0.3 seconds, the field goes without one.

`SearchTabMotion` is the tab bar that turns into a field. `turn` starts the morph, and `morph` and `placeholder` say
how far it is. After 0.16 seconds `activated` turns true: that is when you give your field the focus, and report it
with `focused`. The moment the placeholder shows is the library's choice. `searchTabLayout` gives the rects at both
ends as a `SearchTabGeometry`, for any size and keyboard; `SearchTabGeometry.groupIn` returns the `TabBarGroupSpan` the
whole bar stands in.

`StackedSearchMotion` lifts a field from under a large title to the top of the page, with `present` and `dismiss`.
`shown` is the way up and `glass` how far its fill has turned to glass. `barFade` is a `MotionValue` you pass in, at 1:
the opacity of the bar that leaves.

## Push a page and throw it back

`NavigationPopMotion` answers one question: does the page go back or stay? It predicts where the finger would be 0.35
seconds after it lets go. The page goes if that is past 187.5 points, or past half the page where that is less. Make
one for each swipe, feed it positions from the first touch on, and ask:

```dart
final pop = NavigationPopMotion(402);

void touch(double t, double x) => pop.addPosition(t, x);
void begin(double t) => pop.begin(t);
void move(double t, double x) {
  pop
    ..addPosition(t, x)
    ..update(t, x / 402);
}

bool end(double t, double x) {
  pop.update(t, x / 402, ending: true);
  return pop.shouldPop(x / 402);
}
```

`begin` is the moment you decide that the touch is a swipe. `settleVelocity` is the speed to let the page go at. Where
a swipe may start and how straight it must be are there as well:

| | | Read it from |
| --- | --- | --- |
| The edge of a phone | 10 % of its width in portrait, 9 % up to 390 points; 13 points elsewhere | `NavigationPopMotion.edgeWidth` |
| From the edge the page moves after | 15 points | `NavigationPopMotion.edgeHysteresis` |
| From the middle of the page | 30 points, at most about 40 degrees off | `NavigationPopMotion.contentHysteresis`, `NavigationPopMotion.contentFunnel` |

A page's own movement is a `PageMotion`: `progress` for how far it has come in, and `recede` for the page below. The
library has two. `PageSlideMotion` slides the page in from the side, follows a finger with `hold`, `drag` and
`release`, and turns into a cross-fade, a `PageFadeOpacity`, where the system asks for one. It takes Android's back
gesture as a `PredictiveBack`; a page that zooms does not. `ZoomPageMotion` grows the page out of a thumbnail. Its
height runs on a slower spring than its center and width, and `contentPlacement` is the `ZoomPlacement` that keeps your
content in proportion inside it.

[`GlassPageRoute`](widgets/page-route) runs them for you: the zoom where you give it a `source`, the slide
everywhere else. In a route of your own mind that they start in two steps. `open` puts the page at its beginning, and
nothing moves until you call `start` in the first frame after it, so that a slow first frame does not swallow the
beginning. `PageMotion.transitionOrigin` works out the time to pass.

### Titles

`LargeTitleSnap` finishes a scroll that stops halfway through a large title. `LargeTitleSnap.target` returns the nearer
end, or null where the scroll rests at one already, and `LargeTitleSnap.spring` is a `SpringDescription` with a
response of 0.33 seconds for the scroll simulation that goes there.

`PartPresence` makes three small values that switch on and off smoothly. `PartPresence.inlineTitle` is the small title
that rises 15 points out of a blur, `PartPresence.scrollEdge` the shade under a bar, and `PartPresence.hover` the
answer to a pointer. Each is a `Presence`, and under Reduce Motion it switches at once.

## Everything on this page

- ColumnFold: A hand dragging the edge of a column through its `forms`, narrowest first, as a sidebar folds into a rail of its icons: the column follows the hand within its form, sticks at the form's limit while the hand goes on, and `distance` past it folds into the next form, from where the same drag goes on.
- ColumnFoldStep: Where a step of `ColumnFold.step` takes a column: the index of its form and its width.
- ColumnForm: A form a column takes as a hand drags its edge: a width of its own, such as a hidden column's 0 or a rail of icons, or any width between `min` and `max`.
- GlassArrangementFrames: Where an arrangement puts its children.
- GlassArrangementLayout: How an arrangement places its two children.
- GlassArrangementPlacement: One of the two children of an arrangement.
- GlassArrangementState: What a child of an arrangement is: which of the two, whether it shows, and whether it is drawn over the other.
- GlassBarButtonKind: What a bar button shows, which sets how its content is padded.
- GlassBarButtonSpec: One button to lay out.
- GlassBarCapsuleLayout: One glass capsule of a bar layout: a group of items that share one piece of glass, as `layoutGlassBar` lays them out.
- GlassBarCapsuleSpec: One capsule to lay out: adjacent buttons sharing one piece of glass.
- GlassBarItemId: The identity of a button whose id another button of the same bar took before it: the `index`-th repeat of `id` in reading order (from 1), as UIKit's unique semantic id pairs a semantic id with an index.
- GlassBarItemLayout: Where one item of a bar sits in a `GlassBarCapsuleLayout`.
- GlassBarSegment: The part of a bar a capsule belongs to: the run before the title, the runs a toolbar's flexible spaces leave between the ends, or the run after it.
- GlassBarTitleKind: What stands in a navigation bar's title slot, which sets when it gives up its room as the bar narrows (`overflowGlassNavigationBar`).
- GlassContainerVariant: The animation a glass container runs as its islands come, go and change: the default container an app takes, the variants iOS 27 runs for glass bars and the search field, or an app's own.
- GlassDimension: A length of a child along an axis of its arrangement.
- GlassDimensionRange: The least, preferred and most length of a child along an axis: the preferred length, held to the most and then to the least, the least winning.
- GlassIslandAppearance: How iOS 27 glass looks as it comes and goes: grown out of a neighbour or materialized from nothing.
- GlassIslandCut: The island appears or leaves at once.
- GlassIslandLaw: How iOS 27 decides, for each island on its own, what it does as it comes in or leaves when no island hands it its identity.
- GlassIslandLeaveMotion: The glass of an island that left with no island taking its identity: its container shrinks it into a neighbour, or materializes it out, then keeps it unseen.
- GlassIslandMatches: The island grows out of a neighbour, or shrinks into one.
- GlassIslandMaterializes: The island materializes in, or out, where it is.
- GlassIslandMomentum: How a body growing out of a neighbour stands and moves when it turns to leave, or a body shrinking into one when its island comes back: the turn picks it up from there with its velocity.
- GlassIslandMotion: The glass of one island: where its body is drawn while its identity flies or layout moves it, its presence while it comes in, the body it leaves with while its presence owner keeps it built, and the press of a touch on an interactive island.
- GlassIslandPlan: What an island does as it comes in or leaves, as `GlassIslandLaw` decides it.
- GlassIslandStays: The island's identity lives on in another island of the container, which it moves to: nothing leaves.
- GlassIslandTransition: How a glass island comes and goes when no island hands it its identity.
- GlassNavigationBarOverflow: What of a navigation bar shows and what goes into its menu as it overflows.
- GlassOverlayArrangement: `GlassArrangementLayout.overlay`.
- GlassPartnerMotionStyle: How the partner of an island that grows out of it or shrinks into it reacts in iOS 27's glass container law: a swell, and a push toward the islands that come in.
- GlassSplitArrangement: `GlassArrangementLayout.split`.
- GlassSplitProperties: How a child of a split arrangement takes its share.
- GlassTabBarMetrics: The numbers a floating tab bar lays itself out by: a phone's `compact` bar or the `wide` one, as iOS 27 lays them out, or a design system's own.
- GlassToolbarOverflow: What of a toolbar shows and what goes into its menu as it overflows.
- LargeTitleSnap: The snap of a released scroll between a collapsed and an expanded large title.
- NavigationPopMotion: Predicts whether an interactive back swipe completes.
- PageFadeOpacity: The opacities of a cross-fade.
- PageMotion: The motion of a pushed page, which the navigator's shared bar and the page below follow through `progress`.
- PageSlideMotion: A page's slide on and off the stack, its cross-fade for Prefer Cross-Fade Transitions and the finger of its interactive pop.
- PartPresence: The measured presences of parts that are there or not and ease between the two: the inline title of a navigation bar, the effect at a scroll edge, the response to a pointer.
- ScrollAway: The scroll-away interaction of a minimizing tab bar: how far a user's scroll has carried the bar toward minimizing, as iOS 27's floating tab bar has it.
- SearchMotion: The focus transition of an iOS 27 search field.
- SearchTabGeometry: The geometry of a tab bar with a search tab, at rest and searching.
- SearchTabMotion: The motion of a tab bar with a search tab: the morph of the bar into the field and back, the field's focus, and the moment the opened search activates and its field takes the focus, 0.16 s after it opens.
- SplitViewMotion: How a split view moves: its primary column sliding in and out, and its columns moving to widths given from code.
- StackedSearchMotion: The presentation of a search field stacked under a navigation bar: the page and its field move up until the field sits under the status bar, the field narrows and turns to glass, the close button arrives, and the bar's title and items fade out in time, not by how far the page has risen.
- TabBarButtonSpan: Where a tab's button stands along its bar.
- TabBarGroupGeometry: The rectangles of a floating tab bar group in a box of a given size: the group span, the minimized leading circle, the trailing circle (expanded and minimized), and the bottom accessory (expanded above the bar and inline beside the minimized circle(s)).
- TabBarGroupSpan: Where a tab bar's group stands across its box.
- TabBarHidingMotion: How a floating tab bar fades away for a page that hides it and comes back: in place, on a critically damped 0.3 s spring, as UIKit's `setTabBarHidden(_:animated:)` fades its floating bar, the page's safe area following the same curve.
- TabBarHost: What a tab bar hosts beside its tabs, which decides how wide it lays out and where it stands in a wider box.
- TabBarLayout: How a floating tab bar sizes itself and its tabs as on iOS 27.
- TabBarMinimizeMotion: The motion of a minimizing tab bar: the scroll-away interaction (`ScrollAway`), the hint scale it drives and the morph between the expanded bar and its minimized circle.
- TabCircleMotion: How a tab bar's circle, a prominent tab's or an action's, comes and goes beside the bar: it slides in from half its width toward the trailing side while it fades in, on a critically damped 0.3 s spring, as UIKit's `setProminentTabIdentifier(_:animated:)` brings its circle in while the platter shrinks.
- TabSidebarMotion: How a tab scaffold's chrome on a regular width moves: the glass of the sidebar's button becoming the tab sidebar and back, and the side folding into its rail.
- ZoomPageMotion: The zoom of a pushed page out of its source and back, in the page's coordinates.
- ZoomPlacement: Where content is drawn in a zoom's container: laid out at its own size, scaled uniformly about its top left, and shifted.
- glassBarTitleMinWidth: The narrowest a navigation bar's title truncates to before it goes whole, at every text size.
- glassBarTitleShows: Whether a navigation bar's title `natural` points wide shows in `room` points, truncated where it does not fit, as iOS 27 decides: a title wider than `glassBarTitleMinWidth` truncates down to it and then goes whole; a narrower one truncates down to nothing.
- layoutGlassBar: Lays out a bar `width` wide with its capsules' top at `top`: `leading` from `leadingInset`, `trailing` ending `trailingInset` from the far side, and each of `center`, the runs a toolbar's flexible spaces leave between them, centered in an equal share of the room between; capsules of a run `GlassBarMetrics.groupGap` apart.
- overflowGlassNavigationBar: Which buttons of a navigation bar keep their place in a bar `width` wide, and which go into the overflow menu of `more`, as iOS 27's bar decides.
- overflowGlassToolbar: Which buttons of a toolbar keep their place in a bar `width` wide, and which go into the overflow menu of `more`, by iOS 27's element priorities: the toolbar runs the navigation bar's priorities, its centre elements overflowing first, then its trailing ones, then its leading ones.
- resolveGlassArrangement: The frames of `layout`'s children in an arrangement of `size`, under a regular horizontal size class when `regularWidth`, mirrored when `textDirection` is right-to-left; `intrinsic` answers a child's own length along an axis.
- searchTabLayout: Lays out a tab bar `barWidth` wide with a search tab in a screen of `size`, above a keyboard `keyboard` tall, as iOS 27 does, by `metrics`.
- tabBarGroupGeometry: Computes the canonical `TabBarGroupGeometry` for a box of `size` under `metrics`, with optional `hosted` bounding, `hasTrailing` circle, and `textDirection`.
