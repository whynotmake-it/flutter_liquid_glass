---
title: Bars of your own
names: GlassKeyboardBar, GlassSafeAreaBar
---

# Bars of your own

Puts a row of your own under a navigation bar, above a toolbar or on the keyboard. The content keeps clear of it and scrolls under it like under the page's own bars.

*Recording: A page of trips with a large title and a segmented control under it. As the photos scroll up the title folds away, the control rides up with the bar, and the photos blur under both.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const TripsPage({super.key}) extends StatefulWidget {
  @override
  State<TripsPage> createState() => _TripsPageState();
}

class _TripsPageState() extends State<TripsPage> {
  static const _trips = {
    'Ahead': [
      (Photo.dunes, 'Merzouga', '4 to 9 May'),
      (Photo.coast, 'Lofoten', '12 to 20 June'),
      (Photo.alpine, 'Dolomites', 'September'),
      (Photo.aurora, 'Abisko', 'February'),
    ],
    'Behind': [
      (Photo.city, 'Lisbon', 'October'),
      (Photo.bloom, 'Kyoto', 'April'),
      (Photo.alpine, 'Chamonix', 'January'),
    ],
  };

  var _shown = 'Ahead';

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: const GlassNavigationBar(largeTitle: Text('Trips')),
    child: GlassSafeAreaBar(
      edge: AxisDirection.up,
      bar: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
        child: GlassSegmentedControl(
          segments: [
            for (final name in _trips.keys)
              GlassSegment(value: name, label: Text(name)),
          ],
          groupValue: _shown,
          onChanged: (name) => setState(() => _shown = name),
        ),
      ),
      child: GlassContentScroll(
        child: ListView(
          children: [
            for (final (photo, place, dates) in _trips[_shown]!)
              TripCard(photo: photo, place: place, dates: dates),
          ],
        ),
      ),
    ),
  );
}

