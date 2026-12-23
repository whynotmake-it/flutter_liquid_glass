---
title: Page view
words: carousel, onboarding, TabBarView
names: GlassPageIndexDisplay, GlassPageScrollPhysics, GlassPageView
---

# Page view

Pages you swipe through one at a time, with a page control along the bottom edge that follows them and turns them.

*Recording: A finger drags a weather page aside and the next one takes its place, a quicker drag turns another, and taps on the dots turn back to the first.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const Forecast({super.key}) extends StatelessWidget {
  static const _places = [
    (Photo.coast, 'Big Sur', '17', CupertinoIcons.cloud_sun_fill),
    (Photo.alpine, 'Cortina', '-4', CupertinoIcons.snow),
    (Photo.city, 'Osaka', '11', CupertinoIcons.cloud_drizzle_fill),
    (Photo.dunes, 'Merzouga', '24', CupertinoIcons.sun_max_fill),
  ];

  @override
  Widget build(BuildContext context) => GlassPageView(
    semanticLabel: 'Places',
    children: [
      for (final (photo, name, degrees, sky) in _places)
        Stack(
          fit: StackFit.expand,
          children: [
            Image(image: photo.image, fit: BoxFit.cover),
            Center(child: _Weather(name, degrees, sky)),
          ],
        ),
    ],
  );
}

class const _Weather(
  final String name,
  final String degrees,
  final IconData sky,
) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassSurface(
    shape: const LiquidRoundedSuperellipse(radius: 32),
    child: SizedBox(
      width: 260,
      height: 150,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 14,
            children: [
              Icon(sky, size: 44),
              Text('$degrees\u00B0', style: const TextStyle(fontSize: 60)),
            ],
          ),
          Text(name, style: const TextStyle(fontSize: 19)),
        ],
      ),
    ),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## Use it

Give `GlassPageView` its pages as `children`. Each is as large as the view. The page control appears
as soon as there are two of them, and `semanticLabel` is the name a screen reader gives it.

For many pages, or pages that cost something to build, `GlassPageView.builder` builds the ones on
screen:

```dart
GlassPageView.builder(
  itemCount: photos.length,
  itemBuilder: (context, index) => PhotoView(photos[index]),
  onPageChanged: (page) => debugPrint('page $page'),
)
```

`onPageChanged` runs as a page passes the halfway line, while the finger may still be down.

## What a finger can do

The pages move after 10 points of drag, where Flutter's own `PageView` waits for 18 on an iPhone and
for the device's own distance on Android. That holds for every gesture inside the pages too. Let go
and one rule decides:

- faster than 300 points a second, the page turns in the direction of the finger, however short the
  drag was,
- slower, the nearest page wins, so a drag past the middle turns.

A turn is always one page, and it settles in about a third of a second whatever is left of it. Past
the first and the last page the pull gets heavier, on iOS's rubber band.

A tap on the dots turns one page toward the side of the current dot it lands on. A finger that rests
on them and then slides scrubs through the pages. A mouse doesn't drag pages, it clicks the dot of the
page it wants. [Page control](widgets/page-control) has the details.

