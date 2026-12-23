---
title: Toolbar
words: BottomAppBar
names: GlassToolbar, GlassToolbarStyle
---

# Toolbar

Glass capsules at the bottom of a page, for what the page can do now. They change shape as the page changes what it offers, and one of them can be a search field.

*Recording: Three capsules float over a photo. A tap fills the heart, a tap on the sliders turns the capsules into editing tools and a tinted Done, and Done turns them back.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const PhotoPage({super.key}) extends StatefulWidget {
  @override
  State<PhotoPage> createState() => _PhotoPageState();
}

class _PhotoPageState() extends State<PhotoPage> {
  var _liked = false;
  var _editing = false;

  List<GlassBarEntry> get _viewing => [
    GlassBarButton(
      icon: const Icon(CupertinoIcons.share),
      semanticLabel: 'Share',
      onPressed: () {},
    ),
    const GlassBarSpacer.flexible(),
    GlassBarButton(
      key: const ValueKey('like'),
      icon: Icon(_liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart),
      semanticLabel: 'Favorite',
      tint: _liked ? GlassColors.systemPink : null,
      onPressed: () => setState(() => _liked = !_liked),
    ),
    GlassBarButton(
      icon: const Icon(CupertinoIcons.info),
      semanticLabel: 'Details',
      onPressed: () {},
    ),
    GlassBarButton(
      icon: const Icon(CupertinoIcons.slider_horizontal_3),
      semanticLabel: 'Edit',
      onPressed: () => setState(() => _editing = true),
    ),
    const GlassBarSpacer.flexible(),
    GlassBarButton(
      icon: const Icon(CupertinoIcons.trash),
      semanticLabel: 'Delete',
      onPressed: () {},
    ),
  ];