class const TripCard({
  required final Photo photo,
  required final String place,
  required final String dates,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 4,
      children: [
        ClipRSuperellipse(
          borderRadius: BorderRadius.circular(22),
          child: Image(
            image: photo.image,
            height: 170,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
        GlassDefaultTextStyle(
          role: GlassTextRole.headline,
          child: Text(place),
        ),
        GlassDefaultTextStyle(
          role: GlassTextRole.subheadline,
          child: Text(dates),
        ),
      ],
    ),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## Use it

`GlassSafeAreaBar` goes between the page and its scroll view:

- `edge` is `AxisDirection.up` for a bar under the navigation bar, `AxisDirection.down` for one above
  the toolbar, the tab bar or the home indicator.
- `bar` is any widget. It gets the full width of the content and is as tall as it lays out.
- `child` is the content, a `GlassContentScroll` around your list. It draws the edge effect and tells
  the page how far you scrolled: a bare list only keeps clear of the bar.

Leave the bar without a background. The [scroll edge effect](widgets/scroll-edge) lies under it and
keeps it readable: under a navigation bar the hard film grows down to your bar's far edge, and
anywhere else your bar gets a soft one.

## What the page does for you

- **The content starts below the bar.** Its media query padding grows by the bar's height, in the
  same frame that height changes, so a bar with text in it can grow with the text size. A `ListView`
  takes the padding by itself, unless you give it a `padding` of its own: then
  [add the two](guide/environment#safe-areas). In a `CustomScrollView`, wrap the slivers in a
  `SliverSafeArea`.
- **A large title takes the bar along.** The bar stands at the far edge of the navigation bar and
  rides up with it as the title folds away.
- **Section headers pin under the bar**, not behind it. The hard film covers a pinned header as it
  covers the rows, so with a navigation bar above, ask for a soft edge, as in
  [Pin section headers](widgets/page-scaffold#pin-section-headers).
- **Touches land on the bar's controls**, not on the content under them. An empty stretch of the bar
  lets a touch through to the content.
- **It works outside a page too.** With no `GlassPageScaffold` around it, the bar stands at the media
  query's padding and the content still keeps clear of it.

## Stack bars at the bottom

Bars stack by wrapping. The outer one is nearer the edge:

*Recording: A shopping basket whose rows fade out behind a glass capsule with the delivery time and, below it, a row with the total and a Pay button.*

```dart
child: GlassSafeAreaBar(
  edge: AxisDirection.down,
  bar: const _Checkout(total: '43.70'),
  child: GlassSafeAreaBar(
    edge: AxisDirection.down,
    bar: const _Delivery('Tomorrow, 9 to 11'),
    child: GlassContentScroll(
      child: ListView(
        children: [
          for (final (name, price) in _basket)
            GlassListRow(title: Text(name), detail: Text(price)),
        ],
      ),
    ),
  ),
),
```

At the bottom the bar comes after the content in reading order, at the top before it, so a screen
reader meets them where they stand.

## Ride on the keyboard

`GlassKeyboardBar` is a bar for typing: it stands at the bottom of the page, and on top of the
software keyboard while that shows.

*Recording: A tap on the message field raises the keyboard with the field on top of it. A message is typed and sent, and a drag on the conversation lowers the keyboard again.*

The keyboard is drawn by the demo; on a phone it is the system's.

```dart
@override
Widget build(BuildContext context) => GlassPageScaffold(
  navigationBar: const GlassNavigationBar(title: Text('Rowan')),
  resizeToAvoidBottomInset: false,
  child: GlassKeyboardBar(
    bar: _Composer(draft: _draft, onSend: _send),
    child: GlassContentScroll(
      keyboardDismissBehavior: GlassKeyboardDismissBehavior.interactive,
      child: ListView(
        reverse: true,
        children: [
          for (final (text, mine) in _messages.reversed)
            _Bubble(text, mine: mine),
        ],
      ),
    ),
  ),
);
```

On iOS, under a [`GlassScope`](guide/scope), the bar moves on the keyboard's own spring, toward the
height the system announces, so the two travel as one. Where nothing announces it, as on Android, the
bar follows the keyboard's height frame by frame.

Set `GlassContentScroll.keyboardDismissBehavior` to `interactive`, and a finger that drags down into
the keyboard takes the bar and the keyboard down together. Where the keyboard can't be dragged, the
drag dismisses it.

`gap` is the space between the bar and the keyboard, 8 points unless you say otherwise. With no
keyboard the bar stands on the bottom safe area, without the gap.

**Turn off resizeToAvoidBottomInset** A page ends its content at the keyboard by default. Your bar then still stands above the keyboard, but
it follows the page's end frame by frame and loses the spring. Set
`GlassPageScaffold.resizeToAvoidBottomInset` to false, as the demo does, and leave the keyboard to
the bar.

The content needs nothing for this. While the keyboard is up its bottom padding reaches the top of
the bar, and it sees no keyboard inset of its own, so nothing in it moves away twice. For a chat, give
the list `reverse: true`: the last message then stays above the bar as it rises.

## Which one to use

| You want | Use |
| --- | --- |
| A row under the title, above the toolbar or over the tabs | `GlassSafeAreaBar` |
| A field or a formatting row that follows the keyboard | `GlassKeyboardBar` |
| To replace the navigation bar or toolbar altogether | [`GlassScaffoldBar`](widgets/scroll-edge#tell-a-page-about-a-bar-of-your-own) |
| A line of text under the title | `GlassNavigationBar.subtitle` |

## Test it

`GlassTestKeyboard` stands in for the software keyboard. Give it to the test's scope and raise it as
iOS would:

```dart
testWidgets('the composer rides on the keyboard', (tester) async {
  final keyboard = GlassTestKeyboard();
  await tester.pumpWidget(
    GlassTestApp(keyboardReader: keyboard, home: const ChatPage()),
  );
  await tester.raiseGlassKeyboard(keyboard, height: 336);

  final page = tester.getRect(find.byType(ChatPage));
  final composer = tester.getRect(find.byType(Composer));
  expect(composer.bottom, page.bottom - 336 - 8);
});
```

`lowerGlassKeyboard` takes it away again, and `dragGlassKeyboard` moves it under a finger.

## Reference

### GlassSafeAreaBar

- `edge`: `AxisDirection`. The edge: [`AxisDirection.up`](https://api.flutter.dev/flutter/painting/AxisDirection.html#up) under the navigation bar, [`AxisDirection.down`](https://api.flutter.dev/flutter/painting/AxisDirection.html#down) above the toolbar or tab bar.
- `bar`: `Widget`. The bar, as wide as the content and as tall as it lays out.
- `child`: `Widget`. The content, usually a `GlassContentScroll`.

### GlassKeyboardBar

- `bar`: `Widget`. The bar.
- `child`: `Widget`. The content, usually a `GlassContentScroll`.
- `gap`: `double`, by default `8`. The space between the keyboard and the bar; 8 points by default.

- GlassKeyboardBar: A bar of the app's own that rides on the software keyboard at the bottom of its content, such as a message composer or a toolbar of its own: the content keeps clear of the bar and of the keyboard under it.
- GlassSafeAreaBar: A bar of the app's own at the top or bottom edge of a page's content, under the navigation bar or above the toolbar: the content keeps clear of it and the scroll edge effect lies under it, as under the page's own bars.
