---
title: Full-screen presentation
names: GlassFullScreenTransition, glassFullScreenRoute, showGlassFullScreen
---

# Full-screen presentation

Covers the whole window with a page of its own, bars and tabs included. For a task that needs all the room, such as a camera, a photo or a boarding pass.

*Recording: A tap on Boarding pass slides a page up over the whole screen with a code, the flight and the seat. Its close button slides it back down.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const RidePage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(0, 0.86),
    child: GlassButton.prominent(
      onPressed: () => showGlassFullScreen<void>(
        context: context,
        semanticLabel: 'Boarding pass',
        builder: (context) => const BoardingPass(),
      ),
      child: const Text('Boarding pass'),
    ),
  );
}

class const BoardingPass({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('Boarding pass'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.xmark),
          semanticLabel: 'Close',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    ),
    child: ListView(
      children: const [
        Padding(
          padding: EdgeInsets.fromLTRB(20, 28, 20, 20),
          child: Icon(CupertinoIcons.qrcode, size: 240),
        ),
        GlassListSection(
          footer: Text('Be at the gate by 9:10.'),
          children: [
            GlassListRow(title: Text('Flight'), detail: Text('KX 204')),
            GlassListRow(title: Text('Gate'), detail: Text('B12')),
            GlassListRow(title: Text('Seat'), detail: Text('14A')),
          ],
        ),
      ],
    ),
  );
}
```

## Use it

`showGlassFullScreen` slides a page up over everything the app shows and returns a future. `Navigator.pop`
closes it, and what you pass is the result.

No gesture closes a page that slid up, so always give it a button that does. Android's back closes it as
well, and its back gesture drags the page down under the finger.

Use it where a [sheet](widgets/sheet) would be too small or too easy to dismiss. To go deeper into the
same task, [push a page](widgets/page-route), which keeps the back button and the tab bar.

`semanticLabel` names the page for a screen reader as it opens. `onDismissed` runs once it has gone,
while the future completes as it starts to leave.

The page goes on the app's outermost navigator, so glass on it needs a `GlassScope`
[above that navigator](guide/scope#put-it-above-the-navigator). `level: PresentationLevel.page` puts it on
the nearest navigator instead, which leaves the bars and tabs around that one in view.

## Grow it out of a photo

Give it the `MotionSource` of a `GlassZoomSource` and the page zooms out of that widget. It also gets a way
back by hand: a drag down, a swipe from the leading edge or a pinch shrinks the page under the finger, and
letting go sends it into the source.

*Recording: A tap on a photo in a grid zooms it to the whole screen. A drag down shrinks the photo under the finger and lets it go back to its place in the grid.*

```dart
final _source = MotionSource();

void _open() => showGlassFullScreen<void>(
  context: context,
  source: _source,
  semanticLabel: widget.name,
  builder: (context) => PhotoPage(widget.photo),
);

@override
Widget build(BuildContext context) => GestureDetector(
  onTap: _open,
  child: ClipRSuperellipse(
    borderRadius: BorderRadius.circular(20),
    child: GlassZoomSource(
      source: _source,
      borderRadius: BorderRadius.circular(20),
      child: Image(
        image: widget.photo,
        semanticLabel: widget.name,
        fit: BoxFit.cover,
      ),
    ),
  ),
);
```

Match `GlassZoomSource.borderRadius` to the corners you draw, so the page starts from the same shape.
Clip the photo outside the `GlassZoomSource`, as the demo does: the zoom stretches the source's child,
and corners cut inside it would stretch along. The page below dims by 15 percent black, or by your
`zoomDimmingColor`. The source is hidden meanwhile, and the page returns to wherever it is by then. A
source that isn't on screen as the page opens leaves it to the `transition` below.

A list in the page keeps its scrolling, and a drag down that begins at its top moves the page. The list
has to be the page's primary scroll view for that: one without a `controller`, and on a desktop with
`primary: true`. Any other list keeps every drag along its axis. To hold the gesture back in other
cases, such as while a photo is zoomed in, answer `zoomDismissShouldBegin`, which is asked as each one
starts:

```dart
showGlassFullScreen<void>(
  context: context,
  source: source,
  zoomDismissShouldBegin: () => !zoomedIn,
  builder: (context) => const PhotoPage(),
)
```

The gestures are the same as on a pushed page that zooms, where [Pull it
back](widgets/page-route#pull-it-back) describes them. Android's back gesture isn't one of them: the
page shrinks into its source once the gesture is done.

## Bring it in your own way

`transition` replaces the slide. Extend `GlassFullScreenTransition` and wrap the page in something that
follows the progress, from 0 to 1 and back:

*Recording: A tap on a camera button opens the viewfinder through a circle that grows from the button. Closing it shrinks the circle again.*

```dart
class const Iris() extends GlassFullScreenTransition {
  @override
  MotionAnimation get animation => const Spring.response(0.55);

