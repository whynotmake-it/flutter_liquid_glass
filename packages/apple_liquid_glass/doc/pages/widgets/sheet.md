---
title: Sheet
words: showModalBottomSheet, BottomSheet, DraggableScrollableSheet, modal, showCupertinoSheet
names: GlassSheet, GlassSheetBackground, GlassSheetBackgroundBuilder, GlassSheetBackgroundDetails, GlassSheetCapsule, GlassSheetController, GlassSheetDetent, GlassSheetDetentContext, GlassSheetDetentResolver, GlassSheetDragHandle, GlassSheetDragHandleBuilder, GlassSheetDragHandleDetails, GlassSheetMotionStyle, GlassSheetPlacement, GlassSheetSizing, GlassSheetStackHost, GlassSheetStyle, RawGlassSheet, RawGlassSheetBackgroundBuilder, RawGlassSheetBackgroundDetails, RawGlassSheetDragHandleBuilder, RawGlassSheetDragHandleDetails, glassSheetRoute, showGlassSheet
---

# Sheet

A panel of glass that slides up over the page, rests at the heights you choose and follows the finger between them. Use it for a side task that keeps the page in sight, such as picking a place on a map.

*Recording: A tap on a button raises a glass sheet to half the screen. A drag up takes it to full height, where the glass turns opaque, and a drag down sends it away.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const CoastPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.86),
    child: GlassButton(
      onPressed: () => showGlassSheet<void>(
        context: context,
        detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
        showDragHandle: true,
        semanticLabel: 'Coast walk',
        builder: (context) => const CoastWalk(),
      ),
      child: const Text('Coast walk'),
    ),
  );
}

class const CoastWalk({super.key}) extends StatelessWidget {
  static const _stops = [
    (CupertinoIcons.flag, 'Harbour', '9:00'),
    (CupertinoIcons.camera, 'Black cove', '9:50'),
    (CupertinoIcons.drop, 'Tide pools', '10:30'),
    (CupertinoIcons.book, 'Old chapel', '11:10'),
    (CupertinoIcons.lightbulb, 'Lighthouse', '11:40'),
    (CupertinoIcons.bag, 'Pier cafe', '12:30'),
    (CupertinoIcons.sun_max, 'Long beach', '13:15'),
    (CupertinoIcons.house, 'Home', '14:05'),
  ];

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Coast walk'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.xmark),
          semanticLabel: 'Close',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
    child: ListView(
      children: [
        GlassListSection(
          header: const Text('7.4 km, five hours'),
          children: [
            for (final (icon, stop, time) in _stops)
              GlassListRow(
                leading: Icon(icon),
                title: Text(stop),
                detail: Text(time),
                onPressed: () {},
              ),
          ],
        ),
      ],
    ),
  );
}
```

## Use it

`showGlassSheet` slides a sheet up over the whole window and returns a future. Three parameters
cover most sheets:

- `builder` builds the content. A `GlassPageScaffold` gives it a bar, but any widget will do.
- `detents` are the heights the sheet rests at. Leave them out and it opens at full height.
- `semanticLabel` is the name a screen reader announces when the sheet opens.

Close it with `Navigator.pop`. What you pass comes back from the future:

```dart {12}
final stop = await showGlassSheet<String>(
  context: context,
  detents: const [GlassSheetDetent.medium],
  semanticLabel: 'Pick a stop',
  builder: (context) => ListView(
    children: [
      GlassListSection(
        children: [
          for (final stop in stops)
            GlassListRow(
              title: Text(stop),
              onPressed: () => Navigator.of(context).pop(stop),
            ),
        ],
      ),
    ],
  ),
);
```

A sheet that is dragged away or closed by a tap beside it completes with null. The future completes
as the sheet starts to leave; `onDismissed` runs once it has gone.

The sheet goes on the app's outermost navigator, over every bar and tab. Its glass comes from a
`GlassScope` [above that navigator](guide/scope#put-it-above-the-navigator); with none there it draws
flat. `level: PresentationLevel.page` puts it on the nearest navigator instead.

## Choose where it rests

A detent is a height the sheet comes to rest at. Give several and the user drags between them, in
whatever order you list them. The sheet opens at the first one, or at `initialDetent`.
`showDragHandle: true` draws a short bar at the top, the sign that a sheet can be dragged.

*Recording: A search field floats over a city photo as a glass capsule. A drag up turns it into a half-height sheet with a list of places, another into an opaque full-height page, and a drag down back into the capsule.*

```dart
static const _bar = GlassSheetDetent.height(70);

