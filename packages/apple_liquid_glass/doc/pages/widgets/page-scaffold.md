---
title: Page scaffold
words: Scaffold, CupertinoPageScaffold
names: GlassContentScroll, GlassPageScaffold, GlassPinnedSection
---

# Page scaffold

Lays a page out between its navigation bar and its toolbar, follows the scroll, and keeps content clear of bars and keyboard.

*Recording: A page of trips scrolls up, its large title folds into the bar, and a tap on the status bar brings it back to the top.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const TripsPage({super.key}) extends StatelessWidget {
  static const _trips = [
    ('Big Sur', '3 days in October', Photo.coast),
    ('Dolomites', 'Hut to hut, 62 km', Photo.alpine),
    ('Merzouga', 'Two nights in the sand', Photo.dunes),
    ('Tromso', 'Waiting for the lights', Photo.aurora),
    ('Chicago', 'A long weekend', Photo.city),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Trips'),
      trailing: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.plus),
          semanticLabel: 'New trip',
          onPressed: () {},
        ),
      ],
    ),
    toolbar: GlassToolbar(
      items: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.map),
          semanticLabel: 'Map',
          onPressed: () {},
        ),
        GlassBarButton(
          icon: const Icon(CupertinoIcons.heart),
          semanticLabel: 'Favorites',
          onPressed: () {},
        ),
        const GlassBarSpacer.flexible(),
        GlassBarButton(label: const Text('Plan a trip'), onPressed: () {}),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          for (final (name, note, photo) in _trips)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: TripCard(name: name, note: note, photo: photo),
            ),
        ],
      ),
    ),
  );
}

