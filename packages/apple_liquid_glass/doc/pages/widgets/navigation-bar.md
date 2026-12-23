---
title: Navigation bar
words: AppBar, SliverAppBar, CupertinoNavigationBar, large title, header
names: GlassBackChevron, GlassBarMetrics, GlassNavigationBar, GlassNavigationBarStyle, debugIsGlassBarItem
---

# Navigation bar

The bar at the top of a page. Its title can be large and fold as the page scrolls, and its buttons share capsules of glass that change shape from page to page.

*Recording: A large title folds into the bar as an album scrolls. A tap on Select turns two buttons into one tinted Done, and another tap turns them back.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const AlbumPage({super.key}) extends StatefulWidget {
  @override
  State<AlbumPage> createState() => _AlbumPageState();
}

class _AlbumPageState() extends State<AlbumPage> {
  var _selecting = false;

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('June'),
      trailing: _selecting
          ? [
              GlassBarButton.prominent(
                label: const Text('Done'),
                onPressed: () => setState(() => _selecting = false),
              ),
            ]
          : [
              GlassBarButton(
                icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
                semanticLabel: 'Filter',
                onPressed: () {},
              ),
              GlassBarButton(
                label: const Text('Select'),
                onPressed: () => setState(() => _selecting = true),
              ),
            ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          for (final photo in [Photo.bloom, Photo.coast, Photo.alpine])
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Image(image: photo.image, height: 320, fit: BoxFit.cover),
            ),
        ],
      ),
    ),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## Use it

Pass a `GlassNavigationBar` to the `navigationBar` of a `GlassPageScaffold`. The bar has a title in
the middle and items on both sides:

- `title` stands in the row. `largeTitle` stands below it and folds into it.
- `leading` and `trailing` take [bar items](widgets/bar-items): buttons, menus and spacers.

Items next to each other share one capsule of glass. When the list changes, the capsules change with
it: they split, merge and stretch, and an item that stays moves to its new place. You rebuild with
the new list and the bar works out the rest.

The bar has no background. Its page scrolls under it, so put the page's scroll view in a
`GlassContentScroll`, which gives the bar its edge effect and tells the large title when to fold.

## Pick a title

*Recording: A list switches a notebook's bar between a title in the row, a title with a line under it, a large title, a large title with a line under it and a large title in the row.*

```dart
static const _title = Text('Field notes');
static const _note = Text('31 pages, 4 drawings');

GlassNavigationBar get _bar => switch (_picked) {
  BarTitle.inline => const GlassNavigationBar(title: _title),
  BarTitle.subtitle => const GlassNavigationBar(
    title: _title,
    subtitle: _note,
  ),
  BarTitle.large => const GlassNavigationBar(largeTitle: _title),
  BarTitle.largeSubtitle => const GlassNavigationBar(
    largeTitle: _title,
    largeSubtitle: _note,
  ),
  BarTitle.inBar => const GlassNavigationBar(
    largeTitle: _title,
    largeTitleInBar: true,
  ),
};
```

A large title is 34 point bold and makes the bar 52 points taller. As the page scrolls it slides
under the bar, and a small copy rises into the row. If `title` is null the copy shows the same
words. Pass both when the row needs a shorter name.

- `subtitle` sets a second line under the title in the row. The title shrinks to 15 points to make
  room. Under a large title it shows once that has folded.
- `largeSubtitle` sets one under the large title and makes the bar 19 points taller again.
- `largeTitleInBar` puts the large title in the row, at the leading side, where it takes no extra
  height and does not fold. Use it where height is short. `largeSubtitle` and `titleMenu` don't show
  with it.

