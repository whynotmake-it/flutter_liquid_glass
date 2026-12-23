---
title: Containers and islands
words: merge, fuse, metaball, dynamic island
names: GlassContainer, GlassContainerChange, GlassContainerController, GlassContainerDrawing, GlassContainerSlot, GlassGroup, GlassIsland, GlassIslandController, GlassMerge, withGlassContainerAnimation
---

# Containers and islands

Pieces of glass that know each other. They fuse when they come close, grow out of one another, split in two and reshape from a button into a panel.

*Recording: A tap on a capsule that shows a kitchen timer opens it into a panel with three timers, and two buttons grow out of its lower edge. Done folds it all back into the capsule.*

```dart
Widget build(BuildContext context) => GlassContainer(
  spacing: 20,
  child: Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      GlassIsland(
        id: #timers,
        shape: LiquidRoundedSuperellipse(radius: _open ? 32 : 26),
        interactive: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _toggle,
          child: _open ? const _Timers() : const _Next(),
        ),
      ),
      if (_open)
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            _button(#add, 'Add one', onTap: _toggle),
            _button(#done, 'Done', tint: _green, onTap: _toggle),
          ],
        ),
    ],
  ),
);

Widget _button(
  Object id,
  String label, {
  required VoidCallback onTap,
  Color? tint,
}) => GlassIsland(
  id: id,
  interactive: true,
  glass: Glass.regular(tint: tint),
  child: GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: SizedBox(
      width: 144,
      height: 48,
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            color: tint == null ? null : const Color(0xFFFFFFFF),
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    ),
  ),
);
```

A `GlassContainer` holds `GlassIsland`s, however deep in its subtree and in any layout. You change
the layout in a `setState`, and the container works out what each piece of glass does: slide,
reshape, grow out of a neighbor or run back into one. There is no animation code in the demo above.

- `GlassIsland.id` says which island is which across a rebuild. The capsule and the panel are one
  island under one id, so one piece of glass becomes the other. An island without an id fades in and
  out on its own and never grows out of a neighbor.
- `GlassContainer.spacing` is how close two islands come before they fuse, and how far a new one
  looks for a neighbor to grow out of.

An id belongs to its container, so two containers may use the same ones. All the islands read what
lies behind them once, which makes one container cheaper than as many surfaces. An island outside
every container fuses with nothing, and comes and goes without a transition.

## Let them fuse

*Recording: A slider moves two round pieces of glass toward each other. A neck forms between them before they touch, and they become one body.*

```dart
GlassContainer(
  spacing: 32,
  child: Row(
    mainAxisSize: MainAxisSize.min,
    spacing: _gap,
    children: [
      for (final icon in const [
        CupertinoIcons.sun_max_fill,
        CupertinoIcons.moon_fill,
      ])
        GlassIsland(
          child: SizedBox.square(dimension: 72, child: Icon(icon)),
        ),
    ],
  ),
),
```

With `spacing: 32` the two begin to reach for each other about 32 points apart. Without a spacing
islands never fuse, and a new one fades in instead of growing out of its neighbor.

Lay islands out farther apart than the spacing if they should rest as separate pieces. Regular
islands fuse with regular ones and clear with clear.

**Fusing takes liquid glass** Fake and flat glass draw each island by itself. The islands still slide, grow and reshape, so lay
  them out to look right without a neck between them.

## Bring one in, take one out

*Recording: Three pairs of round buttons. As the second of each leaves, the matched one shrinks into its neighbor, the materialized one blurs and fades where it stands, and the one named identity is gone at once.*

```dart
Widget _sample(GlassIslandTransition transition) => Column(
  mainAxisSize: MainAxisSize.min,
  spacing: 10,
  children: [
    GlassContainer(
      spacing: 24,
      child: SizedBox(
        width: 122,
        height: 56,
        child: Row(
          spacing: 10,
          children: [
            _island(CupertinoIcons.bell_fill),
            if (_shown)
              _island(CupertinoIcons.sparkles, transition: transition),
          ],
        ),
      ),
    ),
    Text(transition.name, style: const TextStyle(color: Color(0xFFFFFFFF))),
  ],
);

Widget _island(
  IconData icon, {
  GlassIslandTransition transition = GlassIslandTransition.matched,
}) => GlassIsland(
  key: ValueKey(icon),
  id: icon,
  transition: transition,
  child: SizedBox.square(dimension: 56, child: Icon(icon)),
);
```

An island that comes or goes without another one to take its place follows its `transition`:

