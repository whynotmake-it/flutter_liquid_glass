---
title: Page transitions
words: MaterialPageRoute, CupertinoPageRoute, MaterialPage, Hero, swipe back, back gesture, container transform
names: GlassPage, GlassPageRoute, GlassZoomSource
---

# Page transitions

Pushes pages that slide in under one shared bar, follow a finger back, or zoom out of the card that opened them.

*Recording: A tap on a trip card pushes its page. The add button leaves the bar, the More button stays, a back button and a toolbar appear. Then a finger drags the page back from the left edge and the bar turns back with it.*

```dart
import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const TripsPage({super.key}) extends StatelessWidget {
  static const _trips = [
    (Photo.coast, 'Big Sur'),
    (Photo.dunes, 'Erg Chebbi'),
    (Photo.alpine, 'Dolomites'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Trips'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.add),
          semanticLabel: 'Add a trip',
          onPressed: () {},
        ),
        GlassBarItem(
          icon: const Icon(CupertinoIcons.ellipsis),
          semanticLabel: 'More',
          onPressed: () {},
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          for (final (photo, name) in _trips)
            GestureDetector(
              onTap: () => unawaited(
                Navigator.of(context).push(
                  GlassPageRoute<void>(
                    title: name,
                    builder: (context) => TripPage(photo, name),
                  ),
                ),
              ),
              child: TripCard(photo, name),
            ),
        ],
      ),
    ),
  );
}

class const TripPage(final Photo photo, final String name, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTraitsOverride(
    data: const GlassTraitsOverrideData(brightness: Brightness.dark),
    child: GlassPageScaffold(
      navigationBar: GlassNavigationBar(
        title: Text(name),
        trailing: [
          GlassBarItem(
            icon: const Icon(CupertinoIcons.ellipsis),
            semanticLabel: 'More',
            onPressed: () {},
          ),
        ],
      ),
      toolbar: GlassToolbar(
        items: [
          GlassBarItem(
            icon: const Icon(CupertinoIcons.map),
            semanticLabel: 'Map',
            onPressed: () {},
          ),
          const GlassBarSpacer.flexible(),
          GlassBarItem.prominent(
            label: const Text('Start'),
            onPressed: () {},
          ),
        ],
      ),
      child: SizedBox.expand(
        child: Image(image: photo.image, fit: BoxFit.cover),
      ),
    ),
  );
}

class const TripCard(final Photo photo, final String name, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
    child: ClipRSuperellipse(
      borderRadius: BorderRadius.circular(26),
      child: SizedBox(
        height: 200,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image(image: photo.image, fit: BoxFit.cover),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.center,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0x99000000)],
                ),
              ),
            ),
            Align(
              alignment: AlignmentDirectional.bottomStart,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  name,
                  style: const TextStyle(
                    color: Color(0xFFFFFFFF),
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## Use it

`GlassPageRoute` is a `PageRoute`, so you push it as you push a `CupertinoPageRoute`. When the page
below is a glass page too, the new page's `GlassNavigationBar` adds the back button by itself. Over
any other route, such as the `home` of a `MaterialApp`, it adds none:
[In an app you already have](guide/existing-app) shows how to put one in.

- `builder` builds the page, usually a `GlassPageScaffold`.
- `title` names the page. A screen reader announces it as the page opens, and it stands in for the
  bar's title when the back button of the next page needs a name.

To make it the transition of every page, give it to the app. Named routes and `home` then use it
too:

```dart {2-3}
WidgetsApp(
  pageRouteBuilder: <T>(settings, builder) =>
      GlassPageRoute<T>(settings: settings, builder: builder),
  color: brand,
  builder: (context, child) => GlassScope(child: child!),
  home: const HomePage(),
)
```

`GlassScope` goes above the navigator, in `builder`, so pages, sheets and menus all draw their glass
under it.

## Bars that turn into each other

The glass pages of a navigator share one bar. While the pages slide under it, its capsules stay in
place and change into those of the next page. The bar decides what stays by looking at each item:

1. Items with the same `key` are the same item.
2. Without keys, items whose `Icon` shows the same glyph are.
3. Without an icon, items whose `Text` has the same words are.

An item both pages have keeps its place or travels to its new one. The rest fade, and the capsule
around them grows or shrinks to fit. In the demo above the More button is on both pages, so it never
leaves the screen. Where two items mean the same thing and look different, or show an image in place
of an `Icon`, give both the same key:

```dart
GlassNavigationBar(
  title: const Text('Trips'),
  trailing: [
    GlassBarItem(
      key: const ValueKey('save'),
      icon: const Icon(CupertinoIcons.heart),
      semanticLabel: 'Save',
      onPressed: open,
    ),
  ],
)
```

A `GlassBarCustomItem` matches nothing on another page until it has a key. Where one of the two
pages has no navigation bar, the whole bar slides aside with the page.

Alerts, sheets and menus pushed after the page cover the bar. [Navigation bar](widgets/navigation-bar)
has the bar itself, and [Bar items](widgets/bar-items) what goes in it.

## Swipe back

A finger takes the page back from anywhere on it, and the page follows it one to one:

- **From the leading edge** the swipe begins after 15 points. The edge is about a tenth of a phone's
  portrait width, and 13 points on tablets and desktops.
- **From anywhere else** it begins after 30 points, and only within about 40 degrees of level. A
  slider, a carousel or a list that claims the touch first keeps it.

Let go and the page goes by where it would be 0.35 seconds later at the finger's speed. Past half its
width, or 187.5 points where that is less, it pops. So a short flick is enough, and a finger that
comes to rest short of that mark puts the page back. While it returns, a finger can catch it again.
Once it is leaving, it cannot be caught.

The back button doesn't wait for a push to end: a pop during the slide turns the page around where it
is. A swipe does wait, until the page has arrived.

**Android** The predictive back gesture slides the page with the finger too. It pops the page when the gesture
  commits and returns it when the gesture is cancelled. A page that [zoomed
  out](#zoom-out-of-a-card) of a card doesn't follow the gesture, and shrinks back when it commits.

## Ask before leaving

The back button, Escape, Android's back and a screen reader's dismiss go through the page's
`PopScope`. If it refuses, the page stays and you get `onPopInvokedWithResult`, where you can ask.
`Navigator.pop` doesn't ask: call `Navigator.maybePop` from a button of your own.

*Recording: A tap on the back button of a recipe page opens an alert that asks whether to discard the changes. Keep Editing closes it.*

```dart
Future<void> _ask() async {
  final chosen = await showGlassAlert(
    context: context,
    title: const Text('Discard the changes?'),
    actions: const [
      GlassAlertAction.cancel(child: Text('Keep Editing')),
      GlassAlertAction.destructive(child: Text('Discard')),
    ],
  );
  if (mounted && (chosen?.isDestructive ?? false)) {
    Navigator.of(context).pop();
  }
}

