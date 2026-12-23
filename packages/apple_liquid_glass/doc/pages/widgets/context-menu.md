---
title: Context menu
words: CupertinoContextMenu, long press menu, right click
---

# Context menu

A menu for something on the page, opened by holding it. The held view lifts, the page dims, and the menu grows beside it.

*Recording: A finger holds one photo of a grid. It lifts, the page dims, a menu grows under it over the other photos, and the finger slides on to Favorite and lifts. A heart appears on the photo.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const Album({super.key}) extends StatefulWidget {
  @override
  State<Album> createState() => _AlbumState();
}

class _AlbumState() extends State<Album> {
  final _photos = [
    Photo.dunes,
    Photo.coast,
    Photo.alpine,
    Photo.aurora,
    Photo.bloom,
    Photo.city,
  ];
  final _favorites = <Photo>{};

  @override
  Widget build(BuildContext context) => GridView.extent(
    maxCrossAxisExtent: 170,
    childAspectRatio: 1.2,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    children: [
      for (final photo in _photos)
        GlassContextMenu(
          key: ValueKey(photo),
          menuChildren: [
            GlassMenuItem(
              title: _favorites.contains(photo) ? 'Unfavorite' : 'Favorite',
              icon: const Icon(CupertinoIcons.heart),
              onPressed: () => setState(() {
                if (!_favorites.remove(photo)) _favorites.add(photo);
              }),
            ),
            GlassMenuItem(
              title: 'Share',
              icon: const Icon(CupertinoIcons.share),
              onPressed: () {},
            ),
            GlassMenuItem(
              title: 'Delete',
              icon: const Icon(CupertinoIcons.trash),
              destructive: true,
              onPressed: () => setState(() => _photos.remove(photo)),
            ),
          ],
          child: PhotoCard(photo, favorite: _favorites.contains(photo)),
        ),
    ],
  );
}