- `matched`: Grows out of the nearest island within its container's spacing, from a fifth of its size at that island's center as it stood before the change, an island leaving in the same change included, and shrinks back into one as it leaves, as iOS morphs glass by its id; an island with no id or no neighbour that near materializes instead.
- `materialize`: Fades in with its glass and content while it settles from up to 16 points larger on each axis and sharpens from a blur, apart from its neighbours until it is fully there, and fades out growing and blurring as it leaves.
- `identity`: Appears and leaves at once.

The neighbor a matched island grows out of swells once as it gives way. One that covers a third of
the new island's area or less is passed over, so a wide panel never comes out of a small dot.

The islands of the first frame stand in place, without a transition. A leaving island takes its
content along as a picture of its last frame. If a video or a counter should go on running until it
is gone, lay the islands out in a [`MotionLayout`](motion/layout).

## Split a row in two

*Recording: A capsule of five drawing tools. A tap on the brush breaks the capsule there: the brush stands alone in orange, with the tools before and after it in capsules of their own. Another tool does the same, and a second tap closes the row.*

```dart
Widget build(BuildContext context) => GlassContainer(
  spacing: 12,
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (index, (icon, name, color)) in _tools.indexed) ...[
        if (index > 0) SizedBox(width: _splits(index) ? 14 : 0),
        GlassIsland(
          id: index,
          union: switch (_held) {
            final held? when index == held => null,
            final held? when index > held => #after,
            _ => #before,
          },
          interactive: true,
          glass: Glass.regular(tint: index == _held ? color : null),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _pick(index),
            child: Semantics(
              button: true,
              selected: index == _held,
              label: name,
              child: SizedBox.square(dimension: 56, child: Icon(icon)),
            ),
          ),
        ),
      ],
    ],
  ),
);

bool _splits(int index) => index == _held || index - 1 == _held;
```

Islands with the same `union` draw one body around them all, however many there are. The body takes
the shape and glass of the first to join. Change the union of some and the body splits; give them
the same one again and it heals. In the demo the tools before and after the chosen one are a union
each, and the chosen one has none.

