---
title: Layouts that animate
words: AnimatedSize, AnimatedContainer, AnimatedList
names: LayoutChange, LayoutEntering, LayoutEntry, LayoutItem, LayoutLeaving, LayoutMotion, LayoutPlan, LayoutPlanner, LayoutStaying, MotionLayout, MotionLayoutBuilder, MotionMeasure, SliverMotionList
---

# Layouts that animate

Change a layout with setState inside withSpring, and every child slides to its new place, comes in or goes out.

*Recording: Songs of a queue slide past each other: a tapped one goes to the top, and Shuffle mixes them all.*

```dart
void _shuffle() => withSpring(
  Spring.snappy,
  () => setState(() => _songs.shuffle(_random)),
);

void _playNext(int i) => withSpring(
  Spring.snappy,
  () => setState(() => _songs.insert(0, _songs.removeAt(i))),
);

Widget _list() => MotionLayout(
  layoutBuilder: (context, songs) => Column(spacing: 8, children: songs),
  children: [
    for (final (i, (cover, title, artist)) in _songs.indexed)
      GestureDetector(
        key: ValueKey(title),
        onTap: () => _playNext(i),
        child: _Song(cover, title, artist),
      ),
  ],
);
```

`MotionLayout` wraps the children of any layout and watches where they land. When a build puts a
child somewhere else, the child is drawn where it was and slides over. You don't tell it what
changed, and there is no list key, no index and no controller to keep in step with your data.

## Wrap a layout

Pass the children, and lay them out in `layoutBuilder` as you would without it: a `Column`, a `Wrap`,
a `Row` with `Expanded`, a `Stack` with `Positioned`, a layout of your own. Two things matter:

- Give each child a key that stays with its data. A child without one is known by its type and its
  place, so in a list that reorders it would be taken for its neighbor.
- Make the change inside `withSpring` or `withAnimation`. Without one the layout jumps, unless its
  `planner` has an animation of its own.

A change in the middle of a slide sets out from where the children are drawn, with their speed.

The build that moves the children has to come in the frame of the `withSpring`. A `setState` in the
closure does that. Data that comes back later, from a stream or a server, arrives in a frame of its
own and jumps: put the `withSpring` around the `setState` that shows it, or give the planner an
animation.

What changes can be as much as you like. Children may come along with a new arrangement, and
`layoutBuilder` may answer another layout than before: every child keeps its state on the way from a
`Row` into a `Wrap`. Here six photos make a grid, and at the switch each gets a label that fills the
rest of its line:

*Recording: Photos in a grid move into a column when the list is picked, and names fade in beside them. Picking the grid sends them back, also halfway.*

```dart
Widget _arranged() => MotionLayout(
  layoutBuilder: (context, children) => Wrap(
    spacing: 10,
    runSpacing: 10,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: children,
  ),
  children: [
    for (final (photo, name, weather) in _places) ...[
      ClipRRect(
        key: ValueKey(photo),
        borderRadius: BorderRadius.circular(14),
        child: Image(
          image: photo.image,
          width: 64,
          height: 64,
          fit: BoxFit.cover,
        ),
      ),
      if (!_grid)
        SizedBox(
          key: ValueKey(name),
          width: 212,
          child: _Label(name, weather),
        ),
    ],
  ],
);

void _arrange(bool grid) =>
    withSpring(Spring.snappy, () => setState(() => _grid = grid));
```

`image` is in a file beside this one.

