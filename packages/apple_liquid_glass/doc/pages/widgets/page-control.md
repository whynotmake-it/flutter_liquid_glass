---
title: Page control
words: page indicator, dots, TabPageSelector
names: GlassPageControl, GlassPageControlBackground, GlassPageControlBuilder, GlassPageControlDetails, GlassPageControlIndicators, GlassPageControlPose, GlassPageControlStyle, GlassPageControlTimer, RawGlassPageControl
---

# Page control

A row of dots that says how many pages there are and which one shows. A tap turns one page, and a finger that rests on it scrubs through all of them.

*Recording: A finger rests on the dots over a photo, a platter fades in behind them, and as the finger slides along, the photos turn one after the other and back.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const Places({super.key}) extends StatefulWidget {
  @override
  State<Places> createState() => _PlacesState();
}

class _PlacesState() extends State<Places> {
  final _pages = PageController();
  var _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  Widget _dots() => GlassPageControl(
    count: Photo.values.length,
    page: _page,
    semanticLabel: 'Places',
    onChanged: (page) => _pages.animateToPage(
      page,
      duration: GlassPageScrollPhysics.turnFromCodeDuration,
      curve: GlassPageScrollPhysics.turnFromCodeCurve,
    ),
  );

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      PageView(
        controller: _pages,
        onPageChanged: (page) => setState(() => _page = page),
        children: [
          for (final photo in Photo.values)
            Image(image: photo.image, fit: BoxFit.cover),
        ],
      ),
      Align(
        alignment: const Alignment(0, 0.84),
        child: _dots(),
      ),
    ],
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## Use it

`GlassPageControl` takes the number of pages as `count` and the current one as `page`, which starts
at 0. `onChanged` gets the page a finger picks. The control holds no state of its own: turn your
pages in `onChanged`, and set `page` when they turn.

Connect it to a Flutter `PageView` in both directions, as above. A tap on the control animates the
pages, and the pages tell the control where they are, whoever turned them. The dot moves when they
are halfway.

`GlassPageScrollPhysics` has the time and the curve of iOS's own turn. To make a swipe settle as on
iOS too, pass it to the `PageView` as `physics`, together with `pageSnapping: false`.

If all you want is pages with their dots at the bottom, [`GlassPageView`](widgets/page-view) puts
the control there and connects the two for you.

The control draws no glass, so it needs no `GlassScope` above.

**White dots need something behind them** The dots are white in light and dark, as on iOS, because the control usually stands over a photo. On
a light page they can't be seen. Give them [colors of your own](#change-its-colors) there.

## What a finger can do

- **Tap.** A tap to the right of the current dot goes one page on, a tap to the left one page back,
  wherever it lands. With two pages it goes to the other one. Quick taps on one spot keep going the
  same way, also when the current dot has passed under the finger. A mouse picks the dot under it.
- **Rest and slide.** A finger that stays for 0.15 seconds starts to scrub: slide it, and the page
  goes from dot to dot with a selection click at each. It starts from the current dot, wherever the
  finger rests, and never skips a page.

The dots are 25.67 points tall with their padding at the default text size, and a finger takes them
within 44, as far as the parent leaves that room. Over the pages, as above, a swipe that starts there
belongs to the control and doesn't move the pages. Inside a scroll view the control waits 0.15
seconds, and a swipe that starts sooner scrolls. A `MotionHapticScope` turns the clicks off.

If `page` doesn't follow `onChanged`, the control returns to the page it is given.

`allowsContinuousInteraction: false` leaves only the taps. Use it where turning a page costs too
much to do five times in a second.

## Show many pages

Up to eight pages each have a dot. With more, a window of eight slides over them, and the dots at its
edges shrink to say that it goes on. The control stays 161 points wide at the default text size, for
9 pages or 90.

*Recording: Eight dots of twenty, small at the ends. A finger scrubs to the right, the row slides along, and the number above counts up and back.*

```dart
GlassPageControl(
  count: 20,
  page: _step,
  onChanged: (step) => setState(() => _step = step),
  semanticLabel: 'Steps',
),
```

## Turn pages on a timer

A `GlassPageControlTimer` turns the pages by itself. The current dot stretches into a capsule that
fills, and when it is full the control calls `onChanged` with the next page.

*Recording: Three stories change by themselves. The dot of the current one is a capsule that fills up before the next begins.*

```dart
final _timer = GlassPageControlTimer(
  duration: 1.5,
  resetsToInitialPageAfterEnd: true,
);
var _story = 0;

@override
void initState() {
  super.initState();
  _timer.resume();
}

@override
void dispose() {
  _timer.dispose();
  super.dispose();
}

Widget _control() => GlassPageControl(
  count: _photos.length,
  page: _story,
  timer: _timer,
  onChanged: (story) => setState(() => _story = story),
  semanticLabel: 'Stories',
);
```