void _showPlaces() => unawaited(
  showGlassSheet<void>(
    context: context,
    detents: const [_bar, GlassSheetDetent.medium, GlassSheetDetent.large],
    largestUndimmedDetent: GlassSheetDetent.medium,
    isDismissible: false,
    semanticLabel: 'Places',
    builder: (context) => GlassPageScaffold(
      toolbar: GlassToolbar(
        items: [
          GlassBarItem.search(
            controller: _search,
            field: GlassSearchField(
              controller: _search,
              placeholder: 'Search the city',
            ),
          ),
        ],
      ),
      child: const Places(),
    ),
  ),
);
```

- `fitted`: A detent as tall as the sheet's content (SwiftUI `presentationSizing(.fitted)`), up to the maximum.
- `medium`: UIKit's medium detent: 0.56 of the maximum in a container taller than 568 points, else 0.63.
- `large`: UIKit's large detent: the whole maximum.

Or make one: `GlassSheetDetent.height` takes points and `GlassSheetDetent.fraction` a share of the
room, from 0 to 1. Every height is measured from the safe area at the bottom, so a sheet of 300
points shows 300 points of content on any phone.

A detent of 100 points or less is a capsule. It floats 28 points from the sides and the bottom, and
the toolbar of a `GlassPageScaffold` in it moves to its middle, as the search field above does. Content
of your own can follow the change through `GlassSheet.maybeCapsuleOf`:

- `share`: `double`. How far the sheet has become its capsule, from 0 (a sheet) to 1.
- `height`: `double`. The height of the capsule the sheet heads to, or 0 before the sheet is laid out.

### Fit the content

`GlassSheetDetent.fitted` is as tall as the content asks to be, up to the full height. When the
content grows, so does the sheet.

*Recording: A switch in a short sheet turns on, two more rows appear and the sheet grows to hold them. The switch turns off and it shrinks back.*

```dart
Widget build(BuildContext context) => Align(
  alignment: const Alignment(0, 0.86),
  child: GlassButton(
    onPressed: () => showGlassSheet<void>(
      context: context,
      detents: const [GlassSheetDetent.fitted],
      semanticLabel: 'Watering',
      builder: (context) => const Watering(),
    ),
    child: const Text('Watering'),
  ),
);
```

Give it content with a height of its own, such as a `Column` with `MainAxisSize.min`. A list takes all
the room it is offered, so a fitted sheet around one stands at full height.

### Work a height out

`GlassSheetDetent.custom` calls you with the room there is and rests at the points you return. Return
null and the detent is off: the sheet doesn't stop there, and one that rests there moves to the
nearest that is on.

```dart
final list = GlassSheetDetent.custom(
  (context) => remaining == 0
      ? null
      : math.min(remaining * 52 + 96, context.maximum * 0.8),
  identifier: 'remaining',
);
```

- `maximum`: `double`. The largest value a detent can have: the container's height less its top and bottom safe areas, as UIKit's `maximumDetentValue`.
- `container`: `Size`. The size of the container the sheet is laid out in.
- `resolvedValueOf`: `double? Function(GlassSheetDetent detent)`. The value a detent of the sheet has in this context, or null where it is an inactive custom detent, as UIKit's `resolvedValueInContext:`.
- `horizontalSizeClass`: `GlassSizeClass`. How much room the sheet's window has across.
- `verticalSizeClass`: `GlassSizeClass`. How much room the sheet's window has from top to bottom.

The sheet calls it when the room changes. When something else it reads changes, such as `remaining`
here, call `GlassSheetController.invalidateDetents`. Give it an `identifier` if you build it in a
`build` method: two custom detents with the same one are the same detent to the sheet.

`GlassSheetDetentContext.resolvedValueOf` gives the height of another detent, so you can say "a third of
medium". A detent can't ask for its own.

## Glass that turns opaque

Below full height the sheet is one piece of liquid glass, 8 points in from the sides and the bottom. Its
content is laid out at the full width of the window and drawn a little smaller to fit, so text doesn't
rewrap on the way up. Drag it to `GlassSheetDetent.large` and it docks: it reaches the edges of the
window, and the glass gives way to a solid background, white or, in the dark, a gray one step above
black. A long read then has nothing moving behind it.

The change is tied to the finger, about halfway between the last floating detent and the top, so you
can drag back and forth across it. Content follows by itself: a `GlassListSection` is a gray film on the
glass and a solid card once the sheet docks, and a `GlassPageScaffold` lets the glass through until then.

In light mode those cards are white, and so is the sheet. Give the sheet the gray of a grouped list to
set them apart:

```dart {4}
showGlassSheet<void>(
  context: context,
  detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
  style: const GlassSheetStyle(backgroundColor: GlassColors.systemGroupedBackground),
  builder: (context) => const CoastWalkPage(),
)
```

On a phone, a sheet whose only detent is `GlassSheetDetent.large` is never glass. Give it a second
detent, or a `GlassSheetDetent.fraction` of 0.9, if you want to see through it.

## Scroll and drag in one motion

A list in the sheet and the sheet itself share one finger. Drag up from a half-height sheet and it
grows first, then the same drag scrolls the list. Drag down and the list returns to its top, then the
sheet comes down.

*Recording: One drag up on a list of songs raises the sheet to full height and then scrolls the list. One drag down scrolls it back and lowers the sheet.*

```dart
Widget build(BuildContext context) => Align(
  alignment: const Alignment(0, 0.86),
  child: GlassButton(
    onPressed: () => showGlassSheet<void>(
      context: context,
      detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
      showDragHandle: true,
      semanticLabel: 'Up next',
      style: const GlassSheetStyle(
        backgroundColor: GlassColors.systemGroupedBackground,
      ),
      builder: (context) => const UpNext(),
    ),
    child: const Text('Up next'),
  ),
);
```

To scroll at half height without growing, as a map app's list does, pass `scrollingExpandsSheet:
false`. The band at the top still drags the sheet.

**Three lists that need the sheet's controller** A `ListView` takes the sheet's scroll controller by itself where it would take the
`PrimaryScrollController`: on iOS and Android, with no `controller` of its own. Pass
`GlassSheet.scrollControllerOf(context)` as its `controller` when the app also runs on desktop or the web,
when the list lies under a `Navigator` inside the sheet, or when you want to scroll it from code.
Without it the list scrolls but never moves the sheet.

## Keep the page in use

A sheet dims the page and takes its touches. Name a `largestUndimmedDetent` and it does neither up to
that detent, so the page and the sheet are both live. A map with its place card works this way:

*Recording: Three glass pins stand over a mountain photo with a short sheet under them. A tap on each pin changes what the sheet shows, while it stays up.*

```dart
void _show(Hut hut) {
  _shown.value = hut;
  if (_sheet.isAttached) return;
  showGlassSheet<void>(
    context: context,
    controller: _sheet,
    detents: const [GlassSheetDetent.height(196), GlassSheetDetent.large],
    largestUndimmedDetent: const GlassSheetDetent.height(196),
    showDragHandle: true,
    semanticLabel: 'Hut',
    builder: (context) => ValueListenableBuilder(
      valueListenable: _shown,
      builder: (context, hut, _) => HutDetails(hut),
    ),
  );
}
```

Touches above the sheet go to the page. A drag that starts on the page and crosses the sheet's top
edge picks the sheet up.

### Move it from code

A `GlassSheetController` reads and moves the sheet from the page that shows it:

```dart
sheet.animateTo(GlassSheetDetent.large);
```

It is a `Listenable` that tells of each new detent. Check `GlassSheetController.isAttached` before you
read `GlassSheetController.detent`, which throws while no sheet is up; moving a sheet that isn't there
does nothing. You make the controller, so you dispose it.

Inside the sheet, `GlassSheet.of(context)` gives the same things and rebuilds you when the detent
changes. That is how content shows more at full height:

```dart
Widget build(BuildContext context) {
  final sheet = GlassSheet.of(context);
  return Column(
    children: [
      const Text('Coast walk'),
      if (sheet.detent.isLarge) const Expanded(child: CoastWalkPage()),
    ],
  );
}
```

Content that also stands on a page outside a sheet asks `GlassSheet.maybeOf`, which gives null there.

The controller and `GlassSheet.of` both have `setDetents`, which swaps the heights of a sheet that is
up: a search that opens to full height only, a checkout step that fits its content. The sheet stays at
the detent it has if the new list holds it, else goes to `selected`, else to the nearest.
`largestUndimmedDetent` is set by the same call, and leaving it out dims the page.

```dart
sheet.setDetents(
  const [GlassSheetDetent.medium, GlassSheetDetent.large],
  selected: GlassSheetDetent.large,
  largestUndimmedDetent: GlassSheetDetent.medium,
);
```

`onDetentChanged` tells of the user's own choices, by finger, key or screen reader. It is silent
when your code moves the sheet.

## Navigate inside it

Put a `Navigator` in the builder and the sheet holds a flow of its own, with a back button and the
swipe back from the edge. The sheet stays where it is while its pages change.

*Recording: A tap on Camps in a half-height sheet pushes a second page inside it, with a back button that returns to the first.*

```dart
void _addStop(BuildContext context) => showGlassSheet<void>(
  context: context,
  detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
  semanticLabel: 'Add a stop',
  builder: (sheet) => Navigator(
    onGenerateRoute: (settings) => GlassPageRoute<void>(
      settings: settings,
      builder: (context) => StopKinds(
        onClose: () => Navigator.of(sheet).pop(),
      ),
    ),
  ),
);
```

The inner navigator changes three things:

- `Navigator.of(context).pop()` in one of its pages pops that page. To close the whole sheet, pop with
  the context the sheet's `builder` got, as `sheet` above.
- Its lists are cut off from the sheet's scroll controller. Hand them
  `GlassSheet.scrollControllerOf(context)`, as in the whole demo.
- Android's back closes the whole sheet from any of its pages. Wrap the navigator in Flutter's
  `NavigatorPopHandler` to have back return a page first. A drag down and a tap on the dimmed page then
  do the same, until the first page shows.

## Ask before it closes

`isDismissible: false` keeps the sheet up against everything but your code and Android's back. A drag
down pulls it a little way and it springs back. `onDismissAttempt` tells you someone tried; a pull of a
few points doesn't count.

*Recording: A drag down on a note's sheet pulls it a little and lets it spring back, and an alert asks whether to discard the note. Discard closes both.*

```dart
Future<void> _write(BuildContext context) => showGlassSheet<void>(
  context: context,
  isDismissible: false,
  onDismissAttempt: () => _askToDiscard(context),
  semanticLabel: 'New note',
  builder: (context) => const NoteDraft(),
);