The title is centered in the bar while it fits there. When the items on one side reach into the
middle, it moves to the room that is left and truncates. With less than 75 points left a long title
goes away, and only then do [items move into a menu](widgets/bar-items#when-the-room-runs-out). A
page with many items is better off with a large title.

## Move between pages

*Recording: A tap on a message pushes a page. Edit becomes a back button and a flag joins the pencil's capsule. A finger swipes back and the first capsules return.*

```dart
navigationBar: GlassNavigationBar(
  largeTitle: const Text('Inbox'),
  leading: [GlassBarButton(label: const Text('Edit'), onPressed: () {})],
  trailing: [
    GlassBarButton(
      icon: const Icon(CupertinoIcons.square_pencil),
      semanticLabel: 'New message',
      onPressed: () {},
    ),
  ],
),
```

Pages pushed as a `GlassPageRoute` on one navigator share one bar. During a push the pages slide and
the bar stays: capsules turn into the next page's capsules and an item both pages have keeps its
place. During a swipe back they lean toward the page below as the finger moves, and finish when it
lets go.

A page without a navigation bar slides the shared bar away with the page that has it. On any other
route a bar belongs to its page and slides with it.

A `GlassPageRoute` has one bar to give. Two scaffolds on it fill the same one, and the items of one
of them vanish: [Page scaffold](widgets/page-scaffold#use-it) says what to use instead.

### The back button

The bar adds a back button when the page right below is a `GlassPageRoute` too. Set
`automaticallyImplyLeading` to false to leave it out, or pass your own `leading`, which replaces it.
To show both, set `leadingSupplementsBackButton`.

Over any other page there is no back button, and that includes the `home` of a `MaterialApp` or a
`CupertinoApp`, which is a route of theirs. A swipe from the edge still goes back. Put the button in
yourself, with the stock chevron, until the page below has moved to `GlassPageRoute`:

```dart
GlassNavigationBar(
  title: const Text('Playback'),
  leading: [
    GlassBarButton(
      icon: const GlassBackChevron(),
      semanticLabel: GlassLocalizations.of(context).backButtonLabel,
      onPressed: () => Navigator.maybePop(context),
    ),
  ],
)
```

The automatic button is a chevron, and a screen reader hears the title of the page below: its bar's
title if that is a plain `Text`, or the `title` of its route. Pass `previousPageTitle` to name it
yourself and show the words beside the chevron, up to 250 points of them. `backButtonDisplayMode`
changes both:

- `GlassBackButtonDisplayMode.title`, the default, works as above.
- `GlassBackButtonDisplayMode.generic` and `GlassBackButtonDisplayMode.minimal` show the chevron
  alone and read as "Back". Use one when the page below has a title that helps nobody, such as a
  file name. There is no difference between the two.

## Open a menu from the title

*Recording: A tap on a document's title opens a menu with Rename, Move and Print.*

```dart
Widget build(BuildContext context) => GlassPageScaffold(
  backgroundColor: GlassColors.systemGroupedBackground,
  navigationBar: GlassNavigationBar(
    title: const Text('Lease 2027'),
    titleMenu: [
      GlassMenuItem(
        title: 'Rename',
        icon: const Icon(CupertinoIcons.pencil),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: 'Move',
        icon: const Icon(CupertinoIcons.folder),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: 'Print',
        icon: const Icon(CupertinoIcons.printer),
        onPressed: () {},
      ),
    ],
    trailing: [
      GlassBarButton(
        icon: const Icon(CupertinoIcons.share),
        semanticLabel: 'Share',
        onPressed: () {},
      ),
    ],
  ),
  child: const GlassContentScroll(child: Paper()),
);
```

`titleMenu` puts a small chevron after the title and opens a menu from both. Use it for what concerns
the whole document: rename, move, duplicate. When the bar has no room left for the title, the entries
move to the top of the overflow menu. Under a large title the menu opens once that has folded, from
the title in the row.

## Put a control in the middle

*Recording: A chat's bar has a capsule in the middle with a portrait and a name.*

```dart
navigationBar: GlassNavigationBar(
  title: const Text('Mira'),
  titleItem: GlassBarItem.custom(
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 8,
      children: [
        ClipOval(
          child: Image(
            image: Photo.bloom.image,
            width: 32,
            height: 32,
            fit: BoxFit.cover,
          ),
        ),
        const Flexible(child: Text('Mira', maxLines: 1)),
      ],
    ),
  ),
  leading: [
    GlassBarButton(
      icon: const GlassBackChevron(),
      semanticLabel: 'Back',
      onPressed: () {},
    ),
  ],
  trailing: [
    GlassBarButton(
      icon: const Icon(CupertinoIcons.video_camera),
      semanticLabel: 'Call',
      onPressed: () {},
    ),
  ],
),
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

`titleItem` takes a bar item in place of the title and gives it the room between the sides, at least
75 points: when that gets short, the items beside it move into a menu first. Pass `title` too, since
the back button of the next page is named after it. The bar asserts if you combine it with
`titleMenu` or `largeTitleInBar`.

## Search in the bar

*Recording: A tap on the search field under a large title moves the field to the top of the page. Typing filters the list, and the close button brings the title back.*

```dart
final _query = TextEditingController();

@override
void dispose() {
  _query.dispose();
  super.dispose();
}

@override
Widget build(BuildContext context) => GlassPageScaffold(
  backgroundColor: GlassColors.systemGroupedBackground,
  navigationBar: GlassNavigationBar(
    largeTitle: const Text('Plants'),
    searchField: GlassSearchField(
      controller: _query,
      placeholder: 'Search plants',
    ),
    trailing: [
      GlassBarButton(
        icon: const Icon(CupertinoIcons.plus),
        semanticLabel: 'Add a plant',
        onPressed: () {},
      ),
    ],
  ),
  child: GlassContentScroll(
    child: ListenableBuilder(
      listenable: _query,
      builder: (context, _) => ListView(
        children: [
          for (final (name, water) in _plants)
            if (name.toLowerCase().contains(_query.text.toLowerCase()))
              GlassListRow(title: Text(name), subtitle: Text(water)),
        ],
      ),
    ),
  ),
);
```

`searchField` places a `GlassSearchField` under the title. On scroll the field folds first, then the
large title. When the field takes focus, the page rises, the field takes the bar's place and a close
button slides in beside it. The close button and Escape clear the field and end the search. A tap
elsewhere doesn't.

Give the field a `GlassSearchController` in place of a plain controller to open and close the search
from code, with `GlassSearchController.openView` and `GlassSearchController.closeView`.

For search at the bottom of the page, use the [toolbar's](widgets/toolbar#search-from-the-bottom).

## Fly a page's glass into the bar

*Recording: A card with a timer at the bottom of a recipe flies up into the bar and becomes a small button. A tap sends it back.*

```dart
Widget build(BuildContext context) => GlassPageScaffold(
  backgroundColor: GlassColors.systemGroupedBackground,
  navigationBar: GlassNavigationBar(
    title: const Text('Cacio e pepe'),
    trailing: [
      if (_docked)
        GlassBarButton(
          key: const ValueKey(#timer),
          label: const Text('8:40'),
          semanticLabel: 'Pasta timer, 8 minutes 40',
          onPressed: () => setState(() => _docked = false),
        ),
    ],
  ),
  child: Builder(
    builder: (context) => Stack(
      fit: StackFit.expand,
      children: [
        const Steps(_steps),
        if (!_docked)
          Align(
            alignment: const Alignment(0, 0.8),
            child: GlassIsland(
              id: #timer,
              namespace: GlassNavigationBar.maybeNamespaceOf(context),
              shape: const LiquidRoundedSuperellipse(radius: 34),
              child: TimerCard(onDock: () => setState(() => _docked = true)),
            ),
          ),
      ],
    ),
  ),
);
```

A `GlassIsland` on the page can turn into a bar item. Give the island an `id` and the bar's namespace
from `GlassNavigationBar.maybeNamespaceOf`, and give the item a `ValueKey` of the same `id`. In the
build where one leaves and the other arrives, the glass travels between them.

The item has to stand alone in its capsule. A `titleItem` works too. The page has to be a
`GlassPageRoute`: on any other route the namespace is null and nothing travels.

## Make it yours

As iOS draws it:

```dart
navigationBar: GlassNavigationBar(
  largeTitle: const Text('Concerts'),
  trailing: [
    GlassBarButton(
      icon: const Icon(CupertinoIcons.search),
      semanticLabel: 'Search',
      onPressed: () {},
    ),
    GlassBarButton.prominent(
      icon: const Icon(CupertinoIcons.ticket),
      semanticLabel: 'My tickets',
      onPressed: () {},
    ),
  ],
),
```

Style:

```dart
navigationBar: GlassNavigationBar(
  style: GlassNavigationBar.styleFrom(
    foregroundColor: const GlassDynamicColor.withBrightness(
      color: Color(0xFF7A1E3A),
      darkColor: Color(0xFFFFC2D1),
    ),
    largeTitleTextStyle: const TextStyle(
      fontSize: 38,
      fontWeight: FontWeight.w300,
      letterSpacing: -1,
    ),
    glass: const Glass.regular(tint: Color(0x40E0446E)),
    prominentColor: const Color(0xFFC2185B),
  ),
  largeTitle: const Text('Concerts'),
  trailing: [
    GlassBarButton(
      icon: const Icon(CupertinoIcons.search),
      semanticLabel: 'Search',
      onPressed: () {},
    ),
    GlassBarButton.prominent(
      icon: const Icon(CupertinoIcons.ticket),
      semanticLabel: 'My tickets',
      onPressed: () {},
    ),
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

`GlassNavigationBar.styleFrom` builds a `GlassNavigationBarStyle` from plain colors. Fields you leave
out come from the theme. Set the style in `GlassThemeData.styles` to change every bar of an app.

The titles take their color from `foregroundColor`, like the items. A color inside
`titleTextStyle` or `largeTitleTextStyle` does nothing. For a title in another color than the items,
color the `Text` you pass.

- `brightness`: `Brightness?`. Whether the bar draws as it does in light or in dark, whatever its page does: its titles, its items and their glass, its search field and its menus (SwiftUI `toolbarColorScheme`); the page's by default.
- `backgroundColor`: `Color?`. A fill behind the bar (UIKit `backgroundColor` of the bar's appearance), which in a `GlassPageScaffold` reaches the top of the page, under the status bar; none by default, as iOS 27's bar shows the content under it through its edge effect.
- `foregroundColor`: `Color?`. The color of the titles; the label of `GlassTheme.colorsOf` by default.
- `titleTextStyle`: `TextStyle?`. The inline title's style: 17 points semibold by default.
- `largeTitleTextStyle`: `TextStyle?`. The large title's style: 34 points bold by default.
- `itemStyle`: `GlassBarItemStyle?`. The look of the bar's items.
- `metrics`: `GlassBarMetrics?`. The geometry of the bar's capsules and buttons; null for the window's, `GlassBarMetrics.navigation` or iPhone Duo's `GlassBarMetrics.tallNavigation` (`GlassNavigationBar.metricsOf`).
- `glass`: `Glass?`. The glass of the bar's capsules; regular by default. Its tint fills every capsule; a prominent item's capsule keeps its own tint on the same glass.

`brightness` draws the bar dark or light on its own, for a page whose top is a dark photo. If the
page under it is light, give it a `backgroundColor` too, which reaches up under the status bar. The
clock and the battery beside it stay as your app set them: change those with Flutter's
`SystemUiOverlayStyle`.

`itemBuilder` draws the inside of each button. It keeps the capsule, the touch, the keys and the
morph. [Bar items](widgets/bar-items#draw-them-yourself) shows how.

For a bar with nothing in common with this one, pass any `PreferredSizeWidget` to the scaffold's
`navigationBar`.

### Sizes

*Recording: A navigation bar and a toolbar with their sizes drawn on: capsules, gaps, side insets and distances from the edges.*

`GlassBarMetrics` holds the sizes of capsules and items. The bar picks a set for the device:
`GlassBarMetrics.navigation`, or `GlassBarMetrics.tallNavigation` on iPhone Duo. Pass changed ones in
the style, starting from a stock set:

```dart
GlassNavigationBar.styleFrom(
  metrics: GlassBarMetrics.navigation.copyWith(iconSize: 20, buttonGap: 20),
)
```

- `capsuleHeight`: `double`. The height of a capsule; no capsule is narrower.
- `buttonHeight`: `double`. The height of a button inside its capsule.
- `capsulePadding`: `double`. The space between a capsule's edge and its first and last buttons.
- `buttonGap`: `double`. The space between two buttons of one capsule.
- `labelPadding`: `double`. The space on each side of a button's label.
- `iconPadding`: `double`. The space on each side of a button's icon.
- `iconSize`: `double`. The box icons are laid out in: a lone icon's capsule is round, the button `iconSize` plus twice `iconPadding` wide.
- `groupGap`: `double`. The space between two capsules of one run.
- `backChevronInset`: `double`. The space between a back button's leading edge and its chevron.
- `backChevronWidth`: `double`. The width of the back chevron.
- `backChevronGap`: `double`. The space between the back chevron and its label.
- `backTrailingPadding`: `double`. The space after the back button's label.
- `loneIconHugsGlyph`: `bool`. Whether a lone icon's capsule stays round while its glyph fits its button, and a wider glyph widens it unpadded: true for navigation bars.
- `selectedIndicatorOutset`: `double`. How far a selected item's capsule stands past its glyph at each side.
- `selectedIndicatorHeight`: `double`. The height of a selected item's capsule.
- `badgeOffset`: `Offset`. Where a badge's center stands from its glyph's trailing top corner: [`Offset.dx`](https://api.flutter.dev/flutter/dart-ui/Offset/dx.html) past the trailing edge, [`Offset.dy`](https://api.flutter.dev/flutter/dart-ui/Offset/dy.html) above the top.
- `titleItemMinWidth`: `double`. The narrowest a navigation bar's title item gets before the bar's buttons have all folded into its overflow menu.
- `minButtonWidth`: `double`. The narrowest a button gets: as wide as a lone icon's.

`capsuleHeight` changes the glass, and the row keeps its height. To line up a control of your own
with the bar, ask the bar for its measures instead of copying numbers:

- `GlassNavigationBar.heightOf` gives the height of the row: 54 points, 58 on iPhone Duo.
- `GlassNavigationBar.sideInsetOf` gives the distance from the side of the page: 16 points, 20 on
  iPhone Duo and on phones wider than 402 points in portrait, 10 in an iPad or desktop window
  [wide enough to be regular](guide/environment).
- `GlassNavigationBar.itemPaddingOf` gives the insets of the items, for a widget that should stand
  where they do.
- `GlassNavigationBar.metricsOf` gives the metrics in use.

## Accessibility

- **Screen reader.** The title is a heading. Each item is one node over its 44 point target, and the
  bar reads before the page.
- **Keys.** Tab stops at each item in reading order and the arrow keys move between neighbors. Space
  and Enter press it. Command-[ goes back on iOS and macOS, Alt-Left elsewhere, also where your own
  `leading` stands in for the back button. With `automaticallyImplyLeading` false, or over a page
  that isn't a `GlassPageRoute`, the key does nothing.
- **Larger text.** The title and the labels grow with the system's text size until 17 point text is
  21 points, then stop, so the bar keeps its height. A large title doesn't grow, and one in the row
  grows from 34 points to 38 at most.
- **Right to left.** Leading is on the right, the chevron points right and the back swipe starts at
  the right edge.
- **Reduce Motion.** Titles swap at once.

## Test it

Find an item by its key, and drive the page's own back swipe:

```dart
testWidgets('a swipe goes back to the inbox', (tester) async {
  GlassTestWindows.iPhone.apply(tester);
  await tester.pumpWidget(const GlassTestApp(home: InboxPage()));
  await tester.tap(find.text('Mira'));
  await tester.settleMotion();
  await tester.swipeGlassPageBack();
  expect(find.text('Library'), findsOneWidget);
});
```

`popGlassPage` presses the back button, and `startGlassPageBackSwipe` stops a swipe halfway, for a
golden of two bars in between.

## Reference

- `leading`: `List<GlassBarEntry>`, by default `const []`. The capsules at the leading edge; when not empty they replace the back button (UIKit `leftBarButtonItems`).
- `title`: `Widget?`. The inline title; `largeTitle` when null.
- `subtitle`: `Widget?`. The line under the inline title, or null for none (UIKit `UINavigationItem.subtitle`): the title turns 15 points semibold over the subtitle in 12 points regular secondary label, the two lines touching and centered as one block where the title alone stands.
- `titleMenu`: `List<GlassMenuEntry>?`. The menu the inline title opens, or null for none (UIKit `titleMenuProvider`, SwiftUI `toolbarTitleMenu`).
- `titleItem`: `GlassBarItem?`. A capsule in the row in place of the inline title, or null for none: a `GlassBarItem.custom` for content of the app's own, such as a portrait beside a name or a field, or a button with a label, a tap and a menu, whose press lifts the capsule.
- `largeTitle`: `Widget?`. The large title under the row, or null for an inline title only.
- `largeTitleInBar`: `bool`, by default `false`. Whether the `largeTitle` stands in the row itself, as UIKit's `largeTitleDisplayMode = .inline` draws it: 34 points bold from the leading side, past the leading items, its top 11.67 below the row's, with no large title area under the row and nothing that scrolls away; at the accessibility text sizes it grows to 38 points at most.
- `largeSubtitle`: `Widget?`. The line under the `largeTitle`, or null for none (UIKit `UINavigationItem.largeSubtitle`): 11 points medium in the secondary label color, its top 38.33 below the large title's, which keeps its 34 points; the bar grows by 19.33 points more.
- `trailing`: `List<GlassBarEntry>`, by default `const []`. The capsules at the trailing edge (UIKit `rightBarButtonItems`).
- `automaticallyImplyLeading`: `bool`, by default `true`. Whether the page gets a back button when `leading` is empty and a glass page lies below (UIKit `hidesBackButton` false).
- `leadingSupplementsBackButton`: `bool`, by default `false`. Whether `leading` stands after the back button, in capsules of its own, rather than in its place (UIKit `leftItemsSupplementBackButton`, false by default).
- `previousPageTitle`: `String?`. The back button's name for the page below, shown beside its chevron in the `GlassBackButtonDisplayMode.title` mode; without it the chevron shows alone and assistive technology reads the page below's title.
- `backButtonDisplayMode`: `GlassBackButtonDisplayMode`, by default `GlassBackButtonDisplayMode.title`. How the back button names the page below.
- `searchField`: `Widget?`. A `GlassSearchField` stacked under the titles, or null for none.
- `style`: `GlassNavigationBarStyle?`. The look, over the theme's.
- `itemBuilder`: `GlassBarItemBuilder?`. Builds each button's content in place of the glyph or label the bar draws; the bar keeps the capsule, the input, the menu and what screen readers hear. Null draws the bar's own.

- GlassBackChevron: The chevron of a back button as a bar item's icon, in the icon theme's color and pointing to the leading edge, for an item that goes back where the bar gives no back button, such as the first page of a column's navigator:
- GlassBarMetrics: The geometry of a bar's glass buttons, in points.
- GlassNavigationBar: An iOS 27 navigation bar: a title and glass capsules of buttons at the top of a page, with an optional large title.
- GlassNavigationBarStyle: The look of a `GlassNavigationBar`.
- debugIsGlassBarItem: Whether `widget` is what a bar draws the item of `key` (`GlassBarItem.key`) with, the first item of that key on its bar: how a test finds a bar item, as `find.glassBarItem` of `apple_liquid_glass_test` does.