A timer starts paused, so call `resume`, and dispose it with your state. `pause` keeps how far the
page has come. A page you set yourself, or one a finger picks, starts empty. A finger on the control
doesn't pause the timer. One timer runs one control: give it to a second, and the first lets go of it.

The timer stops on the last page, full. `resetsToInitialPageAfterEnd` sends it back to the first.
With `shouldAdvanceToPage` you can hold it on a page whose successor isn't ready: it stops there,
full, and `resume` asks again.

```dart
final timer = GlassPageControlTimer(
  duration: 5,
  shouldAdvanceToPage: (page) => isLoaded(page),
);
```

The timer tells its listeners when it starts and stops, for a play button that reads
`GlassPageControlTimer.isRunning`. It doesn't tell them as the page fills;
`GlassPageControlTimer.progress` says how far it is when you ask. `duration` is in seconds. Change it
while a page runs, and it counts from the next.

The capsule fills by a third of a point at a time, one pixel of an iPhone, so a page of 5 seconds takes
about 15 frames a second. Off the screen or in a hidden tab the control draws none. The timer still runs
there and `onChanged` turns the pages, so `pause` it when no page may be missed.

To fill the capsule from something else, a song or a video, leave the timer out and pass `progress`
from 0 to 1:

```dart {4}
GlassPageControl(
  count: count,
  page: page,
  progress: heard,
  onChanged: (value) => setState(() => page = value),
)
```

## Stand it on end

Pages that turn downward want their dots at the side. `direction` is the way the pages run from the
first one:

*Recording: Three dots one above the other at the right edge of a photo. A tap below the current one moves the photos up, a finger then scrubs back to the first.*

```dart
Widget _dots() => GlassPageControl(
  count: 3,
  page: _page,
  direction: AxisDirection.down,
  semanticLabel: 'Trail',
  onChanged: (page) => _pages.animateToPage(
    page,
    duration: GlassPageScrollPhysics.turnFromCodeDuration,
    curve: GlassPageScrollPhysics.turnFromCodeCurve,
  ),
);
```

Left null it follows the reading direction, so in Arabic or Hebrew the first page is on the right.

## Choose when the platter shows

The platter is the capsule behind the dots. `backgroundStyle` says when it is there:

*Recording: Three controls over sand dunes: two with bare dots, and in the middle one with a light capsule behind them.*

- `automatic`: Only while the user interacts with the control.
- `prominent`: Always.
- `minimal`: Never; the control drops the platter's padding and height, so one page is a 9.67 point square.

On the light platter the current dot stays white and the others turn gray, as measured on iOS.
`automatic` fades it in once a finger has rested for about a fifth of a second. `minimal` has no
platter and no room around the dots, which makes the control 9.67 points tall. A finger still takes
it within 44.

## Leave it out for one page

One page still shows one dot. With `hidesForSinglePage` the control then draws nothing, takes no
touch and isn't read. It keeps the room of one dot on its platter, 37.67 x 25.67 points, so what
stands below it doesn't move when a second page arrives. That room is for the default text size: at
another one, or with `minimal`, the height does change. Give the control a box of a fixed height
there.

`GlassPageControl.sizeFor` gives the size for a number of pages, for a layout that needs it before
the control is built. It is the size of a control across the screen, without a progress and not
`minimal`. Pass it the text scale too, since the dots grow with it:

```dart
final size = GlassPageControl.sizeFor(count, GlassTextScale.of(context));
```

## Change its colors

*Recording: Four green dots on a plain page. A finger rests on them, a pale green capsule appears behind, and the dark dot follows it.*

```dart
Widget build(BuildContext context) => GlassPageControl(
  count: 4,
  page: _page,
  onChanged: (page) => setState(() => _page = page),
  semanticLabel: 'Welcome',
  style: GlassPageControl.styleFrom(
    pageIndicatorColor: const Color(0x5923A36B),
    currentPageIndicatorColor: const Color(0xFF23A36B),
    platterColor: const Color(0x2923A36B),
    platterIndicatorColor: const Color(0x7323A36B),
  ),
);
```

`GlassPageControl.styleFrom` builds a `GlassPageControlStyle` from plain colors:

- `currentPageIndicatorColor` is the current dot and the fill of a progress.
- `pageIndicatorColor` is the others while there is no platter, `platterIndicatorColor` the others on
  it.
- `platterColor` is the platter.

What you leave out comes from the theme, then from iOS: `GlassPageControl.defaultPageIndicatorColor`,
`GlassPageControl.defaultPlatterColor` and `GlassPageControl.defaultPlatterIndicatorColor`. In the
style itself the four are `WidgetStateProperty` values and can answer for each state: `pressed` while
a finger holds the control, `dragged` while it scrubs, `hovered`, `focused` and `disabled`.