@override
Widget build(BuildContext context) => PopScope(
  canPop: false,
  onPopInvokedWithResult: (popped, result) {
    if (!popped) unawaited(_ask());
  },
  child: _page(),
);
```

A page that refuses doesn't move under a finger either. No swipe begins on it, and
`onPopInvokedWithResult` isn't called for one. So set `canPop` to false only while there is something
to lose, or the swipe is gone for good.

## Zoom out of a card

Give the route a `source` and the page grows out of a widget and shrinks back into it. Three
steps: make a `MotionSource` in your `State`, wrap the thumbnail in a `GlassZoomSource`, and pass the
same source to the route.

*Recording: A tap on a photo in a grid zooms it to a full page. A finger then pulls the page down, it shrinks under the finger, and lands back in its place in the grid.*

```dart
static const _corners = BorderRadius.all(Radius.circular(20));

final _sources = {for (final photo in Photo.values) photo: MotionSource()};

void _open(Photo photo) => unawaited(
  Navigator.of(context).push(
    GlassPageRoute<void>(
      source: _sources[photo],
      builder: (context) => PhotoPage(photo),
    ),
  ),
);

Widget _thumbnail(Photo photo) => GestureDetector(
  onTap: () => _open(photo),
  child: ClipRSuperellipse(
    borderRadius: _corners,
    child: GlassZoomSource(
      source: _sources[photo]!,
      borderRadius: _corners,
      child: Image(image: photo.image, fit: BoxFit.cover),
    ),
  ),
);
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

