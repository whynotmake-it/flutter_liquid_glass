---
title: Scroll indicator
words: Scrollbar, CupertinoScrollbar
names: GlassScrollIndicator, GlassScrollIndicatorShade, RenderGlassScrollIndicator
---

# Scroll indicator

The thin bar that shows where you are in a page. It appears while content scrolls, and a finger that holds it drags the page along.

*Recording: A page of field notes scrolls and a thin gray bar appears at its right edge. A finger holds the bar, which swells, and drags it to run through the page and back.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const FieldNotes({super.key}) extends StatelessWidget {
  static const _seen = [
    'Two herons on the weir',
    'First swallows of the year',
    'Fox tracks by the gate',
    'Elder in flower',
    'A hare, very close',
    'Rain until noon',
    'Bats over the barn',
    'Wild garlic, all of it',
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(title: Text('Field notes')),
    child: GlassContentScroll(
      child: ListView.builder(
        itemCount: 48,
        itemBuilder: (context, i) => GlassListRow(
          title: Text(_seen[i % _seen.length]),
          subtitle: Text('Day ${48 - i}'),
        ),
      ),
    ),
  );
}
```

## Use it

A page has one already. `GlassContentScroll` puts an indicator over every vertical scroll view inside
it, and keeps it between the bars and out of the round corners of the display:

```dart
GlassPageScaffold(
  navigationBar: const GlassNavigationBar(title: Text('Field notes')),
  child: GlassContentScroll(
    child: ListView(children: notes),
  ),
)
```

`GlassContentScroll.showsIndicators` set to false leaves them out. A scroll view nested in the page
gets an indicator in its own box.

Outside a page, wrap a scroll view in a `GlassScrollIndicator` and give both the same controller:

*Recording: A strip of photos slides sideways with a light bar along its bottom edge.*

```dart
Widget build(BuildContext context) => GlassScrollIndicator(
  controller: _scroll,
  axis: Axis.horizontal,
  shade: GlassScrollIndicatorShade.light,
  insets: const EdgeInsets.symmetric(horizontal: 12),
  child: ListView(
    controller: _scroll,
    scrollDirection: Axis.horizontal,
    children: [
      for (final photo in Photo.values)
        Image(image: photo.image, width: 260, fit: BoxFit.cover),
    ],
  ),
);
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

`axis` is the direction the content scrolls. `insets` keeps the ends of the track clear of what covers
them, and `displayCorners` shortens it where the content reaches a round corner of the display.

Two things that `GlassContentScroll` takes care of are yours here:

- **Build it twice.** The indicator looks for the scroll view when it is built, and the first time
  there is none yet. Until you build it again it misses a flash, and on the first scroll it shows
  only once that stops. The demo calls `setState` after its first frame, in `initState`.
- **Turn off Flutter's scrollbar.** On macOS, Windows and Linux Flutter draws one of its own over the
  same edge.

```dart
ScrollConfiguration(
  behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
  child: GlassScrollIndicator(
    controller: scroll,
    child: ListView(controller: scroll, children: notes),
  ),
)
```

## What a finger can do

The indicator fades in when the content moves and stays for a second after it stops. While it is
there, a finger that holds it for a tenth of a second takes it: the bar swells from 3 points to 8. Move,
and it slims down again while the content runs along with the finger.

A touch that moves on right away scrolls the page as usual, and so does one on an indicator that is
still fading. The finger can land 10 points beside the bar and still get it.

The bar's length says how much of the content you see: with half of it in view, the bar is half as
long as its track. It's at least 36 points long, and only past the ends of the content does it shrink
further, down to 7. Content that fits has no indicator.

## Show that there is more

Content that changes without a scroll gives no hint that it goes on below. Flash the indicator then:
it fades in, and starts to fade out after a second.

*Recording: A tap switches the pantry list from Dry to Jars, and the indicator shows for a moment beside the new rows.*

```dart
child: GlassContentScroll(
  indicatorsFlashTrigger: _shelf,
  child: ListView(
    children: [
      for (final (name, amount) in _shelves[_shelf]!)
        GlassListRow(title: Text(name), detail: Text(amount)),
    ],
  ),
),
```

`GlassContentScroll.indicatorsFlashTrigger` takes any value, and the indicators flash each time a
rebuild brings one that isn't equal to the last. The first one does nothing, so a page doesn't flash
as it opens. `GlassScrollIndicator.flashTrigger` is a `ValueListenable`: an indicator of your own
flashes when it changes.

