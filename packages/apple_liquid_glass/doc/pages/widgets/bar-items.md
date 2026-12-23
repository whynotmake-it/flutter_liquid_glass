---
title: Bar items
names: GlassBackButtonDisplayMode, GlassBarButton, GlassBarCustomItem, GlassBarEntry, GlassBarItem, GlassBarItemBuilder, GlassBarItemDetails, GlassBarItemPriority, GlassBarItemStyle, GlassBarSearchItem, GlassBarSpacer
---

# Bar items

The buttons, menus, spacers and custom controls that go into a navigation bar or a toolbar, and the rules by which they share glass.

*Recording: A tap on a filter lights it up and shortens a list of tasks. A tap on the ellipsis turns its capsule into a menu.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const TasksPage({super.key}) extends StatefulWidget {
  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState() extends State<TasksPage> {
  static const _tasks = [
    ('Bleed the radiators', true),
    ('Call the ferry office', false),
    ('Return the ladder to Jonas', true),
    ('Sharpen the bread knife', false),
    ('Descale the kettle', false),
    ('Book the vet', true),
    ('Find the other glove', false),
  ];

  var _dueOnly = false;

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Tasks'),
      trailing: [
        GlassBarButton(
          key: const ValueKey('filter'),
          icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
          semanticLabel: 'Due today',
          selected: _dueOnly,
          onPressed: () => setState(() => _dueOnly = !_dueOnly),
        ),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.ellipsis),
          semanticLabel: 'More',
          menuChildren: [
            GlassMenuItem(
              title: 'Sort by date',
              icon: const Icon(CupertinoIcons.calendar),
              onPressed: () {},
            ),
            GlassMenuItem(
              title: 'Share the list',
              icon: const Icon(CupertinoIcons.share),
              onPressed: () {},
            ),
            GlassMenuItem(
              title: 'Delete done',
              icon: const Icon(CupertinoIcons.trash),
              destructive: true,
              onPressed: () {},
            ),
          ],
        ),
        const GlassBarSpacer(),
        GlassBarButton.prominent(
          icon: const Icon(CupertinoIcons.plus),
          semanticLabel: 'New task',
          onPressed: () {},
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          Image(image: Photo.bloom.image, height: 170, fit: BoxFit.cover),
          for (final (task, due) in _tasks)
            if (due || !_dueOnly)
              GlassListRow(
                title: Text(task),
                detail: due ? const Text('Today') : null,
              ),
        ],
      ),
    ),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## Use them

`GlassNavigationBar.leading`, `GlassNavigationBar.trailing` and `GlassToolbar.items` all take a list
of `GlassBarEntry`:

- GlassBarItem: An item of a bar: a button (`GlassBarButton`), plain or prominent, or custom content (`GlassBarCustomItem`).
- GlassBarSpacer: A break between capsules.

Most entries are a `GlassBarButton`. Give it an `icon` or a `label`, an `onPressed`, and a
`semanticLabel` when there is only an icon. `GlassBarItem(...)` is another way to write the same
button.

- `selected` puts the glyph on a tinted capsule, for a filter or a mode that is on.
- `badge` puts a `GlassBadge` on the corner of the glyph.
- `tint` colors one glyph or label. On a selected or prominent item it colors the capsule.
- `onPressed: null` disables the button, unless it has a menu to open.

## Share a capsule or not

*Recording: A bar with bold and italic in one capsule, a link in its own, a round portrait without glass and a tinted send button.*

