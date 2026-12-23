---
title: Popover
words: bubble, coach mark
names: GlassAnchor, GlassPopoverAdaptation, GlassPopoverAdaptsTo, GlassPopoverArrowDirection, GlassPopoverDetails, GlassPopoverGlassBuilder, GlassPopoverStyle, RawGlassPopover, glassPopoverRoute, showGlassPopover
---

# Popover

A bubble of glass that points at what it is about. Reach for it to show details or a few controls beside a button, without leaving the page.

*Recording: A tap on a round glass pin over a city photo grows a glass bubble out of it, with a cinema's name, tonight's show and a Book a seat button, which closes it.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const CinemaPin({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Align(
    alignment: const Alignment(-0.1, 0.72),
    child: Builder(
      builder: (pin) => GlassButton(
        semanticLabel: 'Old cinema',
        onPressed: () => showGlassPopover<void>(
          context: pin,
          anchor: GlassAnchor.context(pin),
          builder: (context) => const Cinema(),
        ),
        child: const Icon(CupertinoIcons.film),
      ),
    ),
  );
}

class const Cinema({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 290,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const GlassDefaultTextStyle(
            role: GlassTextRole.headline,
            child: Text('Old cinema'),
          ),
          const SizedBox(height: 6),
          const Text('Two halls and a bar. Tonight at 20:15, 34 seats left.'),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: GlassButton.prominent(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Book a seat'),
            ),
          ),
        ],
      ),
    ),
  );
}
```

## Use it

`showGlassPopover` needs a `builder` for the content and an `anchor` to point at.
`GlassAnchor.context` takes the context of the button itself, so wrap the button in a `Builder`, as the
demo does. The arrow then follows the button when the layout moves it, as when the window changes size.
Call it from a tap or later: the button has to be laid out already.

The popover grows out of the tip of its arrow and goes back into it. `Navigator.pop` closes it with a
result, which the returned future completes with. A tap beside it, Escape, Android's back, or a scroll
of the list the button is in close it with null.

The popover goes on the app's outermost navigator. Its glass comes from a `GlassScope`
[above that navigator](guide/scope#put-it-above-the-navigator); with none there it draws flat.

## Decide what a phone shows

A popover has little room on an upright phone, so there the same call opens a full-height sheet. Pass
`GlassPopoverAdaptation.none` for a popover on every screen. This is one button in a wide window:

*Recording: In a wide window a tap on a bookmark button at the top right opens a glass popover under it with a list of bookmarks. A tap on one closes it.*

```dart
Widget build(BuildContext context) => Align(
  alignment: const Alignment(0.86, -0.86),
  child: Builder(
    builder: (button) => GlassButton(
      semanticLabel: 'Bookmarks',
      onPressed: () => showGlassPopover<void>(
        context: button,
        anchor: GlassAnchor.context(button),
        builder: (context) => const Bookmarks(),
      ),
      child: const Icon(CupertinoIcons.bookmark),
    ),
  ),
);
```

On a phone the same button opens this:

*Recording: On a phone the same button raises a full-height sheet with the same list and a close button.*

A drag down closes it, but almost none of the page is left to tap, so give the content a close button.
The sheet always holds the page back, whatever `modal` says.

`GlassPopoverAdaptation` decides for each compact direction. By default a window that is compact
across gets the sheet, and one that is only compact in height, a large phone held sideways, keeps the
popover. This turns both around:

```dart
showGlassPopover<void>(
  context: button,
  anchor: GlassAnchor.context(button),
  adaptation: const GlassPopoverAdaptation(
    compactWidth: GlassPopoverAdaptsTo.popover,
    compactHeight: GlassPopoverAdaptsTo.sheet,
  ),
  builder: (context) => const Bookmarks(),
)
```

The choice is made once, as it opens, from the size class where the button is. A narrow column of a
split view counts as compact.

## Give it a size

The popover is as large as its content, as far as the window allows: it stays inside the safe area, and 10
points clear of its left and right. A `Column` with `MainAxisSize.min` in a `SizedBox` of some width is
the usual shape.

Content that takes all the room it gets, such as a list or a page scaffold, has no size of its own to
give. It gets the default size of a popover on iOS: 320 points where it would fill the width, 480 where it
would fill the height.

## Choose the side

The popover tries above the anchor, below, then the trailing and the leading side, and takes the one
where it can stay closest to the middle of the anchor. Name the arrows you accept to narrow that down.
The names say where the arrow points, so `GlassPopoverArrowDirection.up` puts the popover below:

```dart
showGlassPopover<void>(
  context: button,
  anchor: GlassAnchor.context(button),
  permittedArrowDirections: {GlassPopoverArrowDirection.up},
  builder: (context) => const Bookmarks(),
)
```

- `down`: The popover sits above its source; the arrow points down.
- `up`: The popover sits below its source; the arrow points up.
- `left`: The popover sits to the right of its source; the arrow points left.
- `right`: The popover sits to the left of its source; the arrow points right.

If no side has the room, the popover takes the best one and is squeezed into it, so let tall content
scroll. With `canOverlapAnchor` it keeps its size and slides over the anchor.

## Point at something else

The other two anchors are for what has no context of its own: `GlassAnchor.rect` takes a rectangle of
the window, such as a word in a text, and `GlassAnchor.source` a `MotionSource` that some other widget
holds. `GlassAnchor.context` also takes a `rect` inside the widget, for one bar of a chart.

```dart
GlassAnchor.rect(wordOnPage)
```

An anchor that leaves the page while the popover is up keeps its last place.

## Keep the page in use

By default the page waits: a tap beside the popover closes it and does nothing else. With `modal: false`
the page stays live: touches beside the popover go to it and leave the popover up. Escape, Android's back
and a scroll of the list around the button still close it. On a phone this needs
`GlassPopoverAdaptation.none` too, since the sheet covers the page.

*Recording: A glass pin on a dune photo is dragged across the window and back. The bubble that points at it follows and counts the distance.*

```dart
void _showDistance(BuildContext pin) => showGlassPopover<void>(
  context: pin,
  anchor: GlassAnchor.context(pin),
  modal: false,
  builder: (context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
    child: ValueListenableBuilder(
      valueListenable: _camp,
      builder: (context, camp, _) => Text(
        '${(camp.distance / 90).toStringAsFixed(1)} km from the well',
      ),
    ),
  ),
);
```

`isDismissible: false` keeps a modal popover up against a tap beside it, Escape and a scroll.
Android's back and your code still close it. `onDismissAttempt` runs for a tap beside it that was refused,
and when a `PopScope` in the content refuses to let it go.

## Make it yours

As iOS draws it:

```dart
Widget build(BuildContext context) => Align(
  alignment: const Alignment(-0.1, 0.72),
  child: Builder(
    builder: (pin) => GlassButton(
      semanticLabel: 'Old cinema',
      onPressed: () => showGlassPopover<void>(
        context: pin,
        anchor: GlassAnchor.context(pin),
        builder: (context) => const Cinema(),
      ),
      child: const Icon(CupertinoIcons.film),
    ),
  ),
);
```

Style:

```dart
void _show(BuildContext leaf) => showGlassPopover<void>(
  context: leaf,
  anchor: GlassAnchor.context(leaf),
  adaptation: GlassPopoverAdaptation.none,
  style: const GlassPopoverStyle(
    backgroundColor: Color(0x662FA866),
    textStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w600),
  ),
  builder: (context) => const SizedBox(
    width: 240,
    child: Padding(
      padding: EdgeInsets.all(20),
      child: Text('This fern likes morning light and damp soil.'),
    ),
  ),
);
```

Raw:

```dart
PresentationRoute<void> _speechRoute(GlassAnchor anchor) => PresentationRoute(
  presentation: Presentation<void, PopoverMotion>(
    motion: (environment) => PopoverMotion(clock: environment.clock),
    builder: (context, motion) => RawGlassPopover(
      anchor: anchor,
      motion: motion,
      glassBuilder: (context, details) => MotionTransition(
        opacity: details.opacity,
        child: CustomPaint(painter: _Speech(details.shape)),
      ),
      child: MotionTransition(
        opacity: motion.select((motion) => motion.opacity),
        child: const Speech('Pieces of eight, please.'),
      ),
    ),
  ),
);