The thumbnail crossfades into the page as it grows, and the page below dims and steps back a little.
`borderRadius` is the thumbnail's own corner radius, so the page's corners start from it. A glass
control as the child, such as a `GlassButton`, brings its corners along. Clip around the
`GlassZoomSource`, never inside it: the page stretches the child over itself as it grows, and a clip
inside would show its own rounded corners there.

Make one `MotionSource` per thumbnail and keep it: it is an identity, like a `LayerLink`. If its
thumbnail is not on the screen when you push, because the list scrolled it away or a link opened the
page, the page slides in instead. That choice holds for the life of the page.

The source hides while its page shows. It still takes its space and its taps.

- `source`: `MotionSource`. The source the page is pushed or the sheet shown with.
- `child`: `Widget`. The widget the page grows out of and lands in; the zoom draws it while it crossfades into the page.
- `borderRadius`: `BorderRadius`, by default `BorderRadius.zero`. The source's corners, which the zoom's corners turn from into the display's; a glass control as `child` gives its own in their place.
- `preview`: `bool`, by default `false`. Whether `child` is a context menu's lifted preview, which a page pushed with `source` commits out of as UIKit commits a tapped preview: the preview fills the growing container and fades out over its first 0.14 s while the screen behind gives way to the page's background, in place of the zoom's crossfade and dim. `GlassContextMenu` marks its own preview; an app's own preview marks it here.

### Pull it back

A zoomed page has more ways out than a sliding one:

- **Drag down**, or toward the trailing side and a little down, and the page shrinks under the finger.
  It goes back into its source when the drag, with a tenth of a second of its speed, passes 150
  points. Each of the two directions takes a slant of 22.5 degrees: a drag halfway between them does
  nothing.
- **Drag from the leading edge** inward, at any slant. This one passes at 200 points.
- **Pinch in** with two fingers. The page goes when you let go under half its size, or 200 points
  lower.

A page that scrolls keeps its scrolling. A swipe down that begins with the list at its top shrinks the
page instead, as long as that list is the page's primary scroll view. A list with a `controller` of
its own keeps every swipe along its axis, and so does one on a desktop platform until you set its
`primary` to true.

Return false from `zoomDismissShouldBegin` while the page needs those gestures itself:

```dart {3}
GlassPageRoute<void>(
  source: source,
  zoomDismissShouldBegin: () => !cropping,
  zoomDimmingColor: const Color(0x66000000),
  builder: (context) => PhotoPage(photo),
)
```

`zoomDimmingColor` is the dim over the page below, black at 15 percent unless you set it.

### Zoom out of a bar button

Bar items have a `zoomSource` of their own, because the shared bar draws them. Pass the source there
instead of wrapping the item:

*Recording: A tap on the pencil button in a toolbar grows it into a new entry's page. A tap on Done shrinks the page back into the button.*

```dart
final _compose = MotionSource();

GlassBarItem _composeItem() => GlassBarItem.prominent(
  icon: const Icon(CupertinoIcons.square_pencil),
  semanticLabel: 'New entry',
  zoomSource: _compose,
  onPressed: () => unawaited(
    Navigator.of(context).push(
      GlassPageRoute<void>(
        source: _compose,
        builder: (context) => const EntryPage(),
      ),
    ),
  ),
);
```