  List<GlassBarEntry> get _tools => [
    GlassBarButton(
      icon: const Icon(CupertinoIcons.crop),
      semanticLabel: 'Crop',
      onPressed: () {},
    ),
    GlassBarButton(
      icon: const Icon(CupertinoIcons.slider_horizontal_3),
      semanticLabel: 'Light',
      onPressed: () {},
    ),
    GlassBarButton(
      icon: const Icon(CupertinoIcons.wand_stars),
      semanticLabel: 'Enhance',
      onPressed: () {},
    ),
    const GlassBarSpacer.flexible(),
    GlassBarButton.prominent(
      label: const Text('Done'),
      onPressed: () => setState(() => _editing = false),
    ),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      style: GlassNavigationBar.styleFrom(brightness: Brightness.dark),
      title: const Text('Big Sur'),
    ),
    toolbar: GlassToolbar(items: _editing ? _tools : _viewing),
    child: Image(image: Photo.coast.image, fit: BoxFit.cover),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## Use it

Pass a `GlassToolbar` to the `toolbar` of a `GlassPageScaffold`. Its `items` run from the leading side
to the trailing one, and each is a [bar item](widgets/bar-items): a button, a menu, a control of
your own, a search field or a spacer.

To change what the toolbar offers, rebuild it with another list. The bar matches old items to new
ones by key, then icon, then label. A match travels to its new place, the rest fade, and the capsules
stretch, split and merge around them. In the demo above the sliders button is in both lists, so it
moves instead of fading.

Give an item a `key` when its icon changes but it stays the same button, like the heart.

The toolbar floats over the content, 28 points from the sides and the bottom of an upright phone. In a
window short in height, such as a phone on its side, it stands 24 points from the bottom, and it moves
up where the system keeps a strip for itself, as Android's navigation buttons do. The scaffold keeps
the last row clear of it. When the keyboard comes up, it covers the toolbar.

Pages pushed as a [`GlassPageRoute`](widgets/page-route) share one toolbar, as they share one
[navigation bar](widgets/navigation-bar#move-between-pages): its capsules turn into the next page's
during the push. So a page has one toolbar. With two scaffolds on one route, the items of one
[vanish](widgets/page-scaffold#use-it).

## Space the items out

*Recording: A segmented control spreads three buttons: one capsule, two capsules side by side, two at the ends, three spread evenly.*

```dart
static final _pen = GlassBarButton(
  icon: const Icon(CupertinoIcons.pencil_outline),
  semanticLabel: 'Pen',
  onPressed: () {},
);
static final _brush = GlassBarButton(
  icon: const Icon(CupertinoIcons.paintbrush),
  semanticLabel: 'Brush',
  onPressed: () {},
);
static final _undo = GlassBarButton(
  icon: const Icon(CupertinoIcons.arrow_uturn_left),
  semanticLabel: 'Undo',
  onPressed: () {},
);

List<GlassBarEntry> get _items => switch (_spread) {
  Spread.together => [_pen, _brush, _undo],
  Spread.apart => [_pen, _brush, const GlassBarSpacer(), _undo],
  Spread.ends => [_pen, _brush, const GlassBarSpacer.flexible(), _undo],
  Spread.even => [
    _pen,
    const GlassBarSpacer.flexible(),
    _brush,
    const GlassBarSpacer.flexible(),
    _undo,
  ],
};
```

Items next to each other share a capsule. A `GlassBarSpacer` between two of them splits it:

- `GlassBarSpacer()` leaves the standard gap of 12 points.
- `GlassBarSpacer.flexible()` pushes what follows it to the far side. Between two of them, the free
  room is divided equally and each group stands in the middle of its part.
- `GlassBarSpacer.fixed()` adds a width of your choice to the gap.

A row too long for the screen loses its middle first: the items between the first and the last
flexible spacer go into a menu behind an ellipsis at the end of the bar, then the trailing ones, then
the leading ones. Within each of the three, an item's `visibilityPriority` decides who goes first, as
in a [navigation bar](widgets/bar-items#when-the-room-runs-out). A search field never goes.

## Switch to selecting

*Recording: A tap on Select tints a Done button in the bar above and turns the record button into Share, a count and Delete. Taps on rows raise the count.*

```dart
GlassNavigationBar get _bar => GlassNavigationBar(
  largeTitle: const Text('Recordings'),
  trailing: [
    if (_selecting)
      GlassBarButton.prominent(label: const Text('Done'), onPressed: _toggle)
    else
      GlassBarButton(label: const Text('Select'), onPressed: _toggle),
  ],
);

GlassToolbar get _toolbar => GlassToolbar(
  items: _selecting
      ? [
          GlassBarButton(
            icon: const Icon(CupertinoIcons.share),
            semanticLabel: 'Share',
            onPressed: _picked.isEmpty ? null : () {},
          ),
          const GlassBarSpacer.flexible(),
          GlassBarItem.custom(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('${_picked.length} selected'),
            ),
          ),
          const GlassBarSpacer.flexible(),
          GlassBarButton(
            icon: const Icon(CupertinoIcons.trash),
            semanticLabel: 'Delete',
            tint: GlassColors.systemRed,
            onPressed: _picked.isEmpty ? null : () {},
          ),
        ]
      : [
          const GlassBarSpacer.flexible(),
          GlassBarButton.prominent(
            icon: const Icon(CupertinoIcons.mic_fill),
            semanticLabel: 'Record',
            onPressed: () {},
          ),
          const GlassBarSpacer.flexible(),
        ],
);

void _toggle() => setState(() {
  _selecting = !_selecting;
  _picked.clear();
});
```

Keep one flag in the page's state and build both bars from it. An item with `onPressed` null is
disabled and dimmed, which suits Share and Delete while nothing is picked. If the page also has a tab
bar, set `hidesTabBar` on the [scaffold](widgets/page-scaffold#hide-the-tab-bar) with the same flag.

## Search from the bottom

*Recording: A tap on the field between two buttons fades them out and widens the field. Typing filters the notes, and the close button brings the buttons back.*

```dart
final _search = GlassSearchController();

@override
void dispose() {
  _search.dispose();
  super.dispose();
}

@override
Widget build(BuildContext context) => GlassPageScaffold(
  backgroundColor: GlassColors.systemGroupedBackground,
  navigationBar: const GlassNavigationBar(largeTitle: Text('Notes')),
  toolbar: GlassToolbar(
    items: [
      GlassBarButton(
        icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
        semanticLabel: 'Filter',
        onPressed: () {},
      ),
      GlassBarItem.search(controller: _search),
      GlassBarButton(
        icon: const Icon(CupertinoIcons.square_pencil),
        semanticLabel: 'New note',
        onPressed: () {},
      ),
    ],
  ),
  child: GlassContentScroll(
    child: ListenableBuilder(
      listenable: _search,
      builder: (context, _) => ListView(
        children: [
          for (final (title, note) in _notes)
            if (title.toLowerCase().contains(_search.text.toLowerCase()))
              GlassListRow(title: Text(title), subtitle: Text(note)),
        ],
      ),
    ),
  ),
);
```

`GlassBarItem.search` puts a search field in the row, on a capsule of its own. It fills the room
between its neighbors. When it takes focus it widens and rises to 10 points above the keyboard, the
other items fade, the navigation bar moves out of the way and a close button arrives. The close
button and Escape clear the text and end the search. A tap elsewhere doesn't, so people can scroll
the results.

The field works on a `GlassSearchController`, which is a `TextEditingController` that also knows
whether the search is open. Listen to it for the query. `GlassSearchController.openView` and
`GlassSearchController.closeView` open and close the search from code.

A toolbar takes one search item. Don't put a `GlassSearchField` into a custom item: the toolbar would
not know that it is a search, and it asserts.

On iOS the field heads for the height the system announces as the keyboard starts to move. On Android
nothing is announced: the field follows the keyboard's height frame by frame, and trails a fast one by
a frame or two, because Flutter reports the height after the system has moved the keyboard.

## Make it yours

As iOS draws it:

```dart
toolbar: GlassToolbar(
  items: [
    GlassBarButton(
      icon: const Icon(CupertinoIcons.map),
      semanticLabel: 'Map',
      onPressed: () {},
    ),
    GlassBarButton(
      icon: const Icon(CupertinoIcons.compass),
      semanticLabel: 'Compass',
      onPressed: () {},
    ),
    const GlassBarSpacer.flexible(),
    GlassBarButton.prominent(
      label: const Text('Start'),
      onPressed: () {},
    ),
  ],
),
```

Style:

```dart
toolbar: GlassToolbar(
  style: GlassToolbar.styleFrom(
    brightness: Brightness.dark,
    glass: const Glass.regular(tint: Color(0x66264D3B)),
    foregroundColor: const Color(0xFFE9F5D8),
    prominentColor: const Color(0xFFC6F26B),
    prominentForegroundColor: const Color(0xFF16301F),
  ),
  items: [
    GlassBarButton(
      icon: const Icon(CupertinoIcons.map),
      semanticLabel: 'Map',
      onPressed: () {},
    ),
    GlassBarButton(
      icon: const Icon(CupertinoIcons.compass),
      semanticLabel: 'Compass',
      onPressed: () {},
    ),
    const GlassBarSpacer.flexible(),
    GlassBarButton.prominent(
      label: const Text('Start'),
      onPressed: () {},
    ),
  ],
),
```

Your parts:

```dart
static Widget _captioned(BuildContext context, GlassBarItemDetails details) {
  final pressed = details.states.contains(WidgetState.pressed);
  return SizedBox(
    width: 74,
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 3,
      children: [
        AnimatedScale(
          scale: pressed ? 1.2 : 1,
          duration: const Duration(milliseconds: 160),
          child: details.child,
        ),
        Text(
          details.item.semanticLabel!,
          style: TextStyle(
            color: details.foregroundColor,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );
}

@override
Widget build(BuildContext context) => GlassPageScaffold(
  toolbar: GlassToolbar(
    itemBuilder: _captioned,
    style: GlassToolbar.styleFrom(
      metrics: GlassBarMetrics.toolbar.copyWith(
        capsuleHeight: 64,
        buttonHeight: 54,
        buttonGap: 2,
      ),
    ),
    items: [
      const GlassBarSpacer.flexible(),
      for (final (icon, label) in const [
        (CupertinoIcons.qrcode, 'Ticket'),
        (CupertinoIcons.map, 'Way there'),
        (CupertinoIcons.person_2, 'Friends'),
      ])
        GlassBarButton(
          icon: Icon(icon),
          semanticLabel: label,
          onPressed: () {},
        ),
      const GlassBarSpacer.flexible(),
    ],
  ),
  child: Image(image: Photo.city.image, fit: BoxFit.cover),
);
```

`GlassToolbar.styleFrom` builds a `GlassToolbarStyle` from plain colors. A `tint` on its `glass` fills
every capsule but the prominent ones, which keep their own.

- `brightness`: `Brightness?`. Whether the toolbar draws as it does in light or in dark, whatever its page does: its items and their glass, its search field and its menus (SwiftUI `toolbarColorScheme`); the page's by default.
- `itemStyle`: `GlassBarItemStyle?`. The look of the toolbar's items and of its search's close button.
- `metrics`: `GlassBarMetrics?`. The geometry of the toolbar's capsules and buttons; null for iOS's, `GlassBarMetrics.toolbar`, or `GlassBarMetrics.compactToolbar` in a window compact in height (`GlassToolbar.metricsOf`).
- `glass`: `Glass?`. The glass of the toolbar's capsules; regular by default. Its tint fills every capsule, as SwiftUI's `toolbarBackground` does; a prominent item's capsule keeps its own tint on the same glass.

`brightness` draws the whole toolbar, its menus and its search field in light or dark, whatever the
page is. Use it over a photo or a map that doesn't follow the theme.

`itemBuilder` draws the inside of each button and leaves the capsule, the touch and the morph to the
bar. The captions in the third panel are one builder for all the items.

### Sizes

`metrics` takes a [`GlassBarMetrics`](widgets/navigation-bar#sizes). The stock set is
`GlassBarMetrics.toolbar`, with capsules 48 points tall. A phone on its side gets
`GlassBarMetrics.compactToolbar`, with 44. The scaffold makes room for the height you set.

To stand a widget of your own above the toolbar, read the page's bottom padding from a context inside
the scaffold's `child`. It ends where the toolbar begins, on every system and at every size:

```dart
Positioned(
  right: GlassToolbar.sideInsetOf(context),
  bottom: MediaQuery.paddingOf(context).bottom + 12,
  child: child,
)
```

To draw something like a toolbar yourself, ask for its measures: `GlassToolbar.heightOf`,
`GlassToolbar.bottomInsetOf`, `GlassToolbar.sideInsetOf` and `GlassToolbar.metricsOf`. They come from
the theme or from the window. A style you gave to one toolbar isn't in them.

## Accessibility

- **Screen reader.** The toolbar reads after the page's content, one node for each item. Give an item
  with only an icon a `semanticLabel`. `closeSemanticLabel` renames the search's close button.
- **Keys.** Tab stops at each item and the arrow keys move between neighbors. Space and Enter press
  it.
- **Leaving items.** An item that is on its way out takes no touch and isn't read.
- **Right to left.** The first item stands at the right.

## Test it

```dart
testWidgets('selecting offers delete', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: RecordingsPage()));
  await tester.tap(find.text('Select'));
  await tester.settleMotion();
  expect(find.bySemanticsLabel('Delete'), findsOneWidget);
});
```

`openGlassSearch` and `closeGlassSearch` drive the search field, and `enterGlassText` types into it.
While capsules change, both the old and the new items are in the tree, so call `settleMotion` before
you look for one.

## Reference

- `items`: `List<GlassBarEntry>`. The capsules' items, leading to trailing.
- `style`: `GlassToolbarStyle?`. The look of this toolbar, over the theme's `GlassToolbarStyle`.
- `itemBuilder`: `GlassBarItemBuilder?`. Builds each button's content in place of the glyph or label the bar draws; the bar keeps the capsule, the input, the menu and what screen readers hear. Null draws the bar's own.
- `closeSemanticLabel`: `String?`. What accessibility reads for the search's close button; the localized "Close" when null.

- GlassToolbar: An iOS 27 toolbar: glass capsules floating over the bottom of the screen.
- GlassToolbarStyle: The look of a `GlassToolbar`.