On a page you pushed, the view takes every horizontal drag before the [swipe
back](widgets/page-route#swipe-back) does, at the edge and on the first page too. Such a page needs
its back button.

## Turn the page from code

Pass a `PageController`, and use the duration and curve `GlassPageScrollPhysics` has for a turn no
finger made: 0.32 seconds, measured on iOS. The control's taps use them too.

*Recording: A Next button turns three welcome pages one after the other, then goes back to the first.*

```dart
final _pages = PageController();
var _page = 0;

bool get _last => _page == _steps.length - 1;

void _turnTo(int page) => unawaited(
  _pages.animateToPage(
    page,
    duration: GlassPageScrollPhysics.turnFromCodeDuration,
    curve: GlassPageScrollPhysics.turnFromCodeCurve,
  ),
);

Widget _tour() => GlassPageView(
  controller: _pages,
  onPageChanged: (page) => setState(() => _page = page),
  children: [for (final (icon, text) in _steps) StepPage(icon, text)],
);

Widget _next() => GlassButton.prominent(
  onPressed: () => _turnTo(_last ? 0 : _page + 1),
  child: Text(_last ? 'Start again' : 'Next'),
);
```

The controller stays yours: dispose it with your `State`. Without one the view makes its own.

## Leave a gap between pages

`pageSpacing` puts space between the pages while each keeps the full width of the view, as a photo
viewer does. You see the gap only while the pages move.

*Recording: Two photos pass with a black gap between them while a finger drags, first forward, then back.*

```dart
Widget build(BuildContext context) => GlassPageView.builder(
  itemCount: Photo.values.length,
  itemBuilder: (context, index) => Image(
    image: Photo.values[index].image,
    fit: BoxFit.cover,
  ),
  pageSpacing: 20,
  semanticLabel: 'Photos',
);
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## Choose what the page control does

`indexDisplay` says when the control shows:

- `automatic`: Only with more than one page.
- `always`: Always, one page or none included.
- `never`: Never.

`backgroundStyle` is the capsule behind the dots. By default it shows only while a finger is on
them, and `GlassPageControlBackground.prominent` keeps it there. In light mode the capsule is nearly
white and so is the current dot, as on iOS. [Page control](widgets/page-control) shows how to color
them.

- `automatic`: Only while the user interacts with the control.
- `prominent`: Always.
- `minimal`: Never; the control drops the platter's padding and height, so one page is a 9.67 point square.

The control lies over the pages, centered on the bottom edge of the view, and keeps no safe area. In a
view that fills the screen it would lie on the home indicator, so wrap the view in a `SafeArea`, or
turn the control off and put a `GlassPageControl` where you want one. Over the pages, keep their own
text about 26 points clear of it.

```dart
Column(
  children: [
    Expanded(
      child: GlassPageView(
        controller: pages,
        indexDisplay: GlassPageIndexDisplay.never,
        children: const [TourPage(), TourPage(), TourPage()],
      ),
    ),
    ListenableBuilder(
      listenable: pages,
      builder: (context, _) => GlassPageControl(
        count: 3,
        page: pages.hasClients ? pages.page?.round() ?? 0 : 0,
        onChanged: pages.jumpToPage,
      ),
    ),
  ],
)
```

A vertical view, with `scrollDirection: Axis.vertical`, shows no control.

## Give the feel to a PageView of your own

`GlassPageScrollPhysics` is the turn by itself. Put it in a `PageView` for what `GlassPageView` has no
parameter for, such as cards that peek in from the sides, pages in reverse, or a control of your own.
Turn `pageSnapping` off. With it on, Flutter picks the page by its own rule, and the slowest flick
turns.

*Recording: Photo cards with the next one peeking in. The first card gives under a pull the wrong way and springs back, then two quick drags turn a card and turn it back.*

```dart
final _pages = PageController(viewportFraction: 0.62);

Widget _cards() => PageView(
  controller: _pages,
  pageSnapping: false,
  physics: const GlassPageScrollPhysics(),
  children: [
    for (final photo in Photo.values) Postcard(photo),
  ],
);
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

A page is as wide as the controller's `viewportFraction` makes it, so the turn ends on a whole card. A
plain `PageView` still waits for Flutter's own distance before it moves; `GlassPageView` is what
shortens that.

- `spring`: `SpringDescription`. The spring to use for ballistic simulations.
- `allowImplicitScrolling`: `bool`. Whether a viewport is allowed to change its scroll position implicitly in response to a call to [`RenderObject.showOnScreen`](https://api.flutter.dev/flutter/rendering/RenderObject/showOnScreen.html).

## Accessibility

- **Screen reader.** The page control reads as one adjustable node, named by `semanticLabel`, and an
  adjustment turns the page. The pages themselves scroll as any `PageView`'s do.
- **Right to left.** The first page is on the right, and so is the first dot.

## Test it

```dart
testWidgets('the tour has three pages', (tester) async {
  await tester.pumpWidget(
    const GlassTestApp(
      home: GlassPageView(children: [TourPage(), TourPage(), TourPage()]),
    ),
  );
  await tester.selectGlassPage(find.byType(GlassPageControl), 2);
  expect(
    tester.widget<GlassPageControl>(find.byType(GlassPageControl)).page,
    2,
  );
});
```

`selectGlassPage` turns to a page through the control and waits until the pages rest.

## Reference

- `children`: `List<Widget>`. The pages, or null for pages `GlassPageView.builder` builds.
- `controller`: `PageController?`. Which page shows and turns them from code, or null for the view's own.
- `onPageChanged`: `ValueChanged<int>?`. Called with the page that shows as a turning page passes halfway.
- `scrollDirection`: `Axis`, by default `Axis.horizontal`. The axis the pages turn along.
- `pageSpacing`: `double`, by default `0`. The space between two pages as they turn, each page as large as the view (UIKit `interPageSpacing`): 20 turns a 402 point page on a pitch of 422.
- `indexDisplay`: `GlassPageIndexDisplay`, by default `GlassPageIndexDisplay.automatic`. When the page control shows.
- `backgroundStyle`: `GlassPageControlBackground`, by default `GlassPageControlBackground.automatic`. When the page control's platter shows.
- `semanticLabel`: `String?`. What screen readers read for the page control.

- GlassPageIndexDisplay: When a `GlassPageView` shows its page control.
- GlassPageScrollPhysics: UIKit's paging for a `PageView`: the page view controller's scroll style, or a scroll view with `isPagingEnabled`.
- GlassPageView: Pages that turn under a finger, with a page control over their bottom edge that follows them and turns them.