A child keeps its own size while it slides. It is laid out once, at the new size, and drawn around
the center of its moving frame. For a tile that should stretch with its frame, see
[Draw a child yourself](#draw-a-child-yourself).

### What it doesn't do

- **Its own box takes the new size at once.** What stands below a `MotionLayout` that grows jumps.
  Put it into the same `MotionLayout`, and it slides with the rest.
- **An `Align` or a `Center` around it** moves the whole box when it shrinks, and takes the sliding
  children along. Align the children inside `layoutBuilder` instead.
- **The first build** puts every child in place without motion. So does a new size from outside, such
  as a turned phone, unless the planner has an animation of its own.
- **`Expanded`, `Flexible`, `Positioned` and `LayoutId`** work as direct children. Other widgets that
  talk to their parent's layout, such as `TableCell`, don't reach it.

## Choose how children come and go

A new child fades in at its place. A removed one stays drawn, with its state, until it has faded out,
though the others close up at once. A `LayoutPlanner` changes that. `LayoutPlanner.flip` takes the
[pose](motion/transitions#put-a-look-in-one-value) a child arrives from and the one it leaves in.
Give it an `animation` and every change of this layout moves on that one, whatever a `withSpring`
says, so a bare `setState` is enough; `withoutAnimation` still jumps:

*Recording: Name badges roll in one after another as guests are invited, and rise and blur away when they are tapped, while the others close up.*

```dart
static const _arrivals = LayoutPlanner.flip(
  animation: Spring.bouncy,
  insert: MotionPose(scale: 0.2, rotation: -1.2, opacity: 0),
  remove: MotionPose(offset: Offset(0, -54), blur: 6, opacity: 0),
);

Widget _row() => MotionLayout(
  planner: _arrivals,
  layoutBuilder: (context, guests) => Wrap(
    alignment: WrapAlignment.center,
    spacing: 8,
    runSpacing: 8,
    children: guests,
  ),
  children: [
    for (final name in _guests)
      GestureDetector(
        key: ValueKey(name),
        onTap: () => setState(() => _guests.remove(name)),
        child: _Badge(name),
      ),
  ],
);
```

Under Reduce Motion children come and go by their opacity alone.

For full control, extend `LayoutPlanner` and return a `LayoutPlan` for each child. You get the whole
`LayoutChange`: its time, its animation, and an entry per child that says whether it came, stayed or
went.

- LayoutEntering: An item that arrived in a change, or came back while it left.
- LayoutLeaving: An item that left in a change.
- LayoutStaying: An item that was there before and is still there.

This one lets the children set out one after another:

```dart
final class Cascade extends LayoutPlanner {
  const Cascade();

  @override
  Map<Object, LayoutPlan> plan(LayoutChange change) {
    var order = 0;
    return {
      for (final MapEntry(key: id, value: entry) in change.entries.entries)
        id: LayoutPlan(
          animation: change.animation,
          delay: 0.02 * order++,
          absent: entry is LayoutStaying
              ? MotionPose.identity
              : const MotionPose(scale: 0.8, opacity: 0),
        ),
    };
  }
}
```

A child you return no plan for moves on the animation of the change, and comes or goes without a
pose.

- `animation`: `MotionAnimation?`. The animation of the presence and, without `rectAnimation`, of the rect: a spring, or a curve as a UIView animation of a duration moves its layers; null jumps.
- `rectAnimation`: `RectAnimation?`. The animations of the rect's center, width and height, when they differ from `animation`; the item jumps without `animation` all the same.
- `delay`: `double`. Seconds the item keeps its course before it moves.
- `origin`: `Rect?`. Where an entering item starts, instead of where layout puts it.
- `destination`: `Rect?`. Where a leaving item goes while it leaves, instead of staying where it was laid out.
- `absent`: `MotionPose`. The pose the item wears while absent: an entering item starts in it and a leaving one ends in it.
- `restDistance`: `ValueGetter<double>?`. The distance, in logical pixels, within which the item's rect rests, asked each time rest is; `MotionRest.length` when it is null. A leaving item goes once its presence and its rect both rest, so a finer `restDistance` keeps an item that shrinks into a `destination` drawn until it lands.
- `mask`: `Rect?`. Where, in the layout's rects, an entering or leaving item shows until it rests: what lies outside is hidden, as UIKit's hiding mask reveals rows sliding out from under a row; null shows it all.

## Animate a lazy list

A `MotionLayout` builds all its children, and its `layoutBuilder` can't put them into a `ListView` or
another scroll view. For a long list there is `SliverMotionList`, which goes into a
`CustomScrollView`. It wants the ids of the whole data in order, and builds a row from its id:

*Recording: A page of reminders. New ones open a gap near the top, and tapped ones fade out while the rows below close up.*

```dart
void _add() => withSpring(
  Spring.snappy,
  () => setState(() => _ids.insert(1, _next++)),
);

void _finish(Object id) =>
    withSpring(Spring.snappy, () => setState(() => _ids.remove(id)));

@override
Widget build(BuildContext context) => GlassPageScaffold(
  navigationBar: GlassNavigationBar(
    title: const Text('Reminders'),
    trailing: [
      GlassBarItem(
        icon: const Icon(CupertinoIcons.plus),
        semanticLabel: 'Add',
        onPressed: _add,
      ),
    ],
  ),
  child: CustomScrollView(
    slivers: [
      SliverSafeArea(
        sliver: SliverMotionList(
          ids: [..._ids],
          itemBuilder: (context, id) => GestureDetector(
            onTap: () => _finish(id),
            child: _Reminder(id as int, color: _colors[id % _colors.length]),
          ),
        ),
      ),
    ],
  ),
);
```

Hand it a new list with every build, as the `[..._ids]` above does. The list compares the ids with
those of the build before. If you change the list you gave it in place, both are the same object:
the neighbors still slide, but a new row is there at once and a removed one is gone. Ids have to be
equal by `==` and unique.

Only what is in view moves. A row that scrolls in is placed without motion, a change further down
moves nothing, and scrolling during a change carries the moving rows along. A row that has scrolled
out of view loses its `State`, whatever `AutomaticKeepAlive` it asks for, so keep what has to last
with your data.

`raised` draws one row above the others, for a row under a finger, and `lowered` draws some below
their neighbors. The list grows down or to the right; reversed lists aren't supported.

If all you want is a list of settings or messages, `GlassSliverListSection` does this for its rows
once you give it their `ids`.

## Touches while things slide

A sliding child takes touches where the layout put it, not where it is drawn, so that a second tap
at the same spot hits what will be there. Set `hitPolicy` to `MotionHitPolicy.drawn` for things a
finger catches in flight. A child that has left takes no touches and isn't read out.

## Draw a child yourself

`MotionLayout.maybeItemOf` gives a descendant of a child a `ValueListenable` of the `LayoutItem` it
is drawn as: its `rect` in the layout, its `pose` and its `mask`. `MotionLayout.adoptItemOf` says
you draw it yourself, and the layout then adds no transform of its own. That is how a glass tile
stretches from a square to a row without being laid out in between: its `GlassSurface` takes the
moving rect as its frame. The gallery shows it in [Grid to list](gallery/grid-to-list).

`MotionLayout.leavingOf` tells a widget that its child has been removed and is on the way out. If
your own exit takes longer than the layout's, hold the child with `MotionLayout.holdLeaveOf` and call
what it returns when you are done.

## Read the motion

Give a `LayoutMotion` as `motion` when something outside the layout has to know where its children
are, such as a marker that stays on one of them. The planner then goes to the motion, not to the
layout:

```dart
final motion = LayoutMotion(planner: const LayoutPlanner.flip());
late final marker = motion.select(
  (layout) => layout.item(const ValueKey('Winter')).rect.bottomCenter,
);
```

The layout knows its children by their keys. `item` is a child as it is drawn now, `laidOut` where
it will end up, `bounds` the box around all that are there to stay, and `isLeaving` and `presence`
tell of those that come and go. For a row under a finger, `holdItem` draws a child at the rect you
say, whatever the layout does meanwhile, and `releaseItem` lets it travel to its place. `placeItem`
puts a child somewhere for it to spring back, and `shiftItem` moves one along with something that
moves in every frame.

`LayoutMotion` needs no widgets. Call `layout` with a time and a map of rects, and it is a layout
animation for a render object or a test.

`onLayout` runs with every change after it has been planned. It comes before paint, so it may start
values, but it must not rebuild.

## Learn a size in time

A `MotionMeasure` reports the size its child was laid out at, in the same frame and before paint:

```dart
MotionMeasure(
  onSize: (time, size) => height.retarget(time, size.height),
  child: details,
)
```

It hears the first size too, and every later one. The `retarget` above lets the height grow from
where it stood before the first layout; `snap` the first time if it should be right from the start.
Set values from it, not state: a build has already happened in this frame.

## Reference

### MotionLayout

- `layoutBuilder`: `MotionLayoutBuilder`. Lays the wrapped children out.
- `children`: `List<Widget>`. The children, in layout order.
- `planner`: `LayoutPlanner?`. How a change of layout animates when the layout keeps its own motion, `LayoutPlanner.flip` when null.
- `motion`: `LayoutMotion?`. The motion the layout drives, kept by an owner that also reads or leans it; the layout keeps one of its own on `planner` when null.
- `onLayout`: `ValueChanged<LayoutChange>?`. Called with each change of layout, after the planner planned it, in the frame's resolve phase before paint: it must not rebuild; what it marks for layout is laid out again in that frame.
- `hitPolicy`: `MotionHitPolicy`, by default `MotionHitPolicy.model`. Where a child takes touches while it slides: by default where layout put it, as UIKit hit-tests a view's model layer during an animation.
- `semanticsPolicy`: `MotionSemanticsPolicy`, by default `MotionSemanticsPolicy.atRest`. When accessibility reads a child while it slides: by default once it rests, where it rests.

### SliverMotionList

- `ids`: `List<Object>`. The rows' ids, in order: the whole data, built or not.
- `itemBuilder`: `Widget Function(BuildContext context, Object id)`. Builds the row of an id.
- `planner`: `LayoutPlanner?`. How a change animates when the list keeps its own motion, `LayoutPlanner.flip` when null.
- `motion`: `LayoutMotion?`. The motion the list drives, kept by an owner that also reads it; the list keeps one of its own on `planner` when null.
- `onLayout`: `ValueChanged<LayoutChange>?`. Called with each change of the rows in view, after the planner planned it, in the frame's resolve phase before paint: it must not rebuild; what it marks for layout is laid out again in that frame.
- `hitPolicy`: `MotionHitPolicy`, by default `MotionHitPolicy.model`. Where a child takes touches while it slides: by default where layout put it, as UIKit hit-tests a view's model layer during an animation.
- `semanticsPolicy`: `MotionSemanticsPolicy`, by default `MotionSemanticsPolicy.atRest`. When accessibility reads a child while it slides: by default once it rests, where it rests.
- `raised`: `Object?`. The id of the row drawn above the others, or null to draw them in order.
- `lowered`: `Set<Object>`, by default `const {}`. The ids of the rows drawn below the others.

- LayoutChange: What one layout did to the items of a `LayoutMotion`.
- LayoutEntering: An item that arrived in a change, or came back while it left.
- LayoutEntry: One item of a `LayoutChange`: it arrived (`LayoutEntering`), stayed (`LayoutStaying`) or left (`LayoutLeaving`).
- LayoutItem: Where an item of a `LayoutMotion` is drawn: the rect its animations have in the layout's coordinates, and the pose its presence gives it.
- LayoutLeaving: An item that left in a change.
- LayoutMotion: The motion of a keyed layout, pure: feed it layouts at explicit times and read where each item is drawn.
- LayoutPlan: How one item of a change animates.
- LayoutPlanner: Plans how a change of layout animates.
- LayoutStaying: An item that was there before and is still there.
- MotionLayout: Animates whatever layout did to its children.
- MotionLayoutBuilder: Builds a `MotionLayout`'s layout around its `children`, which are the layout's children wrapped for motion.
- MotionMeasure: Tells `onSize` the size layout gave [`child`](https://api.flutter.dev/flutter/widgets/SingleChildRenderObjectWidget/child.html), in the frame that laid it out, before paint: a motion that sizes itself from its content, such as a menu card from its rows or a sheet from its fitted content, commands from it in that frame and draws the new size at once.
- SliverMotionList: A lazy list that animates whatever a change of its data did to its rows: the sliver counterpart of `MotionLayout`.
