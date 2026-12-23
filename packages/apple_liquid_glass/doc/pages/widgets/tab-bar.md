---
title: Tab bar
words: NavigationBar, BottomNavigationBar, CupertinoTabBar, bottom bar
names: GlassTabAccessoryPlacement, GlassTabBar, GlassTabBarAccessoryBuilder, GlassTabBarAccessoryDetails, GlassTabBarAction, GlassTabBarCustomTrailing, GlassTabBarMinimizeBehavior, GlassTabBarSearch, GlassTabBarStyle, GlassTabBarTrailing, GlassTabBarTrailingBuilder, GlassTabBarTrailingDetails, GlassTabDestination
---

# Tab bar

Two to five tabs on a floating bar of glass. A finger lifts the lens off the selected tab and slides it over the others.

*Recording: A finger holds the first of four tabs. The lens lifts into clear glass, slides over the tabs to the third and settles there, and the page of photos changes.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const TravelApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    tabs: [
      GlassTab(
        id: 'explore',
        icon: const Icon(CupertinoIcons.compass),
        selectedIcon: const Icon(CupertinoIcons.compass_fill),
        label: const Text('Explore'),
        builder: (context) => const PhotoFeed([
          (Photo.coast, 'Cala Morell'),
          (Photo.bloom, 'Tulip fields'),
          (Photo.aurora, 'Northern lights'),
        ]),
      ),
      GlassTab(
        id: 'trips',
        icon: const Icon(CupertinoIcons.airplane),
        label: const Text('Trips'),
        builder: (context) => const PhotoFeed([
          (Photo.alpine, 'Lake Louise'),
          (Photo.dunes, 'Erg Chebbi'),
          (Photo.city, 'Osaka'),
        ]),
      ),
      GlassTab(
        id: 'saved',
        icon: const Icon(CupertinoIcons.heart),
        selectedIcon: const Icon(CupertinoIcons.heart_fill),
        label: const Text('Saved'),
        builder: (context) => const PhotoFeed([
          (Photo.dunes, 'Erg Chebbi'),
          (Photo.coast, 'Cala Morell'),
          (Photo.alpine, 'Lake Louise'),
        ]),
      ),
      GlassTab(
        id: 'you',
        icon: const Icon(CupertinoIcons.person),
        selectedIcon: const Icon(CupertinoIcons.person_fill),
        label: const Text('You'),
        builder: (context) => const PhotoFeed([
          (Photo.aurora, 'Northern lights'),
          (Photo.city, 'Osaka'),
          (Photo.bloom, 'Tulip fields'),
        ]),
      ),
    ],
  );
}