```dart
Widget build(BuildContext context) => GlassPageScaffold(
  navigationBar: GlassNavigationBar(
    leading: [
      _button(CupertinoIcons.bold, 'Bold'),
      _button(CupertinoIcons.italic, 'Italic'),
      const GlassBarSpacer(),
      _button(CupertinoIcons.link, 'Link'),
    ],
    trailing: [
      GlassBarItem.custom(
        sharesBackground: false,
        child: ClipOval(
          child: Image(
            image: Photo.bloom.image,
            width: 34,
            height: 34,
            fit: BoxFit.cover,
          ),
        ),
      ),
      GlassBarButton.prominent(
        icon: const Icon(CupertinoIcons.arrow_up),
        semanticLabel: 'Send',
        onPressed: () {},
      ),
    ],
  ),
  child: Image(image: Photo.alpine.image, fit: BoxFit.cover),
);
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

Neighbors share one capsule. These things break it:

- A `GlassBarSpacer` between them. In a toolbar, `GlassBarSpacer.flexible` also takes the free room.
- `GlassBarButton.prominent`, which has a tinted capsule of its own. Use it for the one action the
  page is for.
- `sharesBackground: false`, which draws the item with no glass at all, as the portrait above.

Group what belongs together, such as undo and redo. An action that ends something, such as Done,
stands alone.

## Open a menu

*Recording: A tap on the albums button turns its capsule into a menu of photos. Holding the skip button opens a menu of its own.*

```dart
toolbar: GlassToolbar(
  items: [
    GlassBarButton(
      icon: const Icon(CupertinoIcons.square_stack),
      semanticLabel: 'Albums',
      menuChildren: [
        for (final MapEntry(key: photo, value: name) in _albums.entries)
          GlassMenuItem(
            title: name,
            state: photo == _photo
                ? GlassMenuItemState.on
                : GlassMenuItemState.off,
            onPressed: () => _show(photo),
          ),
      ],
    ),
    const GlassBarSpacer.flexible(),
    GlassBarButton(
      icon: const Icon(CupertinoIcons.forward_end),
      semanticLabel: 'Next photo',
      onPressed: _next,
      menuChildren: [
        GlassMenuItem(
          title: 'Back to the first',
          icon: const Icon(CupertinoIcons.backward_end),
          onPressed: () => _show(_albums.keys.first),
        ),
        GlassMenuItem(
          title: 'Play as slides',
          icon: const Icon(CupertinoIcons.play),
          onPressed: () {},
        ),
      ],
    ),
  ],
),
```

Pass `menuChildren` and the capsule grows into a [menu](widgets/menu). Without `onPressed` a tap
opens it. With `onPressed` the tap does the action and a hold opens the menu. A finger can hold, slide
to a row and let go there in one movement. `menuOrder` says which way round the rows run when the
menu opens upward.

## Keep an item through a change

When a bar's list changes, or another page brings its own list, the bar matches items by the first of
these they have:

1. The `key`.
2. The icon, if the item is a plain `Icon`.
3. The label, if it is a plain `Text`.
4. The place in the row.

A matched item glides to its new place with its glass. An unmatched one fades in or out. So two pages
that both have a pencil share it with no work on your side, and an item whose icon changes needs a
`key` to stay itself. Keys, icons and labels count across pages. A place counts only within one.

## When the room runs out

*Recording: A tap on Edit fills a letter's bar with tools. Some stay, the rest wait behind an ellipsis, and a tap opens them as a menu.*

```dart
static final _tools = [
  _tool(CupertinoIcons.bold, 'Bold'),
  _tool(CupertinoIcons.italic, 'Italic'),
  _tool(CupertinoIcons.link, 'Link'),
  _tool(CupertinoIcons.photo, 'Photo'),
  _tool(CupertinoIcons.table, 'Table'),
  _tool(CupertinoIcons.printer, 'Print', GlassBarItemPriority.low),
  _tool(
    CupertinoIcons.arrow_uturn_left,
    'Undo',
    GlassBarItemPriority.high,
  ),
];