  @override
  Widget build(BuildContext context, FullScreenMotion motion, Widget page) =>
      ClipPath(
        clipper: _Hole(motion.select((motion) => motion.progress)),
        child: page,
      );
}

class const _Hole(final ValueListenable<double> open)
    extends CustomClipper<Path> {
  this : super(reclip: open);

  @override
  Path getClip(Size size) => Path()
    ..addOval(
      Rect.fromCircle(
        center: Alignment.bottomCenter.alongSize(size) - const Offset(0, 80),
        radius: size.longestSide * 1.1 * open.value.clamp(0, 1),
      ),
    );

  @override
  bool shouldReclip(_Hole oldClipper) => open != oldClipper.open;
}
```

`GlassFullScreenTransition.build` runs when the page builds, so hand the motion to something that
listens, such as a clipper's `reclip`, a `MotionTransition` or a painter. `select` turns it into a value of
its own. `GlassFullScreenTransition.animation` is the spring it runs on, and the sheet's when you leave
it out.

`select` needs one more import, `package:apple_liquid_glass/motion.dart`. With a `source` on screen the page
zooms, and the transition is for when there is none.

- `coverVertical`: UIKit's `coverVertical`: the page slides up from below the screen, and back down when it closes, on the sheet's critically damped spring of response 0.344.

## Let the page below show

A full-screen page stands on the system background, and once it is up the page below stops building and
painting. With `opaque: false` it has no background and the page below stays in view, without taking
touches:

*Recording: A tap on Lights out slides a dark veil with a moon and Good night up over an aurora photo, which stays visible through it. Not yet slides it away.*

```dart
Widget build(BuildContext context) => Align(
  alignment: const Alignment(0, 0.8),
  child: GlassButton(
    onPressed: () => showGlassFullScreen<void>(
      context: context,
      opaque: false,
      semanticLabel: 'Lights out',
      builder: (context) => const LightsOut(),
    ),
    child: const Text('Lights out'),
  ),
);
```

## Ask before it closes

`isDismissible: false` takes away Escape, the screen reader's dismiss and the zoom's gestures, without
telling you of a try. Back and your code still close it.

To ask first, put a `PopScope` in the page. While it refuses, back, Escape and a screen reader's dismiss
call `onDismissAttempt`, and the zoom's gestures don't start:

```dart
showGlassFullScreen<void>(
  context: context,
  onDismissAttempt: () => showGlassToast(
    context: context,
    builder: (context, toast) => const GlassToast(title: Text('Save the photo first')),
  ),
  builder: (context) => PopScope(canPop: saved, child: const PhotoPage()),
)
```

## Accessibility

- **Screen reader.** The page reads as a dialog named by `semanticLabel`, and what is below is out of
  reach.
- **Keys.** Escape closes it. Focus stays inside.
- **Reduce Motion.** A page with a source fades in place. One without still slides up.

## Test it

```dart
testWidgets('the boarding pass closes', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: RidePage()));
  await tester.tap(find.text('Boarding pass'));
  await tester.settleMotion();
  expect(find.byType(BoardingPass), findsOneWidget);

  await tester.closeGlassFullScreen();
  expect(find.byType(BoardingPass), findsNothing);
});
```

`closeGlassFullScreen`, from `apple_liquid_glass_test`, goes back as Android's button does.
`dragGlassZoomClosed` drags a page that zoomed back into its source.

## Reference

- `context`: `BuildContext`
- `builder`: `WidgetBuilder`
- `semanticLabel`: `String?`
- `isDismissible`: `bool`, by default `true`
- `opaque`: `bool`, by default `true`
- `transition`: `GlassFullScreenTransition`, by default `GlassFullScreenTransition.coverVertical`
- `source`: `MotionSource?`
- `zoomDismissShouldBegin`: `ValueGetter<bool>?`
- `zoomDimmingColor`: `Color?`
- `onDismissAttempt`: `VoidCallback?`
- `onDismissed`: `VoidCallback?`
- `routeSettings`: `RouteSettings?`
- `level`: `PresentationLevel`, by default `PresentationLevel.window`

`glassFullScreenRoute` gives the same page as a route, for a router or for `Navigator.push`.

- GlassFullScreenTransition: How a full-screen page comes in over the screen and leaves it.
- glassFullScreenRoute: The route `showGlassFullScreen` pushes, for a navigator that restores it: build it in the static builder `Navigator.restorablePush` takes, and the page comes back after the app is restarted.
- showGlassFullScreen: Shows a page over the whole screen, sliding up from the bottom, and completes with the result it is closed with.