class const PhotoFeed(final List<(Photo, String)> places, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    child: GlassContentScroll(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          for (final (photo, name) in places)
            Container(
              height: 440,
              padding: const EdgeInsets.all(20),
              alignment: Alignment.bottomLeft,
              decoration: BoxDecoration(
                image: DecorationImage(image: photo.image, fit: BoxFit.cover),
              ),
              child: Text(
                name,
                style: const TextStyle(
                  color: Color(0xFFFFFFFF),
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                  shadows: [Shadow(blurRadius: 24)],
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## Use it

Most apps never build the bar themselves. `GlassTabScaffold` takes your tabs, floats a
`GlassTabBar` over them and shows the selected tab's page. The parameters on this page are the
scaffold's too, under the same name unless a section says otherwise. The scaffold's own page is
[Tabs and sidebar](widgets/tab-scaffold).

On its own, `GlassTabBar` holds no state. You pass the selected index and set it again when the bar
calls you:

```dart
GlassTabBar(
  selectedIndex: tab,
  onDestinationSelected: (index) => setState(() => tab = index),
  destinations: const [
    GlassTabDestination(
      icon: Icon(CupertinoIcons.house),
      selectedIcon: Icon(CupertinoIcons.house_fill),
      label: Text('Home'),
    ),
    GlassTabDestination(
      icon: Icon(CupertinoIcons.gear),
      label: Text('Settings'),
    ),
  ],
)
```

- A `GlassTabDestination` is an `icon` over a `label`. `selectedIcon` is the glyph the lens shows,
  usually the filled one.
- `onDestinationSelected` runs for every selection, the selected tab's too. That second tap is where
  an app scrolls its content back to the top. Pass null and the bar is disabled.
- If you don't pass the new index back, the lens returns to the tab it has.

If your app keeps its own pages, a router's shell or a page view, float the bar over them with a
[`GlassFloatingTabBar`](widgets/floating-tab-bar). It gives the pages the room to scroll clear of
the bar.

**Icons are built several times** The bar draws each tab more than once in the same frame: under the lens, inside it and over it. An
icon with a `GlobalKey`, or with state only one copy may hold, throws or falls out of step.

## What a finger can do

*Recording: Close up: the lens lifts off the first of three tabs, bends the glyphs and the photo at its rim into colored fringes, and slides to the last.*

A tap moves the lens to a tab when the finger leaves. A finger that stays down lifts the lens: the
plate under the selected tab turns into clear glass, larger than the tab. Slide, and it follows.
Inside it the tabs show in their selected colors and icons, and its rim bends them and parts their
colors. The whole bar swells a little under the finger and a glow follows it. The tab under the lens
is selected when the finger lets go, so a page changes once per drag.

`enabled: false` on a destination keeps the tab in place and makes it unselectable. It looks like the
others, as on iOS: a finger on it swells the bar and the lens stays where it is.

## How large it is

On a phone the bar is 62 points tall, with 24 point glyphs over 10 point titles. With two or three
tabs it is only as wide as its widest title asks and stands in the middle. With four or more it spans
the width, and so does a bar that carries an [accessory](#keep-a-player-above-it). With a circle
beside it, such as a [search](#open-a-search), a bar of two tabs moves to the leading side and one of
three takes the room the circle leaves.

The widget draws no margin. The 21 points at the sides and below the bar come from the scaffold or
the `GlassFloatingTabBar` that floats it, so a bar you place yourself needs a `Padding`.

A title stays on one line. One that is too wide first draws its letters closer, by up to 1.2 points,
and after that ends in an ellipsis. The text size setting and Bold Text change neither the titles nor
the bar.

Where the window is wide, the bar is too. Titles stand beside their glyphs, the bar is 44 points
tall, and it hugs its tabs in the middle of the window:

*Recording: A wide window with a photo of mountains. The bar at the bottom shows glyphs beside titles; a finger drags its lens to the last tab and back.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const Atlas({super.key}) extends StatelessWidget {
  static const _tabs = [
    ('Mountains', CupertinoIcons.triangle, Photo.alpine),
    ('Deserts', CupertinoIcons.sun_max, Photo.dunes),
    ('Gardens', CupertinoIcons.tree, Photo.bloom),
    ('Coasts', CupertinoIcons.drop, Photo.coast),
  ];

  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    tabs: [
      for (final (name, glyph, photo) in _tabs)
        GlassTab(
          id: name,
          icon: Icon(glyph),
          label: Text(name),
          builder: (context) => Image(
            image: photo.image,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
          ),
        ),
    ],
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

A window gets this bar from 668 points of width, and so does an iPhone held sideways.
`GlassTabBar.metricsOf` gives the sizes of a bar at your context: `GlassTabBarMetrics.compact`,
`GlassTabBarMetrics.wide`, or [your own](#another-size).

In a sheet that ends above the bottom of the window, such as a form card, the bar stands 13 points
above the sheet's bottom and 18 from its sides.

## Show a badge

*Recording: Three tabs with badges: the number 12, the word New and a plain dot.*

```dart
destinations: const [
  GlassTabDestination(
    icon: Icon(CupertinoIcons.tray),
    label: Text('Inbox'),
    badge: GlassBadge.count(12),
  ),
  GlassTabDestination(
    icon: Icon(CupertinoIcons.calendar),
    label: Text('Plans'),
    badge: GlassBadge.text('New'),
  ),
  GlassTabDestination(
    icon: Icon(CupertinoIcons.cloud_download),
    label: Text('Files'),
    badge: GlassBadge.indicator(),
  ),
],
```

Give a destination a `badge`, usually a [`GlassBadge`](widgets/badge). A count of 0 or less draws
nothing, so you can pass the number as it is. When the bar minimizes, the selected tab's badge goes
with it onto the circle.

A screen reader doesn't hear a badge in the bar, so say the count in the tab's `semanticLabel`:

```dart
GlassTabDestination(
  icon: const Icon(CupertinoIcons.tray_fill),
  label: const Text('Inbox'),
  semanticLabel: unread == 0 ? null : 'Inbox, $unread unread',
  badge: GlassBadge.count(unread),
)
```

A [sidebar's](widgets/tab-scaffold) row and the circle of a [prominent tab](#set-one-tab-apart) do
read a `GlassBadge`, after the label. There this count is heard twice.

## Shrink it while the reader scrolls

*Recording: The page of a magazine scrolls up and the bar shrinks into a circle at the lower left. A tap on the circle opens the bar again.*

```dart
minimizeBehavior: GlassTabBarMinimizeBehavior.onScrollDown,
```

`minimizeBehavior` says when the bar gets out of the way:

- `automatic`: The platform's default for the context.
- `never`: The bar never minimizes.
- `onScrollDown`: The bar minimizes when the content scrolls down.
- `onScrollUp`: The bar minimizes when the content scrolls up, mirroring `onScrollDown`; for content aligned to the bottom (a chat).

The bar follows the page's `GlassContentScroll`, so wrap the scroll view in one. After 64 points of a
finger's scroll the bar morphs into a 48 point circle that keeps the selected glyph. It needs
content that scrolls at least 96 points, and a scroll from code never minimizes it. `automatic` is the
default and leaves the bar as it is. `GlassTabBarMinimizeBehavior.minimizes` tells whether a value
ever shrinks the bar.

It opens again when:

- the content glides to its top after a finger lets go of it;
- a finger pulls the content past its far end, from a start at that end, where the content bounces as
  on iOS;
- someone taps the status bar, on iOS;
- a finger taps the circle, which selects nothing.

Scrolling back up in the middle of the content leaves the circle alone, and so does a finger that
drags the content to its top and stops there. A finger can also hold the circle and slide: after 4
points the bar opens under it and carries the lens along, so one movement reaches any tab.

## Keep a player above it

*Recording: A strip with the playing song stands above the bar. As the shelf of records scrolls, the bar shrinks into a circle and the strip slides down beside it.*

```dart
class const NowPlaying({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final placement = GlassTabBar.accessoryPlacementOf(context);
    return Row(
      children: [
        ClipRSuperellipse(
          borderRadius: BorderRadius.circular(8),
          child: Image(image: Photo.aurora.image, width: 32, height: 32),
        ),
        const SizedBox(width: 10),
        const Expanded(child: Text('Polar Night', maxLines: 1)),
        const Icon(CupertinoIcons.pause_fill, size: 20),
        if (placement == GlassTabAccessoryPlacement.expanded) ...[
          const SizedBox(width: 18),
          const Icon(CupertinoIcons.forward_fill, size: 22),
        ],
      ],
    );
  }
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

`bottomAccessory` is a widget on a glass strip of its own, 48 points tall and 8 above the bar: a
player, a timer, an order on its way. When the bar minimizes, the strip slides down beside the circle
and gets narrower.

`GlassTabBar.accessoryPlacementOf` tells the accessory which `GlassTabAccessoryPlacement` it stands
in, or is on its way to. It flips as the move starts, so you can drop what no longer fits:

- `expanded`: Above the expanded bar, across the bar group.
- `inline`: Beside the minimized bar's circle.

Set the accessory to null when there is nothing to show. On a bar that minimizes or has a search tab
it fades in and out over 0.3 s; on any other bar it comes and goes at once.

For another surface than the glass strip, give an `accessoryBuilder`. A `GlassTabBarAccessoryBuilder`
fills the box of the whole group and places the surface itself: `details.frame` holds the rectangle
the strip would have at this moment, and how opaque it is. The padding is yours too: the stock strip
takes it from `GlassTabBarMetrics.accessoryPadding`.

```dart
GlassTabBar(
  selectedIndex: tab,
  onDestinationSelected: select,
  destinations: destinations,
  bottomAccessory: const NowPlaying(),
  accessoryBuilder: (context, details) => ValueListenableBuilder(
    valueListenable: details.frame,
    child: details.child,
    builder: (context, frame, child) => Stack(
      children: [
        Positioned.fromRect(
          rect: frame.rect!,
          child: DecoratedBox(
            decoration: const ShapeDecoration(
              color: brand,
              shape: StadiumBorder(),
            ),
            child: child,
          ),
        ),
      ],
    ),
  ),
)
```

- `frame`: `ValueListenable<GlassFrame>`. The animated glass frame of the accessory (expanded above the bar or inline beside the minimized circle).
- `placement`: `ValueListenable<GlassTabAccessoryPlacement>`. Whether the accessory is currently heading for expanded or inline.
- `child`: `Widget`. The `GlassTabBar.bottomAccessory` widget.

## Open a search

*Recording: A tap on the magnifier turns it into a search field that rises with the keyboard. Typing spain leaves one photo. The close button puts the keyboard away, and a tap on the circle beside the field brings the tabs back.*

```dart
Widget build(BuildContext context) => GlassTabScaffold(
  search: GlassTabBarSearch(
    controller: _search,
    field: GlassSearchField(
      controller: _search,
      placeholder: 'Places and countries',
    ),
  ),
  searchBuilder: (context) => ListenableBuilder(
    listenable: _search,
    builder: (context, _) => PlaceList(
      query: _search.text,
      navigationBar: const GlassNavigationBar(),
    ),
  ),
```

`GlassTabBarSearch` puts a magnifier in a circle beside the tabs. A tap turns the circle into a
search field that takes the focus and rises with the keyboard, a close button beside it. On a
scaffold it is the `search` parameter, and `GlassTabScaffold.searchBuilder` builds the page that
shows while the search is open. On a bar of your own it goes into `trailing`.

The `GlassSearchController` is a text controller that also knows whether the search is open. Listen
to it for the query, call its `openView` and `closeView` from code. The field is a plain
`GlassSearchField` unless you pass one, for a prompt or an `onSubmitted`; it has to edit the same
controller.

- The close button and Escape clear the query and put the keyboard away. The search stays open, and
  the bar is now a circle with the selected tab's glyph.
- A tap on that circle closes the search, clears the query and brings the tabs back.
- While the search is open, scrolling does not minimize the bar.

The bar needs the whole bottom of the screen to do this, because the field rises above the keyboard.
`GlassTabScaffold` and `GlassFloatingTabBar` give it that room. Where a scaffold's tabs are a sidebar,
the field stands in the navigation bar of the search page instead, so give that page a
`GlassNavigationBar`.

## Put an action beside the tabs

*Recording: Three taps on a plus in a circle beside the tabs. The badge on the List tab counts to three.*

```dart
trailing: GlassTabBarAction(
  icon: const Icon(CupertinoIcons.plus),
  semanticLabel: 'Add to the list',
  onPressed: () => setState(() => _items++),
),
```

`GlassTabBarAction` is a glass button at the end of the bar for the one thing your app adds: a note,
a photo, an entry. It selects no tab. On a scaffold it is the `action` parameter; a scaffold takes a
search or an action, one of the two. Where the tabs become a sidebar the action becomes a row after
them, or before them with `GlassTabBarAction.atSidebarStart`.

On a bar of your own, the same place takes a circle you draw yourself:

```dart
GlassTabBar(
  selectedIndex: tab,
  onDestinationSelected: select,
  destinations: destinations,
  trailing: GlassTabBarCustomTrailing(
    (context, details) => GlassSurface.interactive(
      shape: const LiquidOval(),
      child: UploadRing(progress: 0.7, shrunk: details.minimized),
    ),
  ),
)
```

The bar sizes the circle, on a phone 62 points and 48 once minimized, and your
`GlassTabBarTrailingBuilder` gets a `GlassTabBarTrailingDetails` with how far that has gone:

- `minimized`: `ValueListenable<double>`. How far the bar has minimized into its circle: 0 expanded, 1 minimized.
- `metrics`: `GlassTabBarMetrics`. The metrics the tab bar lays out by.

What `trailing` takes, all of them a `GlassTabBarTrailing`:

- GlassTabBarAction: A glass circle at the trailing end of a `GlassTabBar` that runs an action, where a search tab's circle stands (`GlassTabBar.trailing`).
- GlassTabBarCustomTrailing: A circle of the app's at the trailing end of a `GlassTabBar`, on the bar's glass group: it shrinks as the bar minimizes (62 to 48 points) and stands beside an inline accessory as an action's circle does.
- GlassTabBarSearch: The search tab of a `GlassTabBar`: a glass circle at the trailing end that turns into a search field (`GlassTabBar.trailing`).

## Set one tab apart

*Recording: Films and Tickets stand in the bar and an account glyph in a circle beside it. A tap on the circle tints the glyph and the lens in the bar fades out.*

```dart
GlassTabDestination(
  icon: Icon(CupertinoIcons.person),
  selectedIcon: Icon(CupertinoIcons.person_fill),
  label: Text('Account'),
  prominent: true,
),
```

`prominent: true` moves a tab out of the bar into the circle beside it. It is still a tab: selected,
its glyph takes the tint and the lens in the bar fades out over 0.25 s. One tab can be prominent, and
a bar with one has no search and no action.

## Change the tabs

Give every destination an `id` and change the list inside `withSpring`. The tabs, the lens and the
bar move to their new places together, a new tab grows out of its neighbor, and a removed one fades.

```dart
withSpring(
  Spring.smooth,
  () => setState(() => showsDrafts = !showsDrafts),
);
```

The bar uses its own spring for this, critically damped with a response of 0.3 s, whichever one you
pass. Without `withSpring` the new tabs stand there in the next frame. Without an `id` a tab is told
apart by its position.

## Turn it into a page's own controls

*Recording: A tap on a photo opens a chat. The glass of the tabs becomes the message field and the plus beside them the send button; going back turns them into the tabs again.*

```dart
Widget build(BuildContext context) => GlassPageScaffold(
  hidesTabBar: true,
  resizeToAvoidBottomInset: false,
  navigationBar: GlassNavigationBar(title: Text(name)),
  child: GlassKeyboardBar(
    bar: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: GlassContainer(
        slot: GlassTabBar.maybeSlotOf(context),
        spacing: 8,
        child: Row(
          children: [
            const Expanded(
              child: GlassIsland(
                id: 'field',
                child: MessageField(),
              ),
            ),
            const SizedBox(width: 8),
            RawGlassButton(
              semanticLabel: 'Send',
              onPressed: () {},
              builder: (context, details) => GlassIsland.live(
                id: 'send',
                frame: details.body,
                states: details.statesListenable,
                child: details.label,
              ),
              child: const SizedBox.square(
                dimension: 50,
                child: Icon(CupertinoIcons.arrow_up, size: 22),
              ),
            ),
          ],
        ),
      ),
    ),
    child: Messages(photo),
  ),
);
```

A chat has no use for tabs, but it needs a message field in the same place. The page hides the bar
and offers its own glass instead:

1. `GlassPageScaffold.hidesTabBar` takes the bar away while the page shows.
2. A `GlassContainer` with `slot: GlassTabBar.maybeSlotOf(context)` takes over its glass.
3. Each `GlassIsland` with an `id` gets the body of the bar nearest to it. The glass moves, changes
   shape and springs into place while the old content in it gives way to the new.

Going back runs it the other way. During a back swipe the page's islands stay until the finger lets
go, and a swipe you give up changes nothing. Turn back halfway and the glass turns around from where
it is. If the page has more islands than the bar has bodies, the extra ones grow out of the others.

`GlassTabBar.maybeSlotOf` gives a `GlassContainerSlot`, or null where no bar floats over the page. The
container then draws its islands in place, so the same page works outside your tabs. A bar with an
open search or with a `builder` of its own can't hand its glass over and fades. So does the bar over
a page that hides it and has no such container.

`GlassKeyboardBar` in the demo keeps the field above the keyboard. More on islands and what they do
in [Containers](glass/containers).

## Change its colors

`GlassTabBar.styleFrom` makes a `GlassTabBarStyle` from plain colors. What you leave out comes from
the theme, then from iOS: untinted glass, a gray plate for the lens at rest, blue for the selected
tab.

*Recording: A bar of dark green glass with cream tabs and a lime lens is dragged from the first tab to the last.*

```dart
Widget build(BuildContext context) => GlassTabBar(
  selectedIndex: _selected,
  onDestinationSelected: (index) => setState(() => _selected = index),
  style: GlassTabBar.styleFrom(
    backgroundColor: const Color(0x66123D2B),
    thumbColor: const Color(0x59D9F26B),
    foregroundColor: const Color(0xFFF3F7E9),
    selectedForegroundColor: const Color(0xFFE4FF6E),
  ),
```

The selected tab takes `GlassThemeData.primaryColor` when the theme has one, so an accent color for
the whole app needs no style here. In a `GlassTabBarStyle` the two glass colors, the foreground and
the text style are each a `WidgetStateProperty`. The tab's own states resolve `foregroundColor` and
`textStyle`, with `WidgetState.selected` inside the lens:

```dart
GlassTabBarStyle(
  textStyle: WidgetStateProperty.resolveWith(
    (states) => TextStyle(
      fontWeight: states.contains(WidgetState.selected)
          ? FontWeight.w800
          : FontWeight.w500,
    ),
  ),
)
```

- `backgroundColor`: `WidgetStateProperty<Color?>?`. A tint over the bar's glass (UIKit `barTintColor`); none by default.
- `thumbColor`: `WidgetStateProperty<Color?>?`. The resting lens under the selected tab; by default UITabBar's, measured: black at 7 percent in light and 69 percent in dark.
- `foregroundColor`: `WidgetStateProperty<Color?>?`. The color of a tab's glyph and title: inside the lens the theme's primary color, else UIKit's measured blue tint; outside it a near black in light and a near white in dark; by default.
- `textStyle`: `WidgetStateProperty<TextStyle?>?`. The text style of a tab's title: 10 points, medium, and semibold inside the lens, by default; beside the glyph of a wide bar 12 points regular, and semibold inside the lens. Both keep their size at every text size and under an app's text theme, as UIKit draws them in its own font.
- `focusColor`: `Color?`. The ring inside a tab focused from the keyboard; null derives it from systemBlue as Flutter's Cupertino controls do, and a transparent color draws none.
- `hoverColor`: `Color?`. What a mouse over a tab adds to its colors; null for the wash of a glass body at half a press's strength, and a transparent color shows none.
- `metrics`: `GlassTabBarMetrics?`. The bar's geometry: its height, insets, tab slots, circles and search field; null for the window's, `GlassTabBarMetrics.compact` or `GlassTabBarMetrics.wide` (`GlassTabBar.metricsOf`).
- `builder`: `GlassSelectorBuilder?`. Builds the bar's look in place of the default one; the bar then ignores `thumbColor`, and `backgroundColor` still tints the minimized circle and the bottom accessory.

## Make it yours

Each level keeps the drag, the keys and the semantics of the one before it.

As iOS draws it:

```dart
Widget build(BuildContext context) => GlassTabBar(
  selectedIndex: _selected,
  onDestinationSelected: (index) => setState(() => _selected = index),
  destinations: const [
    GlassTabDestination(
      icon: Icon(CupertinoIcons.sun_max),
      selectedIcon: Icon(CupertinoIcons.sun_max_fill),
      label: Text('Today'),
    ),
    GlassTabDestination(
      icon: Icon(CupertinoIcons.tree),
      label: Text('Garden'),
    ),
    GlassTabDestination(
      icon: Icon(CupertinoIcons.book),
      selectedIcon: Icon(CupertinoIcons.book_fill),
      label: Text('Journal'),
    ),
  ],
);
```

Style:

```dart
Widget build(BuildContext context) => GlassTabBar(
  selectedIndex: _selected,
  onDestinationSelected: (index) => setState(() => _selected = index),
  style: GlassTabBar.styleFrom(
    backgroundColor: const Color(0x66123D2B),
    thumbColor: const Color(0x59D9F26B),
    foregroundColor: const Color(0xFFF3F7E9),
    selectedForegroundColor: const Color(0xFFE4FF6E),
  ),
```

Your parts:

```dart
style: GlassTabBarStyle(
  builder: (context, details) => Stack(
    children: [
      Positioned.fill(
        child: GlassSelectorBody(details: details, role: GlassRole.bar),
      ),
      Positioned.fill(
        child: CustomPaint(painter: _LanternLight(details.lens)),
      ),
      details.items(
        lens: GlassSelectorLens(
          details: details,
          color: const Color(0x12000000),
        ),
      ),
    ],
  ),
),
```

Raw:

```dart
Widget build(BuildContext context) => RawGlassSelector(
  layout: const TabBarSelectorLayout(),
  itemCount: _tabs.length,
  itemLabels: [for (final (name, _) in _tabs) name],
  selectedIndex: _selected,
  onChanged: (index) => setState(() => _selected = index),
  itemBuilder: (context, item) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 34),
    child: Icon(
      _tabs[item.index].$2,
      size: 26,
      color: item.states.contains(WidgetState.selected) ? _paper : _ink,
    ),
  ),
  builder: (context, details) => DecoratedBox(
    decoration: const ShapeDecoration(color: _paper, shape: StadiumBorder()),
    child: details.items(
      lens: CustomPaint(
        painter: _InkDrop(details.lens, _ink),
        child: const SizedBox.expand(),
      ),
    ),
  ),
);
```

`GlassTabBarStyle.builder` draws the bar and the lens. It is a `GlassSelectorBuilder`, the same one a
segmented control takes, and it gets `GlassSelectorDetails`:

- `items` is the row of tabs. Place it once, over your bar, and pass it your lens. It draws the
  selected copies inside the lens, whatever shape you give it.
- `body` and `lens` are the frames of the two. They change on every frame of a drag, and the builder
  doesn't run for them, so give them to a painter's `repaint` or to a `GlassSurface.live`.
- `GlassSelectorBody` and `GlassSelectorLens` are the stock parts. By default they are a
  segmented control's: pass the body `role: GlassRole.bar`, and the lens a `color` to rest in.

The bar still draws the tabs, their badges and the accessory. When it minimizes, your builder keeps
the box of the whole bar while the `rect` of `body` shrinks to the circle, so draw your surface in
that rectangle and not across the box. Null stands for the whole box.

For a bar that draws its own tabs too, take `RawGlassSelector` with a `TabBarSelectorLayout`. It lays
out, tracks the finger, moves the lens and reports the selection, and draws nothing.

### Another size

`GlassTabBarMetrics` holds the numbers: height, insets, glyph size, the circles, the search field.
Change some with `copyWith` and put them in the style. A scaffold lays its pages out by them, and the
lens, the morphs and the springs follow. The glyph and the title have a fixed distance from the top
of the bar, so give a taller bar new ones:

```dart
GlassTabBarStyle(
  metrics: GlassTabBarMetrics.compact.copyWith(
    height: 72,
    circleSize: 72,
    glyphCenter: 29,
    titleBottom: 56,
  ),
)
```

Metrics in a style hold in every window, so this bar stays compact in a wide one. To keep both
layouts, choose by the width of the window.

These set the size and the place of the bar. `GlassTabBarMetrics` lists the rest, down to the drop of
a badge:

- `circleSize`: `double`. The diameter of a search tab's or an action's circle beside the bar.
- `bottomInset`: `double`. The space between the bar and the window's bottom.
- `sideInset`: `double`. The least space between the bar group and the window's sides.
- `titlesBeside`: `bool`. Whether a tab's title stands beside its glyph rather than under it.
- `glyphSize`: `double`. The size of a tab's glyph: 24 under the title, 20 beside it.
- `glyphCenter`: `double`. The height of a tab's glyph center in the bar: 24 points under the title; the bar's middle beside it.
- `slotInset`: `double`. The space between the bar's edge and its first tab's slot.
- `crowdedSlotInset`: `double`. `slotInset` for a bar of more than four tabs.
- `gap`: `double`. The space between two tabs' slots where the tabs do not share the bar.
- `fillAdjustment`: `double`. What a tab claims past its content where the tabs share the bar.
- `sizesToContent`: `bool`. Whether a bar that hosts nothing is as wide as its tabs' content.
- `hostedMaximum`: `double?`. The widest a bar group hosting an accessory or a circle goes, or null for no limit.
- `unboundWidth`: `double`. The width of a bar without a bound: an iPhone's 402 points less 21 at each side, or a hosted wide group's limit.
- `height`: `double`. The bar's height, whatever its titles.
- `minimizedSize`: `double`. The diameter of the circle the minimized bar becomes.
- `minimizedInset`: `double`. The space between the minimized circle and the expanded bar's leading and bottom edges.
- `inlineAccessoryHeight`: `double`. The height of the accessory beside the minimized bar.
- `searchFieldHeight`: `double`. The height of a focused search tab's field and of its close button.
- `searchFieldShare`: `double?`. The share of the window's width a focused search tab's field and its close button take together at the middle, or null for the width less 8 points at each side.
- `sheetBottomInset`: `double`. The space between the bar and the bottom of a sheet that ends above the window's bottom, such as a form card: in such a sheet the bar takes it for `bottomInset`, and the side inset clamps it between `sheetSideInset` and `sideInset`.
- `sheetSideInset`: `double`. The least space between the bar group and the sides of a sheet that ends above the window's bottom.
- `titleBottom`: `double`. The height of a tab's title's bottom edge in the bar: a title in a taller script grows upward from it.
- `badgeInset`: `double`. How far a badge's leading edge stands inside its glyph's trailing edge.
- `badgeDrop`: `double`. How far a badge's top stands below its tab's button's top.
- `circleBadgeInset`: `double`. How far the selected tab's badge stands inside its glyph's trailing edge on the minimized circle.
- `accessoryPadding`: `EdgeInsetsDirectional`. The space between the bottom accessory's glass and its content, above the bar and beside the minimized circle.
- `besideGap`: `double`. The space between a tab's glyph and the title beside it.
- `besideBadgeOverlap`: `double`. How far a badge's leading edge stands before the trailing edge of the title beside its glyph; its top stands on the tab's button's.
- `circleBadgeDrop`: `double`. How far the selected tab's badge's top stands below the minimized circle's top.
- `buttonHeight`: `double`. The height of a tab's button, and of the resting lens on it.

With an accessory above it, the bar takes `GlassTabBar.groupHeight` of its metrics.

## Keyboard, pointer and screen reader

- **Keys.** The bar is one Tab stop, entered at the selected tab. The arrows move to the next tab and
  select it, skipping disabled ones. Home and End go to the first and last. Space and Enter select
  the selected tab again. A circle beside the bar is a stop of its own.
- **Pointer.** A mouse over a tab washes its slot in `hoverColor`. The focus ring is `focusColor`.
- **Screen reader.** Every tab is a tab with its label and its selected state.
  `GlassTabDestination.semanticLabel` replaces the label, `GlassTabBar.semanticLabel` names the bar.
  A badge isn't read: [say its count in the label](#show-a-badge).
- **Right to left.** Tabs run from the right, the circles change sides, and the arrows are mirrored.
- **Reduce Motion.** The lens slides from tab to tab as a flat plate and never lifts into glass.
  Neither the bar nor the minimized circle grows under a finger.
- **Increase Contrast.** The tint of the selected tab changes, and nothing else in the bar.

## Test it

`apple_liquid_glass_test` finds a tab by its `id` or its title. `scrollGlassContent` scrolls as a
finger does, which is what minimizes a bar:

```dart
testWidgets('a trip opens from its tab', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: TravelApp()));
  await tester.selectGlassTab('trips');
  expect(find.text('Lake Louise'), findsOneWidget);
});

testWidgets('the search finds a place', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: PlacesApp()));
  await tester.openGlassSearch();
  await tester.enterGlassText(find.byType(GlassSearchField), 'spain');
  expect(find.text('Cala Morell, Spain'), findsOneWidget);
  await tester.closeGlassSearch();
});
```

`openGlassSearch` needs the magnifier of a bar or a search field on the screen. In a window with a
[sidebar](widgets/tab-scaffold) the search is a row: tap it instead, and the field shows.

## Reference

- `destinations`: `List<GlassTabDestination>`. The tabs, two to five.
- `selectedIndex`: `int`. The selected tab, clamped to `destinations`.
- `onDestinationSelected`: `ValueChanged<int>?`. Called with the tab the user selects or reselects; null disables the bar.
- `style`: `GlassTabBarStyle?`. The look, over the theme's and the bar's defaults.
- `statesController`: `WidgetStatesController?`. Where the bar writes its states, or null for its own.
- `focusNode`: `FocusNode?`. The bar's focus node, or null for its own.
- `autofocus`: `bool`, by default `false`. Whether the bar takes focus when it first appears.
- `semanticLabel`: `String?`. What accessibility reads for the bar as a whole.
- `minimizeBehavior`: `GlassTabBarMinimizeBehavior`, by default `GlassTabBarMinimizeBehavior.automatic`. When the bar minimizes as the content under it scrolls; `GlassTabBarMinimizeBehavior.automatic` does not minimize, as an iPhone tab bar that does not opt in.
- `bottomAccessory`: `Widget?`. The content of the glass accessory above the bar (UIKit `bottomAccessory`, SwiftUI `tabViewBottomAccessory`), or null.
- `accessoryBuilder`: `GlassTabBarAccessoryBuilder?`. Customizes the chrome and surface of `bottomAccessory`, or null for the default glass capsule.
- `trailing`: `GlassTabBarTrailing?`. What stands at the trailing end, beside the bar on one glass group: a search tab (`GlassTabBarSearch`), an action (`GlassTabBarAction`) or a circle of the app's (`GlassTabBarCustomTrailing`); null for none.

### GlassTabDestination

- `icon`: `Widget`. The tab's glyph, 24 points by default, 20 beside the title of a wide bar.
- `label`: `Widget`. The tab's title.
- `selectedIcon`: `Widget?`. The glyph the tab shows inside the selection lens (UIKit `selectedImage`), or null for `icon`.
- `badge`: `Widget?`. A mark at the top trailing corner of the glyph, or over the end of a wide bar's title, usually a `GlassBadge`.
- `enabled`: `bool`, by default `true`. Whether the tab can be selected.
- `semanticLabel`: `String?`. What accessibility reads for the tab; null reads the text of its label: a [`Text`](https://api.flutter.dev/flutter/widgets/Text-class.html)'s, or an `Icon`'s semantic label.
- `id`: `String?`. What tells the tab apart across changes of the destinations, or null to tell it by its position.
- `atSidebarEnd`: `bool`, by default `false`. Whether a tab sidebar stands the tab's row at its end, below the others, as an account tab stands; a tab bar keeps the tabs' order.
- `prominent`: `bool`, by default `false`. Whether a tab bar draws the tab in a glass circle of its own at the trailing side instead of among the others, as UIKit's `prominentTabIdentifier` and SwiftUI's prominent tab role do: 62 points across, where a search tab's circle stands.

### GlassTabBarSearch

- `controller`: `GlassSearchController`. The search the tab opens and its field edits.
- `field`: `Widget?`. The search field, such as a `GlassSearchField` of `controller` with the app's prompt, focus node or `onSubmitted`, or null for a plain `GlassSearchField` of `controller`. A `GlassSearchField` given here takes `controller` as its own.
- `statesController`: `WidgetStatesController?`. Where the search circle writes its states, or null for its own.
- `focusNode`: `FocusNode?`. The focus node of the search circle, or null for its own. The circle takes no focus while the search is open.

### GlassTabBarAction

- `icon`: `Widget`. The circle's glyph, a tab's size (24 points, 20 beside a wide bar) and in the label color by default.
- `semanticLabel`: `String`. What accessibility reads for the circle.
- `onPressed`: `VoidCallback?`. Called when the circle is pressed; null disables it.
- `atSidebarStart`: `bool`, by default `false`. Whether a tab sidebar stands the action's row first, above the tabs, as a compose row stands; false stands it after the tabs.
- `statesController`: `WidgetStatesController?`. Where the circle, or the sidebar's row, writes its states, or null for its own.
- `focusNode`: `FocusNode?`. The focus node of the circle, or of the sidebar's row, or null for its own.

- GlassTabAccessoryPlacement: Where a tab bar's bottom accessory stands.
- GlassTabBar: An iOS 27 tab bar: two to five tabs on a floating glass bar, the selected one under a lens.
- GlassTabBarAccessoryBuilder: Builds the surface/chrome of `GlassTabBar.bottomAccessory`.
- GlassTabBarAccessoryDetails: Live frame and placement given to `GlassTabBar.accessoryBuilder`.
- GlassTabBarAction: A glass circle at the trailing end of a `GlassTabBar` that runs an action, where a search tab's circle stands (`GlassTabBar.trailing`).
- GlassTabBarCustomTrailing: A circle of the app's at the trailing end of a `GlassTabBar`, on the bar's glass group: it shrinks as the bar minimizes (62 to 48 points) and stands beside an inline accessory as an action's circle does.
- GlassTabBarMinimizeBehavior: When a tab bar minimizes to its selected tab while the content under it scrolls.
- GlassTabBarSearch: The search tab of a `GlassTabBar`: a glass circle at the trailing end that turns into a search field (`GlassTabBar.trailing`).
- GlassTabBarStyle: The look of a `GlassTabBar`, like Flutter's `ButtonStyle`.
- GlassTabBarTrailing: What stands at the trailing end of a `GlassTabBar`, beside the bar on one glass group (`GlassTabBar.trailing`).
- GlassTabBarTrailingBuilder: Builds the circle of a `GlassTabBarCustomTrailing`.
- GlassTabBarTrailingDetails: Live geometry and motion state given to a `GlassTabBarCustomTrailing`.
- GlassTabDestination: One tab of a `GlassTabBar`, or a row of a `GlassTabSidebar`.