The same source works for `showGlassSheet` and `showGlassFullScreen`, so a card or a button can grow
into a [sheet](widgets/sheet) or a [full screen cover](widgets/full-screen) as well.

## Routers and page lists

`GlassPage` is the same transition as a `Page`, for a `Navigator` that builds its stack from a list
and for the routers on top of one. A new page at the end of the list pushes, and one you take out
pops.

```dart
class Album extends StatefulWidget {
  const Album({super.key});

  @override
  State<Album> createState() => _AlbumState();
}

class _AlbumState extends State<Album> {
  Photograph? _open;

  @override
  Widget build(BuildContext context) => Navigator(
    pages: [
      GlassPage(
        key: const ValueKey('album'),
        title: 'Album',
        child: AlbumPage(onOpen: (photo) => setState(() => _open = photo)),
      ),
      if (_open case final photo?)
        GlassPage(
          key: ValueKey(photo.id),
          title: photo.name,
          child: PhotoPage(photo),
        ),
    ],
    onDidRemovePage: (page) {
      if (page.key == ValueKey(_open?.id)) setState(() => _open = null);
    },
  );
}
```

Clear your state in `onDidRemovePage`: a swipe or the back button takes a page out without asking
your code first.

Give every page a `key`. A page with the key it had before updates in place, with its new `child`,
`zoomDismissShouldBegin` and `zoomDimmingColor`. Its `title` and `source` stay those it was pushed
with.