class const _Speech(final PopoverShape shape) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => canvas
    ..drawPath(shape.path, Paint()..color = const Color(0xFFFFE066))
    ..drawPath(
      shape.path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = const Color(0xFF20201C),
    );

  @override
  bool shouldRepaint(_Speech oldDelegate) => shape != oldDelegate.shape;
}
```

To change one popover, pass a `GlassPopoverStyle` as its `style`. For every popover of an app, put it in
`GlassThemeData.styles`. What you leave out comes from the theme's popover style, then from iOS.

- `textStyle`: `TextStyle?`. The default text of the content, over 17 points in label.
- `backgroundColor`: `Color?`. The tint of the popover's glass, or null for clear glass (`popoverPresentationController.backgroundColor`); on a phone, where the popover presents as a sheet, the sheet's background.
- `margin`: `EdgeInsets?`. How much further in from the screen's sides the popover keeps, past the 10 points it always keeps and the safe area, as UIKit's `popoverLayoutMargins` does; none by default.

`backgroundColor` tints the glass, so give it some transparency. On a phone the same color is the solid
background of the sheet, and the page shows through what is transparent. Ask
`GlassPopoverAdaptation.adaptsTo` which of the two it will be and choose the color by that:

```dart
final opens = const GlassPopoverAdaptation().adaptsTo(GlassEnvironment.of(button));
final style = GlassPopoverStyle(
  backgroundColor: opens == GlassPopoverAdaptsTo.popover
      ? const Color(0x6634C759)
      : const Color(0xFFE3F6E8),
);
```

### Draw your own bubble

`RawGlassPopover` finds the side, moves the arrow and follows the anchor, and asks `glassBuilder` for
what to draw around the content. You show it with a `Presentation` that runs its `PopoverMotion`:

- `shape`: `PopoverShape`. The outline of the popover's content and arrow as one body, in the glass's box, which is the shape's `PopoverShape.bounds` in size.
- `opacity`: `MotionSelection<double>`. How present the popover is: 0 before it shows and once it has gone.

`PopoverShape.path` is the outline of the content and the arrow in one, in the coordinates of the box
you draw in. For glass, hand `PopoverShape.outline` to a `GlassSurface`. The content doesn't fade with the
bubble by itself: wrap it in a `MotionTransition` as the demo does.

- `anchor`: `GlassAnchor`. Where the popover points.
- `motion`: `PopoverMotion`. The popover's motion: its scale about the arrow's tip and its opacity.
- `glassBuilder`: `GlassPopoverGlassBuilder`. Builds the popover's glass.
- `child`: `Widget`. The popover's content.
- `permittedArrowDirections`: `Set<GlassPopoverArrowDirection>`, by default `GlassPopoverArrowDirection.any`. The sides of the anchor the popover may sit on, as the arrow points from them.
- `canOverlapAnchor`: `bool`, by default `false`. Whether a popover no side holds keeps its size over the anchor rather than being squeezed beside or below it (UIKit `canOverlapSourceViewRect`).
- `maxWidth`: `double?`. The widest the content may be, or null for the popover's box less 10 points and `margin` a side.
- `defaultContentSize`: `Size?`, by default `PopoverMotion.defaultContentSize`. The size of the content along a side where it takes all the room it is offered, however much, or null to lay it out within the room alone.
- `margin`: `EdgeInsets`, by default `EdgeInsets.zero`. How much further in from the box's sides the popover keeps, past the 10 points it always keeps, the safe area and the keyboard (UIKit `popoverLayoutMargins`).

## Accessibility

- **Screen reader.** The popover reads as a dialog with your `semanticLabel`. While it is modal the page is
  out of reach, and the area beside it is a button that says "Dismiss popover".
- **Keys.** Focus moves into the popover, and Tab stays there while it is modal. Escape closes it.
- **Reduce Motion.** It fades where it stands, without growing out of the arrow.
- **Right to left.** The trailing side is the left one, and it is still tried before the leading side.

## Test it

```dart
testWidgets('a tap beside the bookmarks closes them', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: ReaderPage()));
  await tester.tap(find.bySemanticsLabel('Bookmarks'));
  await tester.settleMotion();
  expect(find.byType(Bookmarks), findsOneWidget);

  await tester.dismissGlassPresentation();
  expect(find.byType(Bookmarks), findsNothing);
});
```

`dismissGlassPresentation`, from `apple_liquid_glass_test`, closes the topmost popover, action sheet or
sheet the way a tap beside it does.

## Reference

- `context`: `BuildContext`
- `builder`: `WidgetBuilder`
- `anchor`: `GlassAnchor`
- `adaptation`: `GlassPopoverAdaptation`, by default `const GlassPopoverAdaptation()`
- `permittedArrowDirections`: `Set<GlassPopoverArrowDirection>`, by default `GlassPopoverArrowDirection.any`
- `canOverlapAnchor`: `bool`, by default `false`
- `style`: `GlassPopoverStyle?`
- `semanticLabel`: `String?`
- `modal`: `bool`, by default `true`
- `isDismissible`: `bool`, by default `true`
- `onDismissAttempt`: `VoidCallback?`
- `onDismissed`: `VoidCallback?`
- `routeSettings`: `RouteSettings?`
- `level`: `PresentationLevel`, by default `PresentationLevel.window`

`glassPopoverRoute` gives the same popover as a route. A route a system restore builds again has no
button to point at yet, so give it a `GlassAnchor.rect` from its arguments.

- GlassAnchor: Where an anchored presentation, such as a popover, points: a widget, a rect on the screen, or a source a control shows.
- GlassPopoverAdaptation: How a popover adapts where its presenter's window is compact, per axis.
- GlassPopoverAdaptsTo: What a popover presents as where its presenter's window is compact.
- GlassPopoverArrowDirection: The edge of a popover that points at its source.
- GlassPopoverDetails: What a `RawGlassPopover` gives the builder of its glass.
- GlassPopoverGlassBuilder: Builds a popover's glass from `GlassPopoverDetails`.
- GlassPopoverStyle: The look of popovers; a null field leaves it to the theme's style, then the default.
- RawGlassPopover: The core of an iOS 27 popover: lays out `child` next to its `anchor` as UIKit places a popover, joins an arrow to it, and draws the glass `glassBuilder` builds under it, both growing out of the arrow's tip as `motion` runs.
- glassPopoverRoute: The route `showGlassPopover` pushes, for a navigator that restores it: build it in the static builder `Navigator.restorablePush` takes, and the popover comes back after the app is restarted.
- showGlassPopover: Shows `builder`'s content in an iOS 27 popover next to its source and completes with the result it is closed with.