## Keep it visible over any content

The indicator is dark in a light theme and light in a dark one. Where the content doesn't follow the
theme, choose a shade:

- `automatic`: Follows the interface brightness: dark on light, light on dark.
- `dark`: A dark translucent indicator (`rgba(0, 0, 0, 0.5)`), UIKit's `.black`.
- `light`: A light translucent indicator (`rgba(255, 255, 255, 0.5)`), UIKit's `.white`.

For content that goes from dark to light on the way, pass `luma`, the brightness behind the indicator
from 0 to 1. The bar takes a gray that stands out against it, and `shade` no longer counts:

*Recording: Four verses on black and white bands scroll by. The bar turns light over the dark bands and dark over the light ones.*

```dart
void _readLuma() {
  final position = _scroll.position;
  final along = (position.pixels / position.maxScrollExtent).clamp(0, 0.999);
  _luma.value = _verses[(along * _verses.length).floor()].$2;
}

@override
Widget build(BuildContext context) => GlassScrollIndicator(
  controller: _scroll,
  luma: _luma,
  child: ListView(
    controller: _scroll,
    children: [
      for (final (line, luma) in _verses) _Verse(line, luma: luma),
    ],
  ),
);
```

It is a `ValueListenable`, so a new value repaints and builds nothing.

**Its shape is fixed** Thickness, margins and times have no style. To draw another bar, read the position from the
`ScrollController` you already have.

## Read or draw it yourself

`RenderGlassScrollIndicator` is the render object behind the widget. A test or a render object of your
own can ask it where things stand: `RenderGlassScrollIndicator.position` is the scroll position it
shows, `RenderGlassScrollIndicator.thumb` the bar's rounded rectangle,
`RenderGlassScrollIndicator.scrubRatio` how far the content moves for one point of the finger, and
`RenderGlassScrollIndicator.grabbableAt` whether a finger at a point would take it. Its fades and its
growth are a `ScrollIndicatorMotion`.

## Accessibility

- **Screen reader.** The indicator has no semantics. The scroll view itself tells how far it has
  scrolled.
- **Right to left.** A vertical indicator moves to the left edge.

## Test it

The indicator shows only while content scrolls, so a golden of a page at rest never has one. To hold
the content where the finger left it, scroll it with `scrollGlassContent`:

```dart
testWidgets('the notes scroll', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: NotesPage()));
  await tester.scrollGlassContent(find.byType(ListView), 400);
  expect(find.text('Day 48'), findsNothing);
});
```

## Reference

### GlassScrollIndicator

- `controller`: `ScrollController`. The controller of the scroll view the indicator shows over.
- `child`: `Widget`. The scroll view.
- `axis`: `Axis`, by default `Axis.vertical`. Scroll axis (`Axis.vertical` draws on the trailing edge; `Axis.horizontal` draws on the bottom edge).
- `insets`: `EdgeInsets`, by default `EdgeInsets.zero`. The scroll view's adjusted insets, which the track keeps clear of: the bars over it and the home indicator.
- `displayCorners`: `BorderRadius`, by default `BorderRadius.zero`. The corner radii of the display, which the track keeps clear of at the edge the indicator runs along; zero for a scroll view away from the display's corners.
- `shade`: `GlassScrollIndicatorShade`, by default `GlassScrollIndicatorShade.automatic`. Standard indicator shade when `luma` is null.
- `luma`: `ValueListenable<double>?`. Optional backdrop luma (`0...1`); when non-null, drives UIKit's continuous luma-reactive color law instead of `shade`.
- `flashTrigger`: `ValueListenable<Object?>?`. A value that flashes the indicator each time it changes, as SwiftUI's `scrollIndicatorsFlash(trigger:)` does: it fades in, shows for a moment and fades out, as UIKit's `flashScrollIndicators()` does, when the content does not fit.

- GlassScrollIndicator: iOS 27's scroll indicator over the scroll view `child`: hidden at rest, it fades in as the content scrolls and out a second after it stops, and a finger held on it while it shows grabs it and scrubs the content.
- GlassScrollIndicatorShade: The shade of a scroll indicator (UIKit's `UIScrollView.IndicatorStyle`).
- RenderGlassScrollIndicator: Render object for `GlassScrollIndicator`: the scroll view as its child, the indicator painted over it.