With go_router, return a `GlassPage` from `pageBuilder`.
[In an app you already have](guide/existing-app#with-go_router) has a whole app around it, with tabs
and a sheet:

```dart
GoRoute(
  path: '/photos/:id',
  pageBuilder: (context, state) => GlassPage<void>(
    key: state.pageKey,
    child: PhotoPage(photoOf(state.pathParameters['id']!)),
  ),
)
```

`state.pageKey` is the same for every photo, so `context.go` from one to another updates the open page
in place. `context.push` slides a new one over it.

- `child`: `Widget`. What the page shows.
- `title`: `String?`. The page's name (`GlassPageRoute.title`).
- `source`: `MotionSource?`. The source the page zooms out of and back into (`GlassPageRoute.source`), or null for a page that slides in.
- `zoomDismissShouldBegin`: `ValueGetter<bool>?`. Asked as a gesture would start to shrink a zoomed page (`GlassPageRoute.zoomDismissShouldBegin`).
- `zoomDimmingColor`: `Color?`. The dim over the page underneath a zoomed page (`GlassPageRoute.zoomDimmingColor`).
- `requestFocus`: `bool?`. Whether the page takes the focus when it is pushed ([`GlassPageRoute.requestFocus`](https://api.flutter.dev/flutter/widgets/Route/requestFocus.html)).
- `traversalEdgeBehavior`: `TraversalEdgeBehavior?`. What Tab does at the page's edges (`GlassPageRoute.traversalEdgeBehavior`).
- `directionalTraversalEdgeBehavior`: `TraversalEdgeBehavior?`. What the arrow keys do at the page's edges ([`GlassPageRoute.directionalTraversalEdgeBehavior`](https://api.flutter.dev/flutter/widgets/ModalRoute/directionalTraversalEdgeBehavior.html)).
- `name`: `String?`. The name of the route (e.g., "/settings").
- `arguments`: `Object?`. The arguments passed to this route.
- `restorationId`: `String?`. Restoration ID to save and restore the state of the [`Route`](https://api.flutter.dev/flutter/widgets/Route-class.html) configured by this page.

## In a tab, or over the tabs

Each tab of a `GlassTabScaffold` can hold a navigator of its own. `Navigator.of` finds the one
around `context`, so a push from a page in a tab slides in above that tab's page and leaves the tab
bar. To cover the tab bar as well, push on the root:

```dart
Navigator.of(context, rootNavigator: true).push(
  GlassPageRoute<void>(builder: (context) => const DetailPage()),
)
```

[Tab scaffold](widgets/tab-scaffold) has more on a stack for each tab, and
[Split view](widgets/split-view) on a stack in one of two columns.

## Accessibility

- **Screen reader.** Each page is a route of its own, named by `title`. Its dismiss gesture pops the
  page.
- **Keys.** Escape pops. `traversalEdgeBehavior` says what Tab does past the page's last widget,
  `directionalTraversalEdgeBehavior` the same for the arrow keys, and `requestFocus` whether the page
  takes the focus as it opens. Null follows the navigator.
- **Reduce Motion.** A zoomed page fades in and out in place and its source stays where it is.
- **Prefer Cross-Fade Transitions.** iOS offers this setting under Reduce Motion. Pages then
  cross-fade over half a second in place of sliding. A swipe back still slides the page, since a
  finger is moving it. No other platform reports the setting, so there every sliding page cross-fades
  while Reduce Motion is on.
- **Right to left.** Pages come from the left, and the leading edge is the right one.

## Test it

`apple_liquid_glass_test` pops pages as a user does, and waits until the page below rests:

```dart
testWidgets('a photo goes back into the album', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: HomePage()));
  await tester.tap(find.byType(GlassZoomSource).first);
  await tester.settleMotion();
  expect(find.byType(PhotoPage), findsOneWidget);

  await tester.dragGlassZoomClosed(find.byType(PhotoPage));
  expect(find.byType(PhotoPage), findsNothing);
});
```

`GlassTestApp` pushes every route as a `GlassPageRoute`. `popGlassPage` taps the back button,
`swipeGlassPageBack` swipes from the edge, and `startGlassPageBackSwipe` leaves the finger on the page at
a share of the way, for a test of what shows halfway.

## Reference

- `builder`: `WidgetBuilder`. Builds the page.
- `title`: `String?`. The page's name: what screen readers announce as it opens, and what the back button of a page above shows when this page's navigation bar has no text title (Flutter: `CupertinoPageRoute.title`).
- `source`: `MotionSource?`. The source the page zooms out of and back into, shown by a `GlassZoomSource`, or a `GlassBarButton.zoomSource`, or null for a page that slides in.
- `zoomDismissShouldBegin`: `ValueGetter<bool>?`. Asked as a finger's drag or a pinch would start to shrink a zoomed page; false keeps the page where it is, as UIKit's `ZoomOptions.interactiveDismissShouldBegin` does.
- `zoomDimmingColor`: `Color?`. The dim over the page underneath a zoomed page at full strength, as UIKit's `ZoomOptions.dimmingColor`; null for black at 15 percent.
- `settings`: `RouteSettings?`. The settings for this route.
- `requestFocus`: `bool?`. When the route state is updated, request focus if the current route is at the top.
- `traversalEdgeBehavior`: `TraversalEdgeBehavior?`. Controls the transfer of focus beyond the first and the last items of a [`FocusScopeNode`](https://api.flutter.dev/flutter/widgets/FocusScopeNode-class.html).
- `directionalTraversalEdgeBehavior`: `TraversalEdgeBehavior?`. Controls the directional transfer of focus beyond the first and the last items of a [`FocusScopeNode`](https://api.flutter.dev/flutter/widgets/FocusScopeNode-class.html).

`GlassPageRoute` extends `PresentationPageRoute`, the motion library's route for a page that moves
on springs. Extend that one for a transition of your own:
[Presentations](motion/presentations).

- GlassPage: A page of a navigator's page list: an iOS 27 page that slides in, or zooms out of a `source`, as a `GlassPageRoute` does.
- GlassPageRoute: An iOS 27 page pushed onto a navigator: it slides in over the page below, which moves aside and dims under it.
- GlassZoomSource: The widget a `GlassPageRoute` or a sheet with a `source` grows out of when it is shown and lands in when it goes (`showGlassSheet`).