@override
Widget build(BuildContext context) => GlassPageScaffold(
  backgroundColor: GlassColors.systemGroupedBackground,
  navigationBar: GlassNavigationBar(
    title: const Text('Letter'),
    trailing: _editing
        ? [
            ..._tools,
            GlassBarButton.prominent(
              icon: const Icon(CupertinoIcons.checkmark),
              semanticLabel: 'Done',
              visibilityPriority: GlassBarItemPriority.high,
              onPressed: _toggle,
            ),
          ]
        : [GlassBarButton(label: const Text('Edit'), onPressed: _toggle)],
  ),
  child: const Letter(),
);
```

In a navigation bar the title gives way first: a long one truncates down to 75 points, then it goes.
Next the trailing items move into a menu behind an ellipsis, one by one, and the leading ones follow
only when that isn't enough, all of them at once. A title with a menu and a `titleItem` hold their
place longer: items leave before they do. A [toolbar](widgets/toolbar#space-the-items-out) has an
order of its own.

`visibilityPriority` says which of the items goes first, in a navigation bar and in a toolbar. Those
with `GlassBarItemPriority.low` leave first and those with `GlassBarItemPriority.high` last. Between
equals the one nearest the start of the row stays. Give a Done button high priority, so nobody has to
look for it in a menu.

Each item becomes a row with its icon and its `semanticLabel`, or its label. An item with neither gets a
row without words. One with a menu becomes a submenu. Change the row with `menuRepresentation`. A
custom item has no row until you give it one, so without it the item is gone while the bar is narrow.

## Put any widget in a bar

*Recording: A toolbar shows a song's cover and name in one capsule and play and skip in another.*

```dart
static final _song = GlassBarItem.custom(
  key: const ValueKey('song'),
  menuRepresentation: const GlassMenuItem(title: 'Aurora, by Lys'),
  child: Padding(
    padding: const EdgeInsets.only(left: 7, right: 16),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        ClipRSuperellipse(
          borderRadius: BorderRadius.circular(10),
          child: Image(
            image: Photo.aurora.image,
            width: 36,
            height: 36,
            fit: BoxFit.cover,
          ),
        ),
        const Text('Aurora'),
      ],
    ),
  ),
);

@override
Widget build(BuildContext context) => GlassPageScaffold(
  toolbar: GlassToolbar(
    items: [
      _song,
      const GlassBarSpacer.flexible(),
      GlassBarButton(
        key: const ValueKey('play'),
        icon: Icon(
          _playing ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
        ),
        semanticLabel: _playing ? 'Pause' : 'Play',
        onPressed: () => setState(() => _playing = !_playing),
      ),
      GlassBarButton(
        icon: const Icon(CupertinoIcons.forward_fill),
        semanticLabel: 'Next song',
        onPressed: () {},
      ),
    ],
  ),
  child: Image(image: Photo.dunes.image, fit: BoxFit.cover),
);
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

`GlassBarItem.custom` makes a `GlassBarCustomItem`: your `child` on a capsule, at its own size and at
most as tall as the bar. The capsule's ends keep 4 points clear in a navigation bar and 5 in a
toolbar, and any other padding is yours to add. When the child changes its width, as a count or a picture
that has loaded does, the capsule takes the new width in the same frame. The bar adds no touch either, so
a control inside works as it does on a page. Give it a `key`, since the bar can't tell what a custom child
is. Without one it fades at every page change.

On a `GlassPageRoute` the child is built in the shared bar, above the page. An inherited widget that
stands inside the page, such as a provider around the scaffold, isn't above the child, and looking it
up there finds nothing. Put it above the navigator, or read the value in the page and pass it in.