class const TripCard({
  required final String name,
  required final String note,
  required final Photo photo,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ClipRSuperellipse(
    borderRadius: BorderRadius.circular(26),
    child: SizedBox(
      height: 220,
      child: DecoratedBox(
        decoration: BoxDecoration(
          image: DecorationImage(image: photo.image, fit: BoxFit.cover),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: Color(0xFFFFFFFF)),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(note),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## Use it

`GlassPageScaffold` is one page of an app. Give it up to three things:

- `navigationBar`, usually a `GlassNavigationBar`.
- `toolbar`, usually a `GlassToolbar`.
- `child`, the content. Wrap the page's main scroll view in a `GlassContentScroll`.

The content fills the whole page and scrolls under both bars. The scaffold adds the bars' heights to
`MediaQuery` padding, so the first row starts below the navigation bar and the last one stops above
the toolbar.

A `ListView` takes that padding by itself, unless you give it a `padding` of its own. Put your
margins on the children instead. A `CustomScrollView` takes no padding, so wrap its slivers in a
`SliverSafeArea`:

```dart
GlassPageScaffold(
  navigationBar: const GlassNavigationBar(largeTitle: Text('Plants')),
  child: GlassContentScroll(
    child: CustomScrollView(
      slivers: [
        SliverSafeArea(
          sliver: SliverList.builder(
            itemCount: 40,
            itemBuilder: (context, index) => GlassListRow(title: Text('Plant $index')),
          ),
        ),
      ],
    ),
  ),
)
```

The scaffold itself draws no glass. It fills the page with `backgroundColor`, which is
`GlassColors.systemBackground` unless the page stands in something with a fill of its own, such as a
sidebar. The glass is the bars' own, and they need a [`GlassScope`](guide/scope) above the navigator
for it. Without one they are flat.

Push the page as a [`GlassPageRoute`](widgets/page-route), and its bars turn into the bars of the
next page. On any other route they slide with the page.

**One scaffold to a page** The scaffolds on one `GlassPageRoute` share a single navigation bar and a single toolbar. With two of
  them, side by side or in an `IndexedStack`, the one that builds last fills the bars and the items of
  the other vanish. Nothing reports it. For tabs use a [`GlassTabScaffold`](widgets/tab-scaffold),
  for columns a [`GlassSplitView`](widgets/split-view): both give each part bars of its own. In a
  layout of yours, give each part a `Navigator` whose pages are `GlassPageRoute`s.

## Tell the bars what scrolls

`GlassContentScroll` connects a scroll view to the page's bars. It needs no `ScrollController`. With
it in place:

- A large title folds into the bar and comes back. Let go halfway and it springs to the nearer end.
- Content blurs and fades where it runs under a bar, so titles and icons stay readable. This is the
  edge effect.
- On iOS, a tap on the status bar scrolls to the top and expands a minimized tab bar.
- An iOS scroll indicator replaces the platform's scrollbar. Hold it to scrub through the page.

It follows the first scroll view below it. If yours sits inside another one, say which to follow with
`notificationPredicate`.

Pass `onScrollToTop` to replace the scroll to the top. A chat might load older messages instead:

```dart
GlassContentScroll(
  onScrollToTop: loadOlder,
  child: ListView.builder(
    reverse: true,
    itemBuilder: (context, index) => GlassListRow(title: Text('Message $index')),
  ),
)
```

The edge effect follows the bar: hard under a navigation bar, soft under a bare status bar, none under
a floating toolbar or tab bar. Set `edgeEffects` to choose for yourself, and see [scroll
edges](widgets/scroll-edge) for what each one looks like.

The content moves by whole pixels under a finger, as on iOS, which lets glass on a card scroll along as it was
drawn. A list with physics of its own, such as `BouncingScrollPhysics`, needs
[`WholePixelScrollPhysics`](motion/scroll#scroll-by-whole-pixels) over them to do the same.

Set `showsIndicators` to false to hide the indicators. Change `indicatorsFlashTrigger` to flash
them, for example when new rows arrive below the last visible one.

## Pin section headers

*Recording: A diary scrolls and each month's header stops under the bar until the next month pushes it away.*

```dart
Widget build(BuildContext context) => GlassPageScaffold(
  backgroundColor: GlassColors.systemGroupedBackground,
  navigationBar: const GlassNavigationBar(largeTitle: Text('Diary')),
  child: GlassContentScroll(
    edgeEffects: const GlassScrollEdgeEffects(
      top: GlassScrollEdgeEffect.soft,
    ),
    child: CustomScrollView(
      slivers: [
        SliverSafeArea(
          sliver: SliverMainAxisGroup(
            slivers: [
              for (final MapEntry(key: month, value: entries)
                  in _months.entries)
                GlassPinnedSection(
                  header: MonthHeader(month),
                  slivers: [
                    SliverList.list(
                      children: [
                        for (final (title, note) in entries)
                          GlassListRow(
                            title: Text(title),
                            subtitle: Text(note),
                          ),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
      ],
    ),
  ),
);
```

`GlassPinnedSection` holds a `header` over its `slivers`. The header stops at the edge of the
navigation bar, and that edge rises as the large title folds. The next section pushes the header out,
and it fades as it goes.

Two things keep a pinned header readable, and the demo does both:

- Paint the page's background behind the header, because the rows pass under it.
- Set a soft top edge in `edgeEffects`. The effect grows by the header's height while a header is
  pinned and lies over the header too, and the hard one washes its text out.

Outside a `GlassContentScroll` the header pins at the top of the scroll view, with no edge effect.

## Hide the tab bar

*Recording: A tap opens a photo. The tab bar fades out and the photo's toolbar takes its place, then a swipe back returns it.*

```dart
Widget build(BuildContext context) => GlassPageScaffold(
  hidesTabBar: true,
  navigationBar: GlassNavigationBar(
    style: GlassNavigationBar.styleFrom(brightness: Brightness.dark),
    title: Text(name),
  ),
  toolbar: GlassToolbar(
    items: [
      GlassBarButton(
        icon: const Icon(CupertinoIcons.share),
        semanticLabel: 'Share',
        onPressed: () {},
      ),
      const GlassBarSpacer.flexible(),
      GlassBarButton(
        icon: const Icon(CupertinoIcons.trash),
        semanticLabel: 'Delete',
        onPressed: () {},
      ),
    ],
  ),
  child: Image(image: photo.image, fit: BoxFit.cover),
);
```

`image` is in a file beside this one.

`hidesTabBar` fades a floating tab bar while this page shows. It stays away under a dialog, a menu or a
sheet over the page, and comes back when another page covers it, unless that one hides it too. A page
that starts with `hidesTabBar` is laid out without the tab bar's room from its first frame. The page
below keeps that room, so nothing jumps when you swipe back.

You can also change it while the page shows. The tab bar draws over a page's own toolbar, so a page
that enters a selecting mode hides the one to show the other.

The tab bar can also turn into a control of the page, such as a chat's message field. Place that
control with `GlassTabBar.maybeSlotOf`.

## Keep clear of the keyboard

*Recording: A tap on a text field raises the keyboard and scrolls the field above it. A drag down puts the keyboard away.*

```dart
Widget build(BuildContext context) => GlassPageScaffold(
  backgroundColor: GlassColors.systemGroupedBackground,
  navigationBar: const GlassNavigationBar(title: Text('Lemon cake')),
  toolbar: GlassToolbar(
    items: [
      GlassBarButton(
        icon: const Icon(CupertinoIcons.timer),
        semanticLabel: 'Start a timer',
        onPressed: () {},
      ),
      const GlassBarSpacer.flexible(),
      GlassBarButton.prominent(label: const Text('Cook'), onPressed: () {}),
    ],
  ),
  child: GlassContentScroll(
    keyboardDismissBehavior: GlassKeyboardDismissBehavior.onDrag,
    child: ListView(
      children: [
        Image(image: Photo.bloom.image, height: 210, fit: BoxFit.cover),
        for (final step in _steps) GlassListRow(title: Text(step)),
        const Padding(
          padding: EdgeInsets.all(16),
          child: GlassTextField(placeholder: 'Add a note'),
        ),
      ],
    ),
  ),
);
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

The content ends at the top of the keyboard, and Flutter scrolls the focused field into what is
left. The navigation bar stays. The toolbar and the tab bar stay at the bottom of the page, under
the keyboard.

`keyboardDismissBehavior` on `GlassContentScroll` says what a drag does to the keyboard:

- `GlassKeyboardDismissBehavior.manual`, the default, leaves it up.
- `GlassKeyboardDismissBehavior.onDrag` puts it away when a finger starts to scroll. Scrolling from
  code doesn't.
- `GlassKeyboardDismissBehavior.interactive` lets the keyboard follow the finger down on iOS, under a
  `GlassScope` or a `GlassPlatformScope`. Elsewhere it acts as `onDrag`.

Set `resizeToAvoidBottomInset` to false on a page whose content keeps clear by itself, such as one
with a `GlassKeyboardBar`.

## Put in a bar of your own

*Recording: A capsule of glass at the bottom of an article fills as the article scrolls.*

```dart
class const ReadingBar({super.key}) extends StatelessWidget {
  static double _read(MotionScroll scroll) => switch (scroll.metrics) {
    final metrics? when metrics.maxScrollExtent > 0 =>
      (metrics.pixels / metrics.maxScrollExtent).clamp(0.0, 1.0),
    _ => 0,
  };

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(28, 0, 28, 14),
    child: GlassSurface(
      child: Container(
        height: 48,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Center(
          child: ValueListenableBuilder(
            valueListenable: GlassContentScroll.maybeFollowedOf(context)!,
            builder: (context, scroll, _) => scroll == null
                ? const SizedBox()
                : ValueListenableBuilder(
                    valueListenable: scroll.select(_read),
                    builder: (context, read, _) => Row(
                      spacing: 14,
                      children: [
                        Expanded(child: GlassProgressView(value: read)),
                        Text('${(4 - 4 * read).ceil()} min left'),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    ),
  );
}
```

Both slots take any `PreferredSizeWidget`. The scaffold adds its preferred height to the content's
padding and gives the content a soft edge under it. A top bar starts below the status bar and a bottom
one ends above the system's inset, so neither needs a `SafeArea`.

A bar can read the page. `GlassContentScroll.maybeFollowedOf` gives the scroll the bars follow, and
`GlassContentScroll.maybeStatusBarTapsOf` tells when the status bar was tapped, before the content
moves. Both work in a bar you place in a slot, and give null outside a page. An item of a
`GlassNavigationBar` or a `GlassToolbar` can't use them: on a `GlassPageRoute` the bars, and the items
in them, are built above the page.

Implement `GlassScaffoldBar` when a preferred size is not enough: a height that depends on the
context, another edge effect, or a height that changes with the scroll.

## Accessibility

- **Screen reader.** The page reads as the navigation bar, then the content, then the toolbar, though
  the bars draw on top.
- **Reduce Motion.** Edge effects switch on and off at once instead of fading.

## Test it

`apple_liquid_glass_test` drags the content as a finger does and waits until the bars rest. A positive
distance scrolls down, and one longer than the content stops at its end. `hitTestable` keeps only what
a finger could reach, so a row under a toolbar button fails the test:

```dart
testWidgets('the last trip stops above the toolbar', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: TripsPage()));
  await tester.scrollGlassContent(find.byType(ListView), 1000);
  expect(find.text('Chicago').hitTestable(), findsOneWidget);
});
```

## Reference

- `child`: `Widget`. The page's content.
- `navigationBar`: `PreferredSizeWidget?`. The bar at the top, below the status bar, such as a `GlassNavigationBar`; the page asks a `GlassScaffoldBar` how far it reaches and reads any other bar's preferred size.
- `toolbar`: `PreferredSizeWidget?`. The bar at the bottom, such as a `GlassToolbar`; a floating `GlassScaffoldBar` stands at the page's bottom edge and keeps its own inset from it, any other bar stands above the system's bottom inset.
- `backgroundColor`: `Color?`. The page's background; by default the one the page's container gives, such as the tinted sidebar of a `GlassSplitView`'s primary column, and `GlassColors.systemBackground` elsewhere.
- `resizeToAvoidBottomInset`: `bool`, by default `true`. Whether the content ends at the top of the on-screen keyboard, as under `CupertinoPageScaffold`, so a focused text field scrolls clear of it; true by default.
- `hidesTabBar`: `bool`, by default `false`. Whether the floating tab bar over the page fades away while the page shows, as UIKit's `hidesBottomBarWhenPushed` and `setTabBarHidden(_:animated:)` hide it; false by default.

- `child`: `Widget`. The scroll view.
- `edgeEffects`: `GlassScrollEdgeEffects`, by default `const GlassScrollEdgeEffects()`. The effects at its top and bottom edges.
- `notificationPredicate`: `ScrollNotificationPredicate`, by default `defaultScrollNotificationPredicate`. Which scroll notifications come from the page's scroll view.
- `onScrollToTop`: `VoidCallback?`. Called in place of scrolling the content to its top when the status bar is tapped, for content whose top is not a scroll offset, such as a feed laid out from estimated heights; null scrolls to the top end, the start of a list or the far end of a list that grows from the bottom, as UIKit's `scrollsToTop` does.
- `keyboardDismissBehavior`: `GlassKeyboardDismissBehavior`, by default `GlassKeyboardDismissBehavior.manual`. How a drag on the scroll view lets the software keyboard go, as `UIScrollView.keyboardDismissMode` does; manual by default.
- `showsIndicators`: `bool`, by default `true`. Whether the vertical scroll views inside show their scroll indicator, as UIKit's `showsVerticalScrollIndicator` and SwiftUI's `scrollIndicators(_:)` say; true by default.
- `indicatorsFlashTrigger`: `Object?`. A value that flashes the scroll indicators each time it changes, as SwiftUI's `scrollIndicatorsFlash(trigger:)` does: each indicator whose content does not fit fades in, shows for a moment and fades out, as UIKit's `flashScrollIndicators()` does.

- `header`: `Widget`. The header that pins at the bar, usually a [`Text`](https://api.flutter.dev/flutter/widgets/Text-class.html) on the page's background.
- `slivers`: `List<Widget>`. The slivers of the section, laid out after `header`.

- GlassContentScroll: Marks the scroll view the bars of its page follow, and draws its edge effects where its content passes under them.
- GlassPageScaffold: An iOS 27 page: its content scrolls under a navigation bar at the top and a toolbar at the bottom.
- GlassPinnedSection: A section of slivers whose `header` pins at the bar while the section scrolls under it, and grows the bar's edge effect by the header's height.