A touch on an `interactive` member lifts the whole body, as a capsule of buttons does in a bar. As on
an [interactive surface](glass/surface#let-a-touch-lift-it), a `GlassButton` inside an island takes
the finger for itself, so it lifts alone and the island stays still.

## Fly from place to place

When an island leaves and another with its `id` comes in during the same build, the glass flies from
one to the other and takes the new shape and size on the way. The new content rides along; the old
content is gone at once. Give the two different keys, so Flutter takes one down and builds the
other:

```dart
GlassContainer(
  spacing: 16,
  child: Stack(
    children: [
      if (saved)
        const Align(
          alignment: Alignment.bottomRight,
          child: GlassIsland(key: ValueKey('saved'), id: 'trip', child: SavedPill()),
        )
      else
        const Align(
          alignment: Alignment.topLeft,
          child: GlassIsland(key: ValueKey('save'), id: 'trip', child: SaveButton()),
        ),
    ],
  ),
)
```

iOS cuts here. The flight is this package's own.

Give `namespace` a `MotionNamespace` when two parts of a container use the same ids for different
things.

### Content that stays put

Content rides its glass, centered on it. A page of text or a message field reads better if it holds
still while the glass uncovers it: set `carriesChild: false`.

## Set the pace

A plain `setState` runs the container's own `variant`, a [spring](motion/springs) from
`GlassContainerVariant`:

| Variant | Response, damping | For |
| --- | --- | --- |
| `standard` | 0.5 s, 0.7 | anything on a page |
| `toolbar` | 0.416 s, 0.75 | what a bar does |
| `search` | 0.25 s, 0.9 | a field that opens under a finger |

To set the pace of one change, say how it is made:

- `withGlassContainerAnimation` runs the container's animation and takes everything else in the
  change along, so a `MotionLayout` around the islands moves in step with them. It moves on the
  `standard` spring unless the change names a variant, so name the one your container has.
- `withSpring` moves the islands on your spring, without the swell and the stagger.
- `withoutAnimation` cuts.

```dart
withGlassContainerAnimation(
  () => setState(() => open = true),
  change: const GlassContainerChange(variant: GlassContainerVariant.toolbar),
);
```

- `variant`: `GlassContainerVariant?`. The variant whose animation runs, or null for each container's own (`GlassContainer.variant`).
- `matches`: `bool`. Whether an island that comes or goes with no island handing it its identity grows out of a neighbour or shrinks into one; false materializes every one, as a page that cross-fades does. An identity that one island hands another flies either way.
- `cutsUnmatchedInserts`: `bool`. Whether an island that comes in with no neighbour to grow out of appears at once instead of materializing, as a toolbar's items do when a pop brings them back; one that grows out of a neighbour still does, and an island that leaves is not affected. With `matches` false no island grows out of a neighbour, so every one that comes in appears at once.
- `delay`: `double`. Seconds from the call until the change starts: the islands, the values the changes set and the layout they cause all keep their course until then.

`GlassContainerVariant` has a constructor for a pace of your own, and
[Bars, islands and pages](motion/laws-bars) explains its numbers.

Scrolling moves no island on its own, and neither does a keyboard that pushes the container up. An
island animates where a change moved it.

## Drive one from outside

A `GlassIslandController` lets another part of the screen press an island and follow its glass:

```dart
InputRegion(
  interactions: [FollowInteraction(island.press)],
  child: GlassContainer(
    child: Row(
      children: [
        GlassIsland(controller: island, child: const RecordLabel()),
        const Text('Hold anywhere on this row'),
      ],
    ),
  ),
)
```

- `GlassIslandController.press` is a `PointerFollower`. The glass lifts and leans toward the finger
  wherever the region is.
- `GlassIslandController.frame` is the glass as it is drawn, frame by frame. Read its `rect` to move
  a handle along the edge of a panel that grows.
- `GlassIslandController.bodyRect` is the same body on the screen, for a menu that opens from it.
- `GlassIslandController.lift` is how a pressed union carries what lies on it, for a label you draw
  over the glass instead of in it.

One controller drives one island at a time.

### Glass with a motion of its own

`GlassIsland.live` takes the frames of a control, so a button can be an island and keep its press:

```dart
RawGlassButton(
  onPressed: compose,
  semanticLabel: 'Compose',
  builder: (context, details) => GlassIsland.live(
    id: 'compose',
    frame: details.body,
    states: details.statesListenable,
    child: details.label,
  ),
  child: const Icon(CupertinoIcons.square_pencil),
)
```

## Trade places with the tab bar

A page that covers the tab bar can take over its glass. The bar parts into the page's islands as the
page comes in, and closes again when it goes. Both containers name the same `slot`:

```dart
GlassContainer(
  slot: GlassTabBar.maybeSlotOf(context),
  spacing: TabBarLayout.circleGap,
  child: const Row(
    children: [
      Expanded(child: GlassIsland(id: 'field', child: MessageField())),
      SizedBox(width: TabBarLayout.circleGap),
      GlassIsland(id: 'send', interactive: true, child: SendIcon()),
    ],
  ),
)
```

Put it in a page whose `GlassPageScaffold.hidesTabBar` is true, at the bottom, where the bar was. As
the `bar` of a `GlassKeyboardBar` it also stays above the keyboard. The tabs and the round button
beside them each become the island nearest to them. An island takes part if it has an `id`, is made
of regular glass and keeps the `matched` transition. Any other comes in by itself.

`GlassTabBar.maybeSlotOf` is the one place a `GlassContainerSlot` comes from, and it is null where no
tab bar floats over the page. The container then works as any other.

## When the islands come out of a layout

A toolbar decides in its layout which buttons fit, too late for a transaction around the change. A
`GlassContainerController` runs the changes of one container by themselves and leaves the rest of the
frame alone:

- `GlassContainerController.animate` runs them on the container's animation, or on one you pass.
- `GlassContainerController.cut` puts the islands in their places at once.
- `GlassContainerController.carry` moves all the glass by an offset in this frame, as a bar that
  rides on the keyboard does.
- `GlassContainerController.leavesAtOnce` holds the ids of islands that go without a transition,
  because something else draws their glass from here on.

## Surfaces without ids

`GlassGroup` is what a container builds on: surfaces on one layer that read the screen once.
`GlassMerge.spacing` fuses them and `GlassMerge.none` keeps them apart. Reach for it when you move
the bodies yourself with `GlassSurface.live`, as the drops of [GlassSurface](glass/surface) do, or
when you write a [renderer](glass/custom-renderer).

## Accessibility

- **Reduce Motion.** Nothing swells or overshoots. Islands slide at their full size, and one that
  materializes only fades.
- **Taps and names.** An island is glass and nothing more, `interactive` or not. The tap, the role
  and the label come from its child, or from a control around a `GlassIsland.live`.

## Test it

`tester.settleMotion` from `apple_liquid_glass_test` waits until the glass rests:

```dart
testWidgets('the timer opens', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: TimerPage()));
  await tester.tap(find.text('Rice'));
  await tester.settleMotion();
  expect(find.text('Done'), findsOneWidget);
});
```

`GlassContainer.debugDrawn` gives every body a container draws at that moment, as a
`GlassContainerDrawing`: the islands by their context, the unions and the ones on their way out. It
is empty in a release build.

## Reference

### GlassContainer

- `child`: `Widget`. The subtree holding the islands.
- `spacing`: `double?`. How close islands come before they fuse and how far an island looks for a neighbour to grow out of, in points; null fuses none and grows no island out of a neighbour, so each one materializes.
- `variant`: `GlassContainerVariant`, by default `GlassContainerVariant.standard`. The animation the islands run where a change asks for the container's own: a bare `setState`, or `withGlassContainerAnimation` with a change that names no variant.
- `controller`: `GlassContainerController?`. Runs this container's changes apart from the frame's, as its owner asks; null leaves them to the frame's transaction.
- `slot`: `GlassContainerSlot?`. The place on screen the container takes in turns with others, or null for a place of its own.

### GlassIsland

- `child`: `Widget`. The content drawn over the glass.
- `id`: `Object?`. The identity the island morphs by, equal by `==`, or null for none.
- `namespace`: `MotionNamespace?`. The space of `id`, or null for the container's.
- `union`: `Object?`. The union the island joins, equal by `==` in `namespace`, or null for none: the islands of one union in a container draw one glass body over their bounding box (`GlassIslandLaw.unionRect`), however far apart, in the shape, corner curve and glass of the union's first island, and each draws only its content. The first island is the earliest to join; a clear and a regular island are never one union.
- `shape`: `LiquidShape`, by default `LiquidRoundedSuperellipse.capsule`. The outline of the glass.
- `glass`: `Glass`, by default `const Glass.regular()`. The glass it is made of.
- `transition`: `GlassIslandTransition`, by default `GlassIslandTransition.matched`. How the island comes and goes when no island hands it its identity.
- `interactive`: `bool`, by default `false`. Whether a touch lifts the glass: it grows, stretches and leans after a finger and glows under it, and the content takes the touch.
- `carriesChild`: `bool`, by default `true`. Whether the glass carries `child` as it moves, as a button's label rides its glass, kept at the center of it.
- `controller`: `GlassIslandController?`. Drives the island's press from outside and reads where its body stands, or null for the island's own.

- GlassContainer: Glass islands that belong together: they read what lies behind them once, fuse where they come within `spacing` of each other, and morph into each other by id.
- GlassContainerChange: What one change asks of the glass containers it reaches: which variant's animation runs, whether islands that come and go grow out of neighbours, and when it starts.
- GlassContainerController: Runs the changes of one `GlassContainer` apart from the frame's, for an owner whose changes come out of its own layout, as a bar's capsules do: a transaction opened there (`withGlassContainerAnimation`, `withoutAnimation`) would move every other container, layout and value of the frame on it, and replace the one the app's change gave them.
- GlassContainerDrawing: The glass bodies a `GlassContainer` draws at one moment, as `GlassContainer.debugDrawn` reads them for tests: an island draws a body of its own, the islands of a union draw one together, and an island that left draws its body out where it was.
- GlassContainerSlot: A place on screen that glass containers take in turns: the glass of the one that had it goes on as the glass of the one that takes it, as the islands a `GlassContainer` keeps in a change move to where they stand after it.
- GlassGroup: Surfaces that belong together, for renderers and the parts of controls, such as a tab bar and its action button: apps group their glass with `GlassContainer`, which builds on it and also morphs its islands into each other by id.
- GlassIsland: A glass body with an identity: in a `GlassContainer` it fuses with its neighbours, and when it comes, goes or takes the identity from another island its glass morphs instead of cutting.
- GlassIslandController: Drives one island's glass from outside: a press any region of the app's own feeds, where the body the island draws stands and moves, and how a press carries what lies on it.
- GlassMerge: How the surfaces of a `GlassGroup` fuse.
- withGlassContainerAnimation: Runs `changes` on the glass containers' own animation, as `change` asks: the islands of every container they change move on its variant's spring, an island that grows out of a neighbour holds its appearance for the stagger, and the neighbour swells and is pushed.