Future<void> _askToDiscard(BuildContext context) async {
  final chosen = await showGlassAlert(
    context: context,
    title: const Text('Discard this note?'),
    actions: const [
      GlassAlertAction.cancel(child: Text('Keep')),
      GlassAlertAction.destructive(child: Text('Discard')),
    ],
  );
  if (chosen?.isDestructive ?? false) {
    if (context.mounted) Navigator.of(context).pop();
  }
}
```

To guard only some of the time, leave the sheet dismissible and put a `PopScope` in its content. While
`canPop` is false the sheet resists the drag the same way, and Android's back is held too:

```dart {2}
Widget build(BuildContext context) => PopScope(
  canPop: saved,
  child: const Draft(),
);
```

| What closes it | By default | `isDismissible: false` | `PopScope(canPop: false)` |
| --- | --- | --- | --- |
| `Navigator.pop` | yes | yes | yes |
| Android's back, `Navigator.maybePop` | yes | yes | no, calls `onDismissAttempt` |
| A drag down past the smallest detent | yes | no, calls `onDismissAttempt` | no, calls `onDismissAttempt` |
| A tap on the dimmed page | yes | no, calls `onDismissAttempt` | no, calls `onDismissAttempt` |
| Escape, a screen reader's dismiss | yes | no | no, calls `onDismissAttempt` |

## On a wide window

On an iPad or in a desktop window at least 986 points across, a sheet floats clear of the edges,
centered, and is glass at every detent. It is 936 points wide, or 928 in a window that is wider than
tall and at least 1024 points tall. A narrower window hangs it from the bottom, as a phone does.

For a short task there, ask for a card in place of the page:

*Recording: In a wide window a tap opens a glass card in the middle with a short form. The check mark closes it.*

```dart
Widget build(BuildContext context) => Align(
  alignment: const Alignment(0, 0.86),
  child: GlassButton(
    onPressed: () => showGlassSheet<void>(
      context: context,
      sizing: GlassSheetSizing.form,
      semanticLabel: 'New trip',
      builder: (context) => const NewTrip(),
    ),
    child: const Text('New trip'),
  ),
);
```

`GlassSheetSizing.form` goes by the longer side of the screen, whatever the size of the window: 540 x 620
points on a screen up to 1024 points long, 620 x 700 from 1590 points, and 580 x 660 in between, as on
the 11 and 13 inch iPads. `GlassSheetStyle.formSize` sets your own. The
card doesn't follow a drag, but a flick down or a pull of 450 points closes it. Its content reads a
compact width, so a page you built for a phone fits. On a phone the same call is an ordinary sheet.

### Beside the page

Give a form sheet a detent other than `GlassSheetDetent.large` and it stands as a column that drags
between its heights. `placement` picks the side:

*Recording: A narrow glass sheet stands at the right of a wide window over a coast photo. A drag up takes it to full height and a drag down back to half.*

```dart
void _showLayers() => unawaited(
  showGlassSheet<void>(
    context: context,
    sizing: GlassSheetSizing.form,
    placement: GlassSheetPlacement.trailing,
    detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
    largestUndimmedDetent: GlassSheetDetent.large,
    showDragHandle: true,
    semanticLabel: 'Map layers',
    style: const GlassSheetStyle(formSize: Size(340, 620)),
    builder: (context) => const MapLayers(),
  ),
);
```

- `automatic`: The system's choice: the middle.
- `leading`: 25 points in from the window's leading side.
- `center`: In the middle of the window.
- `trailing`: 25 points in from the window's trailing side.

In a phone held sideways there is no room to share, so a sheet covers the window at every detent. A
drag down still closes it. On a phone with an upright fold it stands to the left of it.

## Grow it out of what was tapped

Give the sheet and the control that opens it the same `MotionSource`, and the sheet grows out of the
control and shrinks back into it. From a glass button the two are one body of glass on the way:

*Recording: A round glass button swells and flows up into a half-height glass sheet. A tap beside the sheet pours it back into the button.*

```dart
Widget build(BuildContext context) => Align(
  alignment: const Alignment(0, 0.88),
  child: GlassZoomSource(
    source: _source,
    child: GlassButton(
      semanticLabel: 'Water the plants',
      onPressed: () => showGlassSheet<void>(
        context: context,
        source: _source,
        detents: const [GlassSheetDetent.medium],
        semanticLabel: 'Water today',
        builder: (context) => const WaterToday(),
      ),
      child: const Icon(CupertinoIcons.drop_fill),
    ),
  ),
);
```

A button of a navigation bar or a toolbar takes the source as its `zoomSource` and needs no
`GlassZoomSource`.

Anything else zooms as a card, crossfading from its own look into the sheet. Tell the
`GlassZoomSource` the card's corners so the shape carries over:

*Recording: An album cover grows into a sheet with the cover at the top and its songs below. A drag down shrinks the sheet under the finger and lets it go into the cover.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const AlbumCard({super.key}) extends StatefulWidget {
  @override
  State<AlbumCard> createState() => _AlbumCardState();
}

class _AlbumCardState() extends State<AlbumCard> {
  final _source = MotionSource(debugLabel: 'album');

  void _open() => showGlassSheet<void>(
    context: context,
    source: _source,
    semanticLabel: 'Slow tide',
    builder: (context) => const Album(),
  );

  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(-0.7, -0.6),
    child: Semantics(
      button: true,
      child: GestureDetector(
        onTap: _open,
        child: ClipRSuperellipse(
          borderRadius: BorderRadius.circular(22),
          child: GlassZoomSource(
            source: _source,
            borderRadius: BorderRadius.circular(22),
            child: Image(
              image: Photo.aurora.image,
              semanticLabel: 'Slow tide',
              width: 170,
              height: 170,
              fit: BoxFit.cover,
            ),
          ),
        ),
      ),
    ),
  );
}

class const Album({super.key}) extends StatelessWidget {
  static const _songs = ['Slow tide', 'Northbound', 'Low orbit', 'Small hours'];

  @override
  Widget build(BuildContext context) => ListView(
    padding: EdgeInsets.zero,
    children: [
      Image(image: Photo.aurora.image, height: 330, fit: BoxFit.cover),
      GlassListSection(
        children: [
          for (final song in _songs)
            GlassListRow(title: Text(song), onPressed: () {}),
        ],
      ),
    ],
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

Clip the card outside its `GlassZoomSource`, as this demo does. The zoom stretches the source's child
over the growing sheet, and corners cut inside it would stretch along.

A drag down on such a sheet shrinks it under the finger, and letting go sends it to where the source is
now. Keep the `MotionSource` in a `State`, so both sides hold the same one across rebuilds. A sheet with a
`backgroundBuilder` of its own zooms as a card from a glass button too, and under Reduce Motion every
sheet slides.

## Fields and the keyboard

The keyboard raises the sheet by its own height and stops at the full one. A `GlassPageScaffold` in the
sheet keeps its content above the keyboard; content without one reads what is covered from
`MediaQuery.viewInsetsOf`. A capsule becomes a sheet while the keyboard is up, then a capsule again.

## Show one sheet from another

Call `showGlassSheet` with a context inside a sheet and the new one stacks on it. A full-height sheet
steps back behind the new one, a shorter one hides once the new one stands. A context of the page
below would put the new sheet over both without that.

## Open it by route

`glassSheetRoute` gives the same sheet as a route, for `Navigator.push`. With a
`restorationId` it comes back, at the detent it had, after the system ends the app in the background:

```dart
@pragma('vm:entry-point')
Route<void> walkRoute(BuildContext context, Object? arguments) => glassSheetRoute(
  context: context,
  restorationId: 'walk',
  detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
  builder: (context) => const CoastWalkPage(),
);

