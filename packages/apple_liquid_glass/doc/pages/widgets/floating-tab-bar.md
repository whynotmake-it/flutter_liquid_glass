---
title: Floating tab bar
words: BottomNavigationBar, StatefulShellRoute, IndexedStack
names: GlassFloatingTabBar
---

# Floating tab bar

Floats a tab bar over pages your app keeps itself, such as a page view or a router's shell. It also floats a bar you built.

*Recording: Swipes turn full-screen photos of four places and the lens of the tab bar follows. A tap on the first tab runs back to the first place.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const Weather({super.key}) extends StatefulWidget {
  @override
  State<Weather> createState() => _WeatherState();
}

class _WeatherState() extends State<Weather> {
  static const _places = [
    ('Menorca', CupertinoIcons.sun_max, Photo.coast, '24'),
    ('Louise', CupertinoIcons.snow, Photo.alpine, '-3'),
    ('Merzouga', CupertinoIcons.wind, Photo.dunes, '38'),
    ('Abisko', CupertinoIcons.moon_stars, Photo.aurora, '-14'),
  ];

  final _pages = PageController();
  var _place = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _show(int place) => _pages.animateToPage(
    place,
    duration: const Duration(milliseconds: 450),
    curve: Curves.easeOutCubic,
  );

  @override
  Widget build(BuildContext context) => GlassFloatingTabBar(
    tabBar: GlassTabBar(
      selectedIndex: _place,
      onDestinationSelected: _show,
      destinations: [
        for (final (name, glyph, _, _) in _places)
          GlassTabDestination(icon: Icon(glyph), label: Text(name)),
      ],
    ),
    child: PageView(
      controller: _pages,
      onPageChanged: (place) => setState(() => _place = place),
      children: [
        for (final (name, _, photo, degrees) in _places)
          Forecast(name, photo, degrees),
      ],
    ),
  );
}

class const Forecast(
  final String place,
  final Photo photo,
  final String degrees, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      image: DecorationImage(image: photo.image, fit: BoxFit.cover),
    ),
    child: DefaultTextStyle.merge(
      textAlign: TextAlign.center,
      style: const TextStyle(
        color: Color(0xFFFFFFFF),
        shadows: [Shadow(blurRadius: 30)],
      ),
      child: Column(
        children: [
          const SizedBox(height: 90),
          Text(place, style: const TextStyle(fontSize: 30)),
          Text(
            degrees,
            style: const TextStyle(fontSize: 96, fontWeight: FontWeight.w300),
          ),
        ],
      ),
    ),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## Use it

`GlassFloatingTabBar` lays a [`GlassTabBar`](widgets/tab-bar) over the bottom of its `child`. You
decide what the child is and when it changes: a `PageView`, an `IndexedStack`, the shell of a router.

```dart
GlassFloatingTabBar(
  tabBar: GlassTabBar(
    selectedIndex: tab,
    onDestinationSelected: (index) => setState(() => tab = index),
    destinations: destinations,
  ),
  child: IndexedStack(
    index: tab,
    children: [
      for (final (index, page) in pages.indexed)
        TickerMode(enabled: index == tab, child: page),
    ],
  ),
)
```

The `TickerMode` tells the bar which page is in front, because an `IndexedStack` keeps the hidden ones
running.

If you have no pages yet, start with [`GlassTabScaffold`](widgets/tab-scaffold). It floats the
same bar, keeps a stack of pages per tab and has a sidebar for wide windows.

## Scroll clear of the bar

The bar covers the bottom of the pages, so it adds the room it takes to the bottom padding of their
`MediaQuery`, an accessory included. A `ListView` without a padding of its own reads it and can
scroll its last row above the bar. In a `CustomScrollView`, wrap the slivers in a `SliverSafeArea`.

Wrap the scroll view of each page in a `GlassContentScroll`. The bar then knows what scrolls under
it: `GlassTabBar.minimizeBehavior` works, a tap on the status bar of an iPhone opens a minimized bar,
and the content fades toward the bottom edge under the bar. It fades into `backgroundColor`, the
system background unless you give the color your pages have. Nothing else is painted in that color.