In a toolbar, `GlassBarItem.search` makes a `GlassBarSearchItem`. See [search from the
bottom](widgets/toolbar#search-from-the-bottom). A navigation bar asserts on one: it has a
[`searchField`](widgets/navigation-bar#search-in-the-bar) of its own.

## Open a page out of a button

*Recording: A tap on the pencil grows its capsule into a page. A drag down shrinks the page back into the button.*

```dart
final _write = MotionSource();

void _compose() => Navigator.of(context).push(
  GlassPageRoute<void>(
    source: _write,
    builder: (context) => const EntryPage(),
  ),
);

@override
Widget build(BuildContext context) => GlassPageScaffold(
  backgroundColor: GlassColors.systemGroupedBackground,
  navigationBar: const GlassNavigationBar(largeTitle: Text('Journal')),
  toolbar: GlassToolbar(
    items: [
      const GlassBarSpacer.flexible(),
      GlassBarButton(
        icon: const Icon(CupertinoIcons.square_pencil),
        semanticLabel: 'Write',
        zoomSource: _write,
        onPressed: _compose,
      ),
    ],
  ),
  child: const Entries(),
);
```

Give the item a `MotionSource` as its `zoomSource` and pass the same one to `GlassPageRoute`. The page
grows out of the capsule and shrinks back into it. [Page route](widgets/page-route) has the rest,
and a sheet can do the same.

## Make it yours

As iOS draws it:

```dart
toolbar: GlassToolbar(
  items: [
    GlassBarButton(
      icon: const Icon(CupertinoIcons.bag),
      semanticLabel: 'Bags',
      badge: const GlassBadge.count(2),
      onPressed: () {},
    ),
    GlassBarButton(label: const Text('Seat 14A'), onPressed: () {}),
    const GlassBarSpacer.flexible(),
    GlassBarButton.prominent(label: const Text('Board'), onPressed: () {}),
  ],
),
```

Style:

```dart
toolbar: GlassToolbar(
  style: GlassToolbarStyle(
    itemStyle: GlassBarItem.styleFrom(
      foregroundColor: const Color(0xFFFFD9A0),
      prominentColor: const Color(0xFFFF7A1A),
      prominentForegroundColor: const Color(0xFF2A1200),
      textStyle: const TextStyle(fontWeight: FontWeight.w700),
    ),
  ),
  items: [
    GlassBarButton(
      icon: const Icon(CupertinoIcons.bag),
      semanticLabel: 'Bags',
      badge: const GlassBadge.count(2),
      onPressed: () {},
    ),
    GlassBarButton(label: const Text('Seat 14A'), onPressed: () {}),
    const GlassBarSpacer.flexible(),
    GlassBarButton.prominent(label: const Text('Board'), onPressed: () {}),
  ],
),
```

Your parts:

```dart
static const _picked = GlassDynamicColor.withBrightness(
  color: Color(0xFFC92A00),
  darkColor: Color(0xFFFFB340),
);

static Widget _dotted(BuildContext context, GlassBarItemDetails details) {
  final accent = GlassDynamicColor.resolve(_picked, context);
  final on = details.item.selected;
  final pressed = details.states.contains(WidgetState.pressed);
  return SizedBox(
    width: 46,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 4,
      children: [
        AnimatedSlide(
          offset: Offset(0, pressed ? 0.12 : 0),
          duration: const Duration(milliseconds: 140),
          child: IconTheme.merge(
            data: IconThemeData(
              size: 22,
              color: on ? accent : details.foregroundColor,
            ),
            child: details.item.icon!,
          ),
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          width: on ? 16 : 0,
          height: 3,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      ],
    ),
  );
}

@override
Widget build(BuildContext context) => GlassPageScaffold(
  toolbar: GlassToolbar(
    itemBuilder: _dotted,
    items: [
      const GlassBarSpacer.flexible(),
      for (final (index, (icon, label)) in const [
        (CupertinoIcons.map, 'Paths'),
        (CupertinoIcons.drop, 'Water'),
        (CupertinoIcons.wind, 'Wind'),
        (CupertinoIcons.sun_max, 'Sun'),
      ].indexed)
        GlassBarButton(
          icon: Icon(icon),
          semanticLabel: label,
          selected: index == _layer,
          onPressed: () => setState(() => _layer = index),
        ),
      const GlassBarSpacer.flexible(),
    ],
  ),
  child: Image(image: Photo.alpine.image, fit: BoxFit.cover),
);
```

`GlassBarItem.styleFrom` builds a `GlassBarItemStyle`. It goes into the bar's own style, as
`itemStyle`, so one bar's items look alike. A custom item draws itself and takes nothing from it.

- `foregroundColor`: `WidgetStateProperty<Color?>?`. The glyphs and labels of items, resolved against [`WidgetState.disabled`](https://api.flutter.dev/flutter/widgets/WidgetState.html#disabled) for an item without an action.
- `prominentColor`: `Color?`. The capsule of a prominent item; the theme's primary color, then 0x0088FF, by default.
- `prominentForegroundColor`: `Color?`. The glyph and label of a prominent item; by default the color that reads on `prominentColor`, as a prominent glass button's label (`GlassThemeData.primaryContrastingColor`, not measured on a bar), and white on the gray capsule of an item without an action.
- `textStyle`: `TextStyle?`. The labels, over 17 points, medium (semibold when prominent).

To color disabled items apart, pass `styleFrom` a `disabledForegroundColor`. The capsule of a disabled
prominent item is gray, whatever `prominentColor` is.

### Draw them yourself

A `GlassBarItemBuilder` on the bar draws the inside of every button. The bar keeps the capsule, the
morph, the menu, the touch and what a screen reader hears. It calls the builder with a
`GlassBarItemDetails`:

- `item`: `GlassBarButton`. The button.
- `states`: `Set<WidgetState>`. The button's states: pressed, hovered and focused as the bar hears them, disabled without an action or a menu, and selected.
- `foregroundColor`: `Color`. The color the bar draws the button's glyph and label in.
- `child`: `Widget`. The content the bar draws by default: the glyph or label, with the selection and the badge.

`child` is what the bar would have drawn, with its badge and its selected capsule. Wrap it to add to
the stock look, as the [captions of a toolbar](widgets/toolbar#make-it-yours) do, or draw `item.icon`
yourself to replace it, as the dashes above do. The back button and custom items skip the builder.

To follow a button from outside, pass it a `statesController`. The bar writes `pressed`, `hovered`,
`focused`, `disabled` and `selected` into it and never disposes it.

## Accessibility

- **Screen reader.** An item is one button with a target at least 44 points on each side. An icon says
  nothing by itself, so always give it a `semanticLabel`. An item with a menu reads as collapsed or
  expanded. A custom item speaks for itself.
- **Keys.** Tab stops at each item, the arrow keys move between neighbors, Space and Enter press.
  Pass a `focusNode` to move the focus there from code.

## Test it

Give the item a `key` and tap it by that. The test then holds when the icon or the language changes:

```dart
testWidgets('the filter lights up', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: TasksPage()));
  await tester.tapGlassBarItem(const ValueKey('filter'));
  expect(find.text('Call the ferry office'), findsNothing);
});
```

`pickGlassMenuItem` taps the button a finder gives it, picks a row of its menu by the title and waits
for the menu to close. `find.glassBarItem` finds an item by its key.

## Reference

- `icon`: `Widget?`. The icon, drawn at the bar's icon size and color.
- `label`: `Widget?`. The label, drawn in the bar's text style; shown when there is no `icon`.
- `onPressed`: `VoidCallback?`. Called on a tap; null disables the button.
- `semanticLabel`: `String?`. What screen readers announce; the label's text by default.
- `menuChildren`: `List<GlassMenuEntry>?`. The menu of this button: a tap opens it, or a hold when `onPressed` takes the tap.
- `menuOrder`: `GlassMenuOrder`, by default `GlassMenuOrder.automatic`. How `menuChildren` order when the menu opens upward, as from a toolbar (UIKit `preferredMenuElementOrder`).
- `selected`: `bool`, by default `false`. Whether the button shows selected (UIKit `isSelected`): its glyph in white, or the color that reads on the tint, on a capsule of the tint 7 points past the glyph at each side and 35.33 tall. Screen readers hear it.
- `badge`: `Widget?`. A badge on the button, usually a `GlassBadge` (UIKit `UIBarButtonItem.badge`): centered 2.83 points past the glyph's trailing edge and 2.5 above its top, over the capsule's rim.
- `tint`: `Color?`. The color of the button's glyph or label, and of its capsule while `selected`, as UIKit's `tintColor` on an item and SwiftUI's `tint` on a toolbar button; null for the bar's.
- `zoomSource`: `MotionSource?`. The source a `GlassPageRoute` or a sheet zooms out of and back into: the button's capsule, glass and glyphs, as UIKit's `.zoom(sourceBarButtonItemProvider:)` zooms from a bar button; null for none.
- `statesController`: `WidgetStatesController?`. The button's states as it shows, for the app to follow: pressed while a finger holds it, hovered, focused while focus shows, disabled without an action or a menu, and selected while `selected`; in a navigation bar's overflow menu, pressed while its row is highlighted.
- `focusNode`: `FocusNode?`. The node the button takes focus with; null for one of the bar's own.
- `sharesBackground`: `bool`, by default `true`. Whether the item stands in a glass capsule, shared with the items beside it; false stands it alone with no glass of its own, splitting the items around it into capsules of their own, as UIKit's `hidesSharedBackground` and SwiftUI's `sharedBackgroundVisibility` do.
- `visibilityPriority`: `GlassBarItemPriority`, by default `GlassBarItemPriority.normal`. Whether the item keeps its place before others when a navigation bar's trailing side, or a run of a toolbar's items, has no room for them all; one that does not goes into the bar's overflow menu, as its `menuRepresentation`, else a row of its title (its semantic label, else its label's text, else its icon's) and its icon.
- `menuRepresentation`: `GlassMenuEntry?`. The entry the item is in the bar's overflow menu, in place of the row made from its title and icon (UIKit `menuRepresentation`).

- `child`: `Widget`. The content.
- `sharesBackground`: `bool`, by default `true`. Whether the item stands in a glass capsule, shared with the items beside it; false stands it alone with no glass of its own, splitting the items around it into capsules of their own, as UIKit's `hidesSharedBackground` and SwiftUI's `sharedBackgroundVisibility` do.
- `visibilityPriority`: `GlassBarItemPriority`, by default `GlassBarItemPriority.normal`. Whether the item keeps its place before others when a navigation bar's trailing side, or a run of a toolbar's items, has no room for them all; one that does not goes into the bar's overflow menu, as its `menuRepresentation`, else a row of its title (its semantic label, else its label's text, else its icon's) and its icon.
- `menuRepresentation`: `GlassMenuEntry?`. The entry the item is in the bar's overflow menu, in place of the row made from its title and icon (UIKit `menuRepresentation`).

- `controller`: `GlassSearchController`. The search's query and open state.
- `field`: `Widget?`. The field; null for a `GlassSearchField` of `controller`. A `GlassSearchField` given here takes `controller` as its own, and stands on the bar's capsule, whose glass it wears instead of its own.

- `low`: Goes into the menu before the others.
- `normal`: The default.
- `high`: Keeps its place before the others.

- GlassBackButtonDisplayMode: How a back button names the page below.
- GlassBarButton: A button of a bar: an icon or a label, an action and maybe a menu. It shares a glass capsule with the items beside it, or stands in a tinted capsule of its own (`GlassBarButton.prominent`).
- GlassBarCustomItem: Custom content in a bar's capsule, such as a segmented control (UIKit `customView`); its child handles its own input and speaks for itself.
- GlassBarEntry: One entry of a `GlassNavigationBar` side or of a `GlassToolbar`: an item or a spacer.
- GlassBarItem: An item of a bar: a button (`GlassBarButton`), plain or prominent, or custom content (`GlassBarCustomItem`).
- GlassBarItemBuilder: Builds the content of a bar button from `details`: what the bar draws in the button's place in its capsule.
- GlassBarItemDetails: What a bar's item builder builds a button's content from.
- GlassBarItemPriority: Which items keep their place when a bar has no room for them all; the others go into the bar's overflow menu.
- GlassBarItemStyle: The look of a bar's items; a null field leaves it to the default.
- GlassBarSearchItem: A toolbar's search field: iOS 27's bottom search bar, the field filling the room between the items before and after it.
- GlassBarSpacer: A break between capsules.