class const PhotoCard(
  final Photo photo, {
  required final bool favorite,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRSuperellipse(
    borderRadius: BorderRadius.circular(20),
    child: Stack(
      fit: StackFit.expand,
      children: [
        Image(
          image: photo.image,
          semanticLabel: photo.name,
          fit: BoxFit.cover,
        ),
        if (favorite)
          const Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: EdgeInsets.all(10),
              child: Icon(
                CupertinoIcons.heart_fill,
                size: 20,
                color: Color(0xFFFFFFFF),
              ),
            ),
          ),
      ],
    ),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## Use it

Wrap a widget in `GlassContextMenu` and list the actions in `menuChildren`. The entries are those of
a [menu](widgets/menu): items, sections, submenus, palettes and the rest. Only `GlassPopUpItem` has no
place here, because a context menu keeps no value.

The child keeps its own tap. A photo that opens on a tap goes on doing so, and a hold brings up the
menu instead.

Nothing on the screen says that a context menu is there. Use it for shortcuts, and keep every action
in it reachable some other way.

## What a hold does

1. For the first 0.18 seconds nothing moves, so a tap and a scroll look as they always did.
2. The view starts to grow under the finger. Lift or move now and it settles back.
3. At 0.42 seconds the hold counts: a heavy tick, and the child's own tap no longer runs. Lift from now
   on and the menu opens at once.
4. At 0.78 seconds the page dims, the view lifts to 1.15 times its size, though never by more than 26
   points, and the menu grows out from behind it.

The finger can go on from there: slide onto a row and lift to choose it. Lift on the view and
everything stays open. Pull the open view and it follows a few points. A tap outside, a tap on the
view, Escape or Back closes.

The menu stands 16 points below the view, or above it where there is no room below. A view near an
edge moves in until all of it fits. The timing and the lift are measured on an iPhone 16 Pro.

An open menu closes when the window changes its size or its safe area, as in a rotation.

## Show a different preview

The lifted view is a second copy of the child, built while the first one is hidden. A stateful child
starts there with a fresh state, and a `GlobalKey` inside the child would be in the tree twice. Keep
such state outside the child, or draw the copy yourself with `previewBuilder`.

What `previewBuilder` returns fades in as the view lifts: the same photo with its caption, or the first
lines of a message. It is laid out at the size of the lifted child, so it can't be larger than that.

*Recording: A card with a photo of a mountain lake is held. As it lifts, its caption gains a second line with the height and the water nearby.*

```dart
Widget build(BuildContext context) => GlassContextMenu(
  menuChildren: [
    GlassMenuItem(
      title: 'Directions',
      icon: const Icon(CupertinoIcons.map),
      onPressed: () {},
    ),
    GlassMenuItem(
      title: 'Save for later',
      icon: const Icon(CupertinoIcons.bookmark),
      onPressed: () {},
    ),
  ],
  previewBuilder: (context) => const CampPhoto(
    caption: 'Lake camp\n1,840 m, water nearby',
  ),
  child: const CampPhoto(caption: 'Lake camp'),
);
```

## Open the preview

Give `onPreviewPressed`, and a tap on the lifted view opens what it stands for. Pass the `preview` it
hands you to a `GlassPageRoute` as its `source`:

*Recording: On a phone, a photo in a grid is held and its menu opens. A tap on the photo makes it grow into a full page. The back button sends the page back into its place in the grid.*

```dart
Widget build(BuildContext context) => GlassContextMenu(
  onPreviewPressed: (preview) => Navigator.of(context).push(
    GlassPageRoute<void>(
      source: preview,
      builder: (context) => PlacePage(photo),
    ),
  ),
  menuChildren: [
    GlassMenuItem(
      title: 'Add to a trip',
      icon: const Icon(CupertinoIcons.plus),
      onPressed: () {},
    ),
    GlassMenuItem(
      title: 'Share',
      icon: const Icon(CupertinoIcons.share),
      onPressed: () {},
    ),
  ],
  child: ClipRSuperellipse(
    borderRadius: BorderRadius.circular(22),
    child: Image(
      image: photo.image,
      semanticLabel: photo.name,
      fit: BoxFit.cover,
    ),
  ),
);
```

`image` is in a file beside this one.

The menu and the dimming go at once, and the photo grows into the page. Going back zooms the page into
the child where it stands in the grid. If the callback pushes nothing, the menu closes as usual.

**Note** Without `onPreviewPressed` a tap on the preview closes the menu.

## Give a whole list one menu

`GlassListContextMenu` goes around a list instead of a row. `menuBuilder` gets the ids of the rows
the menu is for: the held row, or every selected row when the held one is among them.

```dart
GlassListContextMenu<String>(
  menuBuilder: (context, ids) => [
    GlassMenuItem(
      title: ids.length == 1 ? 'Delete' : 'Delete ${ids.length} errands',
      destructive: true,
      onPressed: () => remove(ids),
    ),
  ],
  child: errandList,
)
```

A held row lifts without the card behind it, so by itself it is plain text over a dimmed list. Draw the
card's color in the `builder` of the section's style, as the demo on the
[list](widgets/list#give-every-row-a-menu) page does.

## Order of the items

By default the items keep the order you give, below the view or above it. With
`GlassMenuOrder.priority` the first item is always the one nearest the view.

## Mouse and keyboard

A right click opens the menu at once, without lifting the view or dimming the page. The menu stands 16
points below the pointer, or above it where there is no room below. That distance is this package's
own, not a measurement of iPadOS.

*Recording: A right click on a photo of a coast opens a small menu at the pointer. A click elsewhere closes it, and a second right click opens it there.*

```dart
Widget build(BuildContext context) => GlassContextMenu(
  menuChildren: [
    GlassMenuItem(
      title: 'Drop a pin',
      icon: const Icon(CupertinoIcons.map_pin),
      onPressed: () {},
    ),
    GlassMenuItem(
      title: 'Route from here',
      icon: const Icon(CupertinoIcons.arrow_branch),
      onPressed: () {},
    ),
  ],
  child: SizedBox.expand(
    child: Image(
      image: Photo.coast.image,
      semanticLabel: 'The coast from above',
      fit: BoxFit.cover,
    ),
  ),
);
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

From the keyboard, the context menu key or Shift+F10 opens the menu of the focused view. A view with
no control inside gets a Tab stop of its own. If there is a control inside, its stop is the only one,
and Space and Enter stay with it. In the open menu the keys are those of a
[menu](widgets/menu#accessibility).

`statesController` receives `focused`, `hovered` and `pressed`, for a view that wants to show them.

## Accessibility

- **Screen reader.** Every enabled item with an `onPressed` is offered as a custom action on the view,
  without opening the menu. Items of a submenu read with its name, as in "Sort by, Name". Rows of a
  `GlassMenuDeferred` are not known until the menu opens, so they are left out.
- **Reduce Motion.** The view keeps its size and its place. The menu still grows out of it, and closes
  by fading as it slides a little toward the view.
- **Large text and right to left.** As in a [menu](widgets/menu#accessibility).

`semanticLabel` names the menu for a screen reader.

## Make it yours

`style` takes the same `GlassMenuStyle` as a button's menu, with the same builders, and the theme's
style reaches both. The hold keeps its timing: `holdDelay` in `GlassMenuMotionStyle` is only for menus
that open from a button.

To open and close from code, pass a `GlassMenuController`. `onOpen` runs as the menu starts to show
and `onClose` when it has gone.

## Test it

```dart
testWidgets('a held photo can be deleted', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: AlbumPage()));
  await tester.pickGlassContextMenuItem(find.bySemanticsLabel('Dunes'), 'Delete');
  expect(find.bySemanticsLabel('Dunes'), findsNothing);
});
```

`openGlassContextMenu` holds until the menu is open and stops there.

## Reference

- `menuChildren`: `List<GlassMenuEntry>`. The menu's entries.
- `child`: `Widget`. What is held.
- `previewBuilder`: `WidgetBuilder?`. Builds the preview shown while the menu is open, or null for a copy of `child`.
- `controller`: `GlassMenuController?`. Opens and closes the menu from code.
- `onOpen`: `VoidCallback?`. Called when the menu starts to show.
- `onClose`: `VoidCallback?`. Called when the menu has gone.
- `enabled`: `bool`, by default `true`. Whether a hold opens the menu.
- `semanticLabel`: `String?`. What accessibility reads for the menu.
- `order`: `GlassMenuOrder`, by default `GlassMenuOrder.automatic`. How the rows order in a menu that opens above the preview: in their own order by default, as UIKit's context menus keep them.
- `style`: `GlassMenuStyle?`. The look of the menu's rows, over the theme's.
- `onPreviewPressed`: `ValueChanged<MotionSource>?`. Called with the open preview as a source when a tap lands on it, as UIKit calls `willPerformPreviewActionForMenuWith`; null leaves a tap there closing the menu.
- `statesController`: `WidgetStatesController?`. Receives the states of the held view's region: hovered, focused and pressed as input sets them, and any an app sets itself, such as selected, which input leaves; null for the menu's own.
- `focusNode`: `FocusNode?`. The held view's focus: a Tab stop where the context menu key opens the menu; null for the menu's own, which steps aside from traversal while `child` holds a stop of its own.