The bar follows one page at a time: the one shown last, as its `TickerMode` tells. The pages of a
`PageView` need nothing, unless you keep them alive. Then wrap each in a `TickerMode` as well, or the
bar can stay with a page out of sight.

## Hide it on a page

A page with `GlassPageScaffold.hidesTabBar` takes the bar away while it shows, as under a
`GlassTabScaffold`. The bar fades, or turns into the page's own glass controls if they stand in a
container with `GlassTabBar.maybeSlotOf`. That is described under
[Turn it into a page's own controls](widgets/tab-bar#turn-it-into-a-pages-own-controls).

## Float a bar of your own

*Recording: A date in a capsule of glass between two round buttons floats over a page of photos. The buttons turn the days; the page scrolls until its last photo stands above the bar.*

```dart
class const DayBar(
  final String day, {
  required final ValueChanged<int> onTurn,
  super.key,
}) extends StatelessWidget {
  static const double height = 54;

  @override
  Widget build(BuildContext context) => GlassContainer(
    slot: GlassTabBar.maybeSlotOf(context),
    spacing: 8,
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 10,
      children: [
        DayButton(
          icon: CupertinoIcons.chevron_left,
          label: 'The day before',
          onPressed: () => onTurn(-1),
        ),
        GlassIsland(
          id: 'day',
          child: SizedBox(
            width: 170,
            height: height,
            child: Center(child: Text(day)),
          ),
        ),
        DayButton(
          icon: CupertinoIcons.chevron_right,
          label: 'The day after',
          onPressed: () => onTurn(1),
        ),
      ],
    ),
  );
}
```

`GlassFloatingTabBar.custom` takes any widget as the `bar`, and its `height`:

```dart
GlassFloatingTabBar.custom(
  height: DayBar.height,
  bar: DayBar('Monday', onTurn: turn),
  child: page,
)
```

The pages get the same room, edge fade and `hidesTabBar` as with a stock bar. The bar stands where a
tab bar would, 21 points above the bottom on a phone. Give `metrics` to change the insets.

Three things a stock bar does by itself are yours to add:

- **Turn into a page's controls.** Draw the bar's glass as a `GlassContainer` with
  `slot: GlassTabBar.maybeSlotOf(context)`, as above. Without it the bar fades.
- **Follow the scroll.** `GlassContentScroll.maybeFollowedOf` gives the scroll of the page in front, so
  your bar can shrink as it moves.
- **Open on a status bar tap.** `GlassContentScroll.maybeStatusBarTapsOf` notifies on each one. Only
  iOS sends them.

Read all three from a context inside the bar.

## Test it

The bar is a `GlassTabBar`, so the helpers of `apple_liquid_glass_test` drive it the same way:

```dart
testWidgets('a tab turns the page', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: Weather()));
  await tester.selectGlassTab('Louise');
  expect(find.text('-3'), findsOneWidget);
});
```

`selectGlassTab` waits until nothing moves, the turn of the `PageView` included.

## Reference

- `tabBar`: `GlassTabBar`
- `child`: `Widget`. What the bar floats over: the selected tab's page.
- `backgroundColor`: `Color?`. The color of the pages under the bar, which the scroll edge under it fades into; `GlassColors.systemBackground` by default.

### GlassFloatingTabBar.custom

- `bar`: `Widget`. The bar: a `GlassTabBar`, or an app's own.
- `height`: `double`. How tall an app's own bar is, or null for a `GlassTabBar`, whose metrics and bottom accessory give its height.
- `child`: `Widget`. What the bar floats over: the selected tab's page.
- `metrics`: `GlassTabBarMetrics?`. Where an app's own bar stands, or null for the metrics a `GlassTabBar` would take here (`GlassTabBar.metricsOf`).
- `backgroundColor`: `Color?`. The color of the pages under the bar, which the scroll edge under it fades into; `GlassColors.systemBackground` by default.

- GlassFloatingTabBar: A `GlassTabBar` floating over the bottom of `child`, which gets the room the bar takes as its bottom padding.