A page control without `onChanged` ignores every touch and looks the same as before, as on iOS. If
yours should look disabled, answer for `WidgetState.disabled` in the style.

## Make it yours

Each level below keeps the taps, the scrub, the keys and the motion of the dots.

As iOS draws it:

```dart
Widget _dots() => GlassPageControl(
  count: Photo.values.length,
  page: _page,
  semanticLabel: 'Places',
  onChanged: (page) => _pages.animateToPage(
    page,
    duration: GlassPageScrollPhysics.turnFromCodeDuration,
    curve: GlassPageScrollPhysics.turnFromCodeCurve,
  ),
);
```

Style:

```dart
Widget build(BuildContext context) => GlassPageControl(
  count: 4,
  page: _page,
  onChanged: (page) => setState(() => _page = page),
  semanticLabel: 'Welcome',
  style: GlassPageControl.styleFrom(
    pageIndicatorColor: const Color(0x5923A36B),
    currentPageIndicatorColor: const Color(0xFF23A36B),
    platterColor: const Color(0x2923A36B),
    platterIndicatorColor: const Color(0x7323A36B),
  ),
);
```

Your parts:

```dart
Widget build(BuildContext context) => GlassPageControl(
  count: 5,
  page: _page,
  onChanged: (page) => setState(() => _page = page),
  semanticLabel: 'Album',
  style: GlassPageControlStyle(
    builder: (context, details) => GlassSurface(
      glass: const Glass.clear(),
      states: details.statesListenable,
      child: GlassPageControlIndicators(
        details: details,
        pageIndicatorColor: const Color(0x73FFFFFF),
        platterColor: const Color(0x00FFFFFF),
        platterIndicatorColor: const Color(0x73FFFFFF),
      ),
    ),
  ),
);
```

Raw:

```dart
Widget build(BuildContext context) => RawGlassPageControl(
  count: 7,
  page: _night,
  onChanged: (night) => setState(() => _night = night),
  semanticLabel: 'Night',
  builder: (context, details) => CustomPaint(painter: _Moons(details.pose)),
);
```

`GlassPageControlStyle.builder` replaces the look inside a `GlassPageControl`, and
`RawGlassPageControl` has none to begin with. Both call the same `GlassPageControlBuilder` with a
`GlassPageControlDetails`:

- `pose`: `MotionSelection<GlassPageControlPose>`. Where the indicators sit and how they show, as the control moves.
- `progress`: `double?`. How far the current page has progressed, 0 to 1, or null for plain dots.
- `states`: `Set<WidgetState>`. The states the control is in: [`WidgetState.disabled`](https://api.flutter.dev/flutter/widgets/WidgetState.html#disabled) while it ignores input, and what its input region writes (pressed, hovered, focused).
- `statesListenable`: `ValueListenable<Set<WidgetState>>?`. The control's states as they change, or null for a look that shows neither focus nor hover: a builder hands it to the `GlassSurface` of the platter, whose renderer then draws the focus ring and the hover response.

`GlassPageControlIndicators` draws the dots and the platter. Keep it and draw around it, as the glass
capsule does, or leave it out and paint from the pose. The focus ring and the hover belong to the
stock look. A `GlassSurface` draws both when you hand it `details.statesListenable`, and around
anything else a `GlassHighlightPaint` does.

`GlassPageControlDetails.pose` changes as the dots move and a timer fills, and the builder does not run for
it. Hand it to a painter as its `repaint`, then read a `GlassPageControlPose` when you paint:

- `indicators`: `List<Rect>`. Each page's indicator box, a dot across and as long as the indicator along `direction`, in which a look draws a capsule.
- `fills`: `List<double>`. How far each indicator's fill shows, 0 to 1: 1 on the current page, fading on the page just left, 0 elsewhere.
- `platter`: `double`. How far the platter behind the indicators shows, 0 to 1.
- `page`: `int`. The page the indicators show as current.
- `direction`: `AxisDirection`. The way the pages run from the first: [`AxisDirection.right`](https://api.flutter.dev/flutter/painting/AxisDirection.html#right) across the control, [`AxisDirection.left`](https://api.flutter.dev/flutter/painting/AxisDirection.html#left) in right-to-left, and [`AxisDirection.down`](https://api.flutter.dev/flutter/painting/AxisDirection.html#down) or [`AxisDirection.up`](https://api.flutter.dev/flutter/painting/AxisDirection.html#up) on a vertical control.
- `progress`: `double?`. How far a `GlassPageControlTimer` has run through the current page, 0 to 1, as it moves; null without a timer, where the look's progress is `GlassPageControlDetails.progress`.

The boxes in `indicators` already slide, shrink at the ends and stretch for a progress. Center what
you draw in them and it moves as the dots do. The [leaf dots](gallery/leaf-dots) of the gallery are
made this way.

## Accessibility

- **Screen reader.** The control is one adjustable node that reads "page 2 of 5". A swipe up or down
  turns a page. Give a `semanticLabel`, and `semanticFormatterCallback` where the pages have names.
  Its page number counts from 1.
- **Keys.** The arrow keys turn one page, Home and End go to the first and the last. On a vertical
  control the up arrow is still the next page, though the pages run down. Page Up, Page Down, Space
  and Enter do nothing.
- **Text size.** The dots grow a little with it. A dot's box is 9.67 points at the default size, 8.67
  at smaller ones, 11 at Extra Large and 12 at everything above.
- **Mouse.** Hovering shows the platter at half strength, in `hoverColor`. Focus from a keyboard
  draws a ring around the capsule in `focusColor`. A transparent color shows neither.
- **Increase Contrast.** The other dots turn from 45 to 55 percent white, and on the platter from 25
  to 45 percent black, or white in dark.

```dart {5-7}
GlassPageControl(
  count: 3,
  page: page,
  onChanged: (value) => setState(() => page = value),
  semanticLabel: 'Trip',
  semanticFormatterCallback: (page, count) =>
      const ['Packing', 'Tickets', 'Map'][page - 1],
)
```

## Test it

`apple_liquid_glass_test` taps the control page by page until it shows the one you ask for:

```dart
testWidgets('the third page asks for a name', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: WelcomePage()));
  await tester.selectGlassPage(find.byType(GlassPageControl), 2);
  expect(find.text('Your name'), findsOneWidget);
});
```

It fails with a message of its own when `page` doesn't follow `onChanged`.

## Reference

- `count`: `int`. The number of pages.
- `page`: `int`. The current page.
- `onChanged`: `ValueChanged<int>?`. Called with the page the user picks; null disables the control.
- `progress`: `double?`. How far the current page has progressed, 0 to 1, or null for plain dots.
- `timer`: `GlassPageControlTimer?`. Turns the pages on a timer and shows its progress, which wins over `progress` where both are given; null for no timer.
- `backgroundStyle`: `GlassPageControlBackground`, by default `GlassPageControlBackground.automatic`. When the platter shows.
- `direction`: `AxisDirection?`. The way the pages run from the first, or null for the reading direction.
- `hidesForSinglePage`: `bool`, by default `false`. Whether a control of one page or none draws nothing, keeping its place, and takes no input; UIKit's default is false and SwiftUI's page style true.
- `allowsContinuousInteraction`: `bool`, by default `true`. Whether a finger that rests on the control scrubs through the pages.
- `style`: `GlassPageControlStyle?`. The look, over the theme's and the control's defaults.
- `semanticLabel`: `String?`. What accessibility reads for the control.
- `semanticFormatterCallback`: `String Function(int page, int count)?`. Formats the adjustable value from a one-based page and the page count; null reads "page n of count".
- `statesController`: `WidgetStatesController?`. Where the control publishes its states, or null for its own.
- `focusNode`: `FocusNode?`. The control's focus node, or null for its own.
- `autofocus`: `bool`, by default `false`. Whether the control takes focus when it first appears.

What a timer takes:

- `duration`: `double`. Seconds a page lasts; a page that starts takes it, the one running keeps its own.
- `resetsToInitialPageAfterEnd`: `bool`, by default `false`. Whether the timer goes on from the first page after the last.
- `shouldAdvanceToPage`: `bool Function(int page)?`. Asked with the next page as the current one ends; false stops the timer on the current page, full.

- GlassPageControl: A page control that looks and steps like iOS 27's `UIPageControl`.
- GlassPageControlBackground: When a page control shows the platter behind its dots.
- GlassPageControlBuilder: Builds a page control from `details`; it runs again when the control's states or progress change, never while it moves.
- GlassPageControlDetails: What a `GlassPageControlBuilder` builds a page control from.
- GlassPageControlIndicators: The indicators of a glass page control, a part of its look a raw page control's builder may keep: the dots where the control's motion puts them, the current page's in `currentPageIndicatorColor` or filling with its progress, and the platter behind them as it shows, its dots turning to `platterIndicatorColor`.
- GlassPageControlPose: A page control's indicators at one moment, in the control's box.
- GlassPageControlStyle: The look of a `GlassPageControl`, like Flutter's `ButtonStyle`.
- GlassPageControlTimer: Turns a page control's pages on a timer, a stories-style progress.
- RawGlassPageControl: A page control with the measured motion of iOS 27's `UIPageControl` and no look of its own: `builder` decides how it looks.
