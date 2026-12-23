---
title: Editing, moving and selecting rows
words: ReorderableListView, reorder, drag handle, select rows
---

# Editing, moving and selecting rows

An editing mode for lists. Rows show a minus, a plus, a ring to select or a grip to drag, and move as the data changes.

*Recording: Edit turns on, and each song of a queue shows a red minus and a grip. A finger drags a song up two places, a minus opens Delete, the song goes, and Done ends the editing.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const QueuePage({super.key}) extends StatefulWidget {
  @override
  State<QueuePage> createState() => _QueuePageState();
}

class _QueuePageState() extends State<QueuePage> {
  static const _covers = {
    'Slow Harbor': Photo.coast,
    'Paper Lanterns': Photo.city,
    'Fern and Moss': Photo.bloom,
    'North Face': Photo.alpine,
    'Dry Season': Photo.dunes,
  };

  final _songs = _covers.keys.toList();
  var _editing = false;

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Up next'),
      trailing: [
        GlassBarItem(
          label: Text(_editing ? 'Done' : 'Edit'),
          onPressed: () => setState(() => _editing = !_editing),
        ),
      ],
    ),
    child: GlassContentScroll(
      child: GlassListEditing<String>(
        editing: _editing,
        child: ListView(
          children: [
            GlassListSection(
              ids: [..._songs],
              onReorderItem: (from, to) => setState(
                () => _songs.insert(to, _songs.removeAt(from)),
              ),
              children: [for (final song in _songs) _row(song)],
            ),
          ],
        ),
      ),
    ),
  );

  Widget _row(String song) => GlassListRow(
    leading: ClipRSuperellipse(
      borderRadius: BorderRadius.circular(8),
      child: Image(
        image: _covers[song]!.image,
        width: 44,
        height: 44,
        fit: BoxFit.cover,
      ),
    ),
    title: Text(song),
    accessories: [
      GlassListAccessory.delete(
        onPressed: () => withSpring(
          Spring.smooth,
          () => setState(() => _songs.remove(song)),
        ),
      ),
    ],
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## Use it

`GlassListEditing` goes around a [list](widgets/list) and has one switch, `editing`. What the rows
then show depends on what you gave them:

| In editing a row shows | When |
| --- | --- |
| a red minus | it lists `GlassListAccessory.delete` |
| a green plus | it lists `GlassListAccessory.insert` |
| a ring to select | the `GlassListEditing` has a `selection`, and the row has an id |
| a grip to drag | its section has `ids` and an `onReorderItem` |

A minus, a plus or a ring slides in at the leading side and the text makes room for it; the grip comes
in at the other end. A row with any of the four hides its other accessories and no longer runs its
`onPressed`, so nothing opens by accident. A row with none of them stays as it was, and a tap still
opens it.

Your app keeps the `editing` flag and the data. The mode has no button of its own: put Edit and Done
in the [navigation bar](widgets/navigation-bar), or leave `editing` true for a page that is there
to arrange things.

## Delete rows

A tap on the minus does not delete. It opens the row's Delete action, and `onPressed` of
`GlassListAccessory.delete` runs when that is tapped. Remove the row's id there, inside `withSpring`,
and the rows below close the gap.

To ask first, give the accessory a `confirm`. It returns a `Future<bool>`: the row waits, open, while
your alert shows, and only `true` runs `onPressed`.

Outside editing, the same Delete usually waits behind [a swipe](widgets/swipe-actions).

## Insert rows

*Recording: Two sections of weather tiles, Shown and More. A plus moves Moon up to Shown, a minus and its Delete move Humidity down to More.*

```dart
void _move(String tile, List<String> from, List<String> to) => withSpring(
  Spring.smooth,
  () => setState(() {
    from.remove(tile);
    to.add(tile);
  }),
);

@override
Widget build(BuildContext context) => GlassListEditing<String>(
  editing: true,
  child: ListView(
    padding: EdgeInsets.zero,
    children: [
      GlassListSection(
        header: const Text('Shown'),
        ids: [..._shown],
        onReorderItem: (from, to) =>
            setState(() => _shown.insert(to, _shown.removeAt(from))),
        children: [
          for (final tile in _shown)
            GlassListRow(
              leading: Icon(_icons[tile]),
              title: Text(tile),
              accessories: [
                GlassListAccessory.delete(
                  onPressed: () => _move(tile, _shown, _hidden),
                ),
              ],
            ),
        ],
      ),
```

The plus of `GlassListAccessory.insert` runs its `onPressed` at once. Two sections that trade rows
are two lists of ids. A row that moves between them leaves the one and arrives in the other.

A row deletes or inserts, one of the two.

## Reorder rows

`onReorderItem` gets the index the row had and the index it has after the move, so the change is one
line:

```dart
GlassListSection(
  ids: [...songs],
  onReorderItem: (from, to) => setState(() => songs.insert(to, songs.removeAt(from))),
  children: [for (final song in songs) GlassListRow(title: Text(song))],
)
```

The grip lifts its row at the touch, before the finger moves. Held at an end of what shows between the
bars, the row scrolls the list, faster the further past it you pull. A neighbor gives way once the
middle of the held row passes the edge between the two. The call comes once, on release, and not at all
when the row lands where it was.

- To keep one row in place, list `GlassListAccessory.reorder(hidden: true)` on it. Others can still
  move past it.
- If the ids change while a finger holds a row, the drag ends and the rows go back without a call. That
  takes a new list, as `[...songs]` makes: a row removed from the very list you passed throws instead.
- A row moves inside its own section only.

For a move across several screens, offer another way too, such as "Move to top" in a menu.

## Select several rows

Give the editing a `GlassListSelectionController`. Rows show a ring, and a tap anywhere on a row
selects it or takes it out.

*Recording: Select turns on, three recordings of two days are tapped, the title counts them, and the toolbar offers Share and Delete.*

```dart
final _selection = GlassListSelectionController<String>();
var _editing = false;

void _toggleEditing() => setState(() {
  _editing = !_editing;
  if (!_editing) _selection.clear();
});

Widget _list() => GlassListEditing<String>(
  editing: _editing,
  selection: _selection,
  child: ListView(
    children: [
      for (final MapEntry(key: day, value: takes) in _days.entries)
        GlassListSection(
          header: Text(day),
          ids: takes.keys.toList(),
          children: [
            for (final MapEntry(key: name, value: length) in takes.entries)
              GlassListRow(title: Text(name), detail: Text(length)),
          ],
        ),
    ],
  ),
);
```

One `GlassListEditing` around several sections keeps one selection for all of them. The controller is
a `ValueNotifier` of a `Set`, with a new set on each change, so bars can listen to it:

```dart
ValueListenableBuilder(
  valueListenable: selection,
  builder: (context, chosen, _) => Text('${chosen.length} selected'),
)
```

`GlassListSelectionController.toggle`, `select`, `deselect` and `clear` change it from code. The type
of the controller is the type of the ids, and in debug a row with an id of another type fails an
assert.

- A row that can be selected shows the ring and not its minus or plus.
- To keep a row out, list `GlassListAccessory.multiselect(hidden: true)` on it.
- The selection outlives the mode. Clear it when editing ends if it should not.
- The app owns the controller and disposes it.

A [context menu for every row](widgets/list#give-every-row-a-menu) works on the selection while the
list is being edited: held on a selected row, its builder gets all the selected ids.

## Accessories in editing

A row hides its chevron, its info button and its switch while it is edited. An accessory of your own
can stay, with `GlassListAccessoryDisplay.always`, or show only then:

```dart
GlassListAccessory.custom(
  const Icon(CupertinoIcons.pin),
  displayed: GlassListAccessoryDisplay.whenEditing,
)
```

## Make it yours

`GlassListEditing.maybeOf` gives a row of your own the mode around it, as a
`GlassListEditingDetails`:

- `editing`: `bool`. Whether the rows are in editing.
- `selects`: `bool`. Whether editing selects rows: the editing has a selection.
- `selection`: `Set<Object?>`. The ids of the selected rows; empty for editing that does not select.

`GlassListEditingDetails.isSelected` takes an id and says whether that row is selected, and
`GlassListEditingDetails.toggle` selects it or takes it out.

`GlassListRowMark.delete`, `GlassListRowMark.multiselect` and the other marks draw the stock controls
in a row of your own. They take no touch, so give them one.

To reorder things that are not list rows, take `RawGlassList` and put a `RawGlassReorderHandle` into
each:

*Recording: Three photo cards of a trip. A finger takes the handle of the first card, drags it to the end, and back.*

```dart
final _stops = _photos.keys.toList();

@override
Widget build(BuildContext context) => CustomScrollView(
  slivers: [
    RawGlassList(
      ids: [..._stops],
      onReorderItem: (from, to) =>
          setState(() => _stops.insert(to, _stops.removeAt(from))),
      itemBuilder: (context, id) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: _stop(id as String),
      ),
    ),
  ],
);

Widget _stop(String name) => ClipRSuperellipse(
  borderRadius: BorderRadius.circular(24),
  child: SizedBox(
    height: 96,
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image(image: _photos[name]!.image, fit: BoxFit.cover),
        Positioned(left: 18, bottom: 12, child: Text(name, style: _label)),
        const Positioned(
          right: 0,
          top: 0,
          bottom: 0,
          child: RawGlassReorderHandle(
            child: SizedBox(
              width: 64,
              child: Icon(CupertinoIcons.move, color: Color(0xFFFFFFFF)),
            ),
          ),
        ),
      ],
    ),
  ),
);
```

`image` is in a file beside this one.

`RawGlassList` is a sliver without a card, separators or an editing mode. Its handles work whenever it
has an `onReorderItem`. A widget inside a row can ask the list about itself:

- `RawGlassList.liftOf` says how far the row is lifted, as a listenable: 1 while a finger holds it and
  down to 0 as it lands. For a row at rest it is null. Drive a shadow or a scale with it.
- `RawGlassList.positionOf` is the place the row has now, the drag counted.
- `RawGlassList.maybeIdOf`, `RawGlassList.reordersOf` and `RawGlassList.levelOf` give its id, whether
  the list reorders, and its outline level.

A `planner` changes how rows come and go. `ListRowPlanner`, the default, is what the sections use.

## Accessibility

- **Screen reader.** The grip reads "Reorder" and offers Move up and Move down, which move the row one
  place and call `onReorderItem`. A selected row reads as selected.
- **Keys.** The minus, the plus and each row that can be selected are Tab stops. Space or Enter
  presses them.
- **Right to left.** The controls stand at the right and the grip at the left.
- **Reduce Motion.** Rows that come or go no longer slide in or out. The others still move to their
  new places.

## Test it

```dart
testWidgets('a song leaves the queue', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: QueuePage()));
  await tester.tap(find.text('Edit'));
  await tester.settleMotion();

  await tester.reorderGlassRow(find.glassListRow('North Face'), -120);
  await tester.deleteGlassRow(find.glassListRow('Dry Season'));
  expect(find.text('Dry Season'), findsNothing);
});
```

`reorderGlassRow` drags a row by its grip over a distance in points. `selectGlassRow` and
`insertGlassRow` do the other two.

## Reference

### GlassListEditing

- `editing`: `bool`. Whether the rows are in editing.
- `child`: `Widget`. The rows, usually in one or more list sections.
- `selection`: `GlassListSelectionController<T>?`. The ids of the selected rows; editing selects while it has one, and a tap on a row in editing toggles the row's id in it. Null for editing that does not select.

### GlassListAccessory.delete

- `onPressed`: `VoidCallback`. Called when the accessory is pressed: the info button, the outline chevron, the insert control, or the Delete action of the delete one.
- `confirm`: `Future<bool> Function()?`. Asked before the delete control's Delete action calls `onPressed`; an answer of false keeps the row.
- `hidden`: `bool`, by default `false`. Whether the accessory does not show at all (UIKit's `isHidden`).
- `statesController`: `WidgetStatesController?`. Where the button this accessory shows writes its states, or null for its own: the info button, the outline chevron, or the delete or insert disc while the list edits.
- `focusNode`: `FocusNode?`. The focus node of the button this accessory shows, or null for its own: the info button, the outline chevron, or the delete or insert disc while the list edits.

### GlassListAccessory.insert

- `onPressed`: `VoidCallback`. Called when the accessory is pressed: the info button, the outline chevron, the insert control, or the Delete action of the delete one.
- `hidden`: `bool`, by default `false`. Whether the accessory does not show at all (UIKit's `isHidden`).
- `statesController`: `WidgetStatesController?`. Where the button this accessory shows writes its states, or null for its own: the info button, the outline chevron, or the delete or insert disc while the list edits.
- `focusNode`: `FocusNode?`. The focus node of the button this accessory shows, or null for its own: the info button, the outline chevron, or the delete or insert disc while the list edits.

### RawGlassList

- `ids`: `List<Object>`. What identifies each row, in order.
- `itemBuilder`: `Widget Function(BuildContext context, Object id)`. Builds the row of an id.
- `planner`: `LayoutPlanner`, by default `const ListRowPlanner()`. How a change of the rows animates.
- `onReorderItem`: `void Function(int fromIndex, int toIndex)?`. Called when a dragged row is dropped somewhere else, with the index it had and the index it takes once moved; null for a list whose rows do not reorder.

### RawGlassReorderHandle

- `child`: `Widget`. What shows the handle, such as the three lines of UIKit's grip.
- `semanticLabel`: `String?`. What a screen reader reads for the handle.
- `enabled`: `bool`, by default `true`. Whether the handle drags its row; turned off while a finger drags, the drag is cancelled and the rows go back.