void open(BuildContext context) =>
    Navigator.of(context, rootNavigator: true).restorablePush(walkRoute);
```

Flutter restores routes only in an app with a `restorationScopeId`. A route goes on the navigator you
push it on, so take the root one to cover the bars and tabs.

### With go_router

Call `showGlassSheet`, as anywhere else. The sheet covers the tabs, the address stays that of the page
below, and the sheet stays open if the router goes to another page meanwhile.

A sheet that a link can open needs an address of its own, and there go_router asks for a `Page`. The
package has none for a sheet. This is one:

```dart
class const SheetPage({required final Widget child, super.key})
    extends Page<void> {
  @override
  Route<void> createRoute(BuildContext context) => glassSheetRoute(
    context: context,
    routeSettings: this,
    detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
    builder: (context) => child,
  );
}
```

Its route goes under the route of the page it covers:

```dart {3,5}
GoRoute(
  path: 'walk/:id',
  parentNavigatorKey: rootKey,
  pageBuilder: (context, state) => SheetPage(
    key: ValueKey(state.matchedLocation),
    child: WalkPage(state.pathParameters['id']!),
  ),
)
```

- `context.go('/walk/7')` opens it over that page, and so does a link. A drag down, a tap beside it and
  the back gesture close it, and the address goes back.
- `rootKey` is a `GlobalKey<NavigatorState>` that `GoRouter` has as its `navigatorKey`. It puts the
  sheet over the tab bar. Without tabs, leave the line out.
- The key is the address. `state.pageKey` is the same for every walk, and a sheet that is open keeps
  the child it was opened with.

## Make it yours

Each level keeps the drag, the detents, the keys and the motion of the one before it.

As iOS draws it:

```dart
Widget build(BuildContext context) => Align(
  alignment: const Alignment(0, 0.86),
  child: GlassButton(
    onPressed: () => showGlassSheet<void>(
      context: context,
      detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
      showDragHandle: true,
      semanticLabel: 'Coast walk',
      builder: (context) => const CoastWalk(),
    ),
    child: const Text('Coast walk'),
  ),
);
```

Style:

```dart
Widget build(BuildContext context) => Align(
  alignment: const Alignment(0, 0.86),
  child: GlassButton(
    onPressed: () => showGlassSheet<void>(
      context: context,
      detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
      showDragHandle: true,
      semanticLabel: 'Teas',
      style: const GlassSheetStyle(
        backgroundColor: GlassDynamicColor.withBrightness(
          color: Color(0xFFE8F6EF),
          darkColor: Color(0xFF12342A),
        ),
        dragHandleColor: Color(0xFF1FB58F),
        cornerRadius: 18,
      ),
      builder: (context) => const Teas(),
    ),
    child: const Text('Teas'),
  ),
);
```

Your parts:

```dart
final _tank = GlassSheetStyle(
  backgroundBuilder: (context, details) => Stack(
    fit: StackFit.expand,
    children: [
      GlassSheetBackground(details: details),
      CustomPaint(painter: _Waves(details)),
    ],
  ),
  dragHandleBuilder: (context, details) => AnimatedRotation(
    turns: details.detents.indexOf(details.detent) / 2,
    duration: const Duration(milliseconds: 400),
    curve: Curves.easeOutBack,
    child: Icon(
      CupertinoIcons.chevron_up,
      size: 20,
      color: GlassColors.systemBlue.resolveFrom(context),
    ),
  ),
);

class _Waves(final GlassSheetBackgroundDetails details) extends CustomPainter {
  this : super(repaint: Listenable.merge([details.frame, details.fill]));

  @override
  void paint(Canvas canvas, Size size) {
    final height = details.frame.value.rect?.height ?? size.height;
    for (final (depth, shift) in const [(120.0, 0.0), (92.0, 2.1)]) {
      final water = Path()..moveTo(0, size.height);
      for (var x = 0.0; x <= size.width + 8; x += 8) {
        final wave = math.sin(x / 46 + height / 40 + shift) * 9;
        water.lineTo(x, size.height - depth + wave);
      }
      water.lineTo(size.width + 8, size.height);
      canvas.drawPath(water, Paint()..color = const Color(0x382E9BF0));
    }
  }

  @override
  bool shouldRepaint(_Waves oldDelegate) => details != oldDelegate.details;
}
```

Raw:

```dart
PresentationRoute<void> _ticketRoute() => PresentationRoute(
  presentation: Presentation<void, SheetMotion>(
    motion: (environment) => SheetMotion.presented(clock: environment.clock),
    dim: (motion) => motion.isLaidOut ? motion.dimOpacity * motion.dimming : 0,
    builder: (context, motion) {
      final handle = PresentationHandle.of(context);
      return RawGlassSheet(
        motion: motion,
        detents: const [GlassSheetDetent.height(300), GlassSheetDetent.medium],
        canDismiss: () => handle.canDismiss(DismissTrigger.interaction),
        onDismiss: () => handle.dismiss(DismissTrigger.interaction),
        dismissing: handle.dismissing,
        backgroundBuilder: (context, details) => const CustomPaint(
          painter: _Paper(Color(0xFFF6E7C8)),
        ),
        builder: (context) => const Ticket(),
      );
    },
  ),
);
```

To change one sheet, pass a `GlassSheetStyle` as its `style`. What you leave out comes from the theme's
sheet style, then from iOS.

- `backgroundColor`: `Color?`. The opaque fill of a sheet that fills the screen or sits under another; `GlassColors.systemBackground` at the elevated level by default: white in light and 0x1C1C1E in dark.
- `dragHandleColor`: `Color?`. The drag handle; 0x3C3C43 at 30 percent in light and 0xEBEBF5 at 30 percent in dark, tertiaryLabel's color, by default.
- `textStyle`: `TextStyle?`. The default text of the content, over 17 points in label.
- `cornerRadius`: `double?`. The radius of the sheet's corners, or null for UIKit's: 38 at the top and, below the large detent, the display's less 8 at the bottom (UIKit `preferredCornerRadius`, SwiftUI `presentationCornerRadius`).
- `formSize`: `Size?`. The card of a form sheet (`GlassSheetSizing.form`) in a tablet's window regular in width and height, as UIKit's form sheet takes the `preferredContentSize` of what it presents; null for the measured card, which follows the screen: 540 x 620 on a screen up to 1024 points long, 580 x 660 on the 11 and 13 inch iPads and 620 x 700 past 1590.
- `backgroundBuilder`: `GlassSheetBackgroundBuilder?`. Builds the sheet's background in place of `GlassSheetBackground`: the glass it floats on and the fill it docks into.
- `dragHandleBuilder`: `GlassSheetDragHandleBuilder?`. Builds what the drag handle band at the sheet's top draws in place of `GlassSheetDragHandle`.
- `motion`: `GlassSheetMotionStyle?`. The springs and the release the sheet moves on in place of the measured ones.

`backgroundColor` is the solid background the sheet has at full height, so it shows as the glass goes.
Keep it opaque, or the page shows through a docked sheet. To restyle every sheet of an app, put the style
in the theme:

```dart
GlassScope(
  theme: const GlassThemeData(
    styles: [GlassSheetStyle(cornerRadius: 24, dragHandleColor: brand)],
  ),
  child: app,
)
```

### Draw your own background and handle

`GlassSheetStyle.backgroundBuilder` draws behind the content and `GlassSheetStyle.dragHandleBuilder` in
the band at the top, in a box of 60 x 38 points. Keep `GlassSheetBackground` or `GlassSheetDragHandle` in
yours to draw over the stock look, or leave them out to replace it.

The background builder gets these, and the resolved `style`:

- `frame`: `ValueListenable<GlassFrame>`. The outline of the glass in this frame: the top corners' radius and the bottom corners' of the moment, as the sheet rounds and squares them on its way between floating and docked.
- `fill`: `ValueListenable<double>`. How far the sheet has turned from glass to its docked fill: 0 while it floats on glass, 1 once it docks opaque at its largest detent, between as it grows into the dock.
- `stance`: `SheetStance`. Where the sheet stands in its window: hanging from the bottom edge, floating clear of the edges, as a form sheet's card, or covering the window.

`frame` and `fill` change in every frame of a drag, and the builder doesn't run for them. Listen to
them: the painter above passes both to `repaint`. The handle's builder runs again as the detent changes:

- `shown`: `bool`. Whether the sheet was asked for a drag handle (`showDragHandle`).
- `detent`: `GlassSheetDetent`. The detent the sheet rests at or heads to.
- `detents`: `List<GlassSheetDetent>`. The sheet's detents.

### Change how it moves

```dart
const GlassSheetStyle(
  motion: GlassSheetMotionStyle(
    spring: Spring.response(0.5, dampingRatio: 0.7),
  ),
)
```

- `spring`: `Spring?`. The spring the sheet comes in, leaves and moves between its detents on, and its fill turns between glass and opaque on.
- `flingSpring`: `Spring?`. The spring a release at `flingVelocity` or faster settles on.
- `release`: `Projection?`. How far the velocity of a release carries the sheet's top before the sheet settles on the detent nearest to where it lands, or leaves the screen where that is nearer.
- `flingVelocity`: `double?`. The release speed, in points per second, from which a release that would settle where it started goes one detent on in its direction, or off the screen from the smallest detent, and settles on `flingSpring`.

A flick of 1000 points a second or more takes the sheet to the next detent. A slower release goes to
the detent nearest to where its speed would carry it. The sheet reads the motion once, as it opens, and
ignores it under Reduce Motion.

The sheet also swells under a finger and stretches along the drag, as a glass button does. Pass
`scalesOnTouch: false` for a sheet that keeps still.

### Start from nothing

`RawGlassSheet` is the behavior with no look: detents, drag, scroll hand-over, keyboard, keys and
semantics. It draws what `RawGlassSheet.backgroundBuilder` and `RawGlassSheet.dragHandleBuilder` give it.
You show it with a `Presentation`, which holds its `SheetMotion`, dims the page and answers Escape and
back. The demo above is a whole one.

## Accessibility

- **Screen reader.** The sheet reads as a dialog named by `semanticLabel`, and the page below is out of
  reach while it is dimmed. The dimming is a button that says "Dismiss sheet".
- **Handle.** With two detents or more, or with `showDragHandle`, a screen reader finds a "Sheet grabber"
  at the top, at least 44 points tall, that reads the detent as its value and steps through them. A finger
  that taps the top 40 points goes to the next detent, and from the largest back to the smallest, whether
  or not a handle shows. A control there keeps its taps.
- **Keys.** Tab reaches the grabber. The arrows and Page Up and Page Down go one detent, Home and End to the
  smallest and the largest. Escape closes the sheet.
- **Reduce Motion.** The sheet still slides, on the stock spring. It doesn't zoom out of a source.
- **Reduce Transparency.** The glass keeps a wide blur and a nearly flat face.

The words come from `GlassLocalizations`.

## Test it

`apple_liquid_glass_test` drags, flings and steps a sheet by any widget inside it:

```dart
testWidgets('the walk opens to full height and goes away', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: CoastWalkPage()));
  await tester.tap(find.text('Coast walk'));
  await tester.settleMotion();

  await tester.selectGlassSheetDetent(find.text('Lighthouse'), GlassSheetDetent.large);
  await tester.dragGlassSheetAway(find.text('Lighthouse'));
  expect(find.text('Lighthouse'), findsNothing);
});
```

`dragGlassSheet` moves it by points and `flingGlassSheet` lets go at a speed. `dismissGlassPresentation`
taps the dimmed page.

## Reference

- `context`: `BuildContext`
- `builder`: `WidgetBuilder`
- `detents`: `List<GlassSheetDetent>`, by default `const [GlassSheetDetent.large]`
- `initialDetent`: `GlassSheetDetent?`
- `largestUndimmedDetent`: `GlassSheetDetent?`
- `showDragHandle`: `bool`, by default `false`
- `isDismissible`: `bool`, by default `true`
- `scrollingExpandsSheet`: `bool`, by default `true`
- `scalesOnTouch`: `bool`, by default `true`
- `style`: `GlassSheetStyle?`
- `semanticLabel`: `String?`
- `onDetentChanged`: `ValueChanged<GlassSheetDetent>?`
- `controller`: `GlassSheetController?`
- `onDismissAttempt`: `VoidCallback?`
- `onDismissed`: `VoidCallback?`
- `routeSettings`: `RouteSettings?`
- `sizing`: `GlassSheetSizing`, by default `GlassSheetSizing.page`
- `placement`: `GlassSheetPlacement`, by default `GlassSheetPlacement.automatic`
- `level`: `PresentationLevel`, by default `PresentationLevel.window`
- `source`: `MotionSource?`

- GlassSheet: What a sheet's content can do with its sheet.
- GlassSheetBackground: A glass sheet's background, the default one and a part a `GlassSheetStyle.backgroundBuilder` may keep: liquid glass in the outline of `GlassSheetBackgroundDetails.frame` while the sheet floats, and the background color as it docks, faded in by `GlassSheetBackgroundDetails.fill`.
- GlassSheetBackgroundBuilder: Builds a glass sheet's background from `details`; it runs when the sheet's placement or look changes, not as the sheet moves.
- GlassSheetBackgroundDetails: What a `GlassSheetBackgroundBuilder` builds a sheet's background from: the sheet's (`RawGlassSheetBackgroundDetails`) and its look.
- GlassSheetCapsule: How far a sheet has become a capsule, as a page in it reads it.
- GlassSheetController: Reads and moves a sheet from the code that showed it, as `GlassSheet.of` does from inside the sheet.
- GlassSheetDetent: A height a sheet rests at, after UISheetPresentationController.Detent.
- GlassSheetDetentContext: What a custom detent's resolver reads: the room the sheet has, the size classes of its window and the values of the sheet's other detents.
- GlassSheetDetentResolver: Computes a custom detent's value from what its `context` says of the sheet's room: a height in points, or null to make the detent inactive.
- GlassSheetDragHandle: A glass sheet's drag handle, the default one and a part a `GlassSheetStyle.dragHandleBuilder` may keep: a 60 by 4 point stadium in the drag handle color, or nothing where the sheet has no drag handle (`GlassSheetDragHandleDetails.shown`).
- GlassSheetDragHandleBuilder: Builds what a glass sheet's drag handle band draws from `details`; it runs when the detent, the detents or the drag handle change, not as the sheet moves.
- GlassSheetDragHandleDetails: What a `GlassSheetDragHandleBuilder` builds the inside of a sheet's drag handle band from: the sheet's (`RawGlassSheetDragHandleDetails`) and its look.
- GlassSheetMotionStyle: The springs and the release a glass sheet moves on in place of the measured iOS 27 ones; a null field leaves it to the theme's style, then the measured motion.
- GlassSheetPlacement: Where a form sheet with detents stands in a tablet's regular window.
- GlassSheetSizing: How a sheet sizes in a window regular in width and height on a tablet, as an iPad's is; on a phone, the iPhone Duo included, both sizings are the page sheet.
- GlassSheetStackHost: The stack a `RawGlassSheet` holds for what is shown from inside it.
- GlassSheetStyle: The look of sheets, and of popovers that adapt to one; a null field leaves it to the theme's style, then the default.
- RawGlassSheet: The behaviour of an iOS 27 sheet, around a background, a drag handle and content its builders draw: the core `showGlassSheet` builds its sheet on.
- RawGlassSheetBackgroundBuilder: Builds a `RawGlassSheet`'s background from `details`; it runs when the sheet's placement or the builder changes, not as the sheet moves.
- RawGlassSheetBackgroundDetails: What a `RawGlassSheetBackgroundBuilder` builds a sheet's background from.
- RawGlassSheetDragHandleBuilder: Builds what a `RawGlassSheet`'s drag handle band draws from `details`; it runs when the detent, the detents, the drag handle or the builder change, not as the sheet moves.
- RawGlassSheetDragHandleDetails: What a `RawGlassSheetDragHandleBuilder` builds the inside of a sheet's drag handle band from.
- glassSheetRoute: The route `showGlassSheet` pushes, for a navigator that restores it: build it in the static builder `Navigator.restorablePush` takes, as Flutter's `CupertinoSheetRoute` is pushed, and the sheet comes back after the app is restarted, at the detent it rested at under `restorationId`; a form sheet (`GlassSheetSizing.form`) has no detent of its own to restore.
- showGlassSheet: Shows an iOS 27 sheet over the page and completes with the result it is closed with.
