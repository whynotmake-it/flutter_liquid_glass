---
title: Growing out of a control
names: GlassSource, GlassSourceContent, GlassSourceDescription, GlassSourceScope
---

# Growing out of a control

Lets a menu, a sheet or a page grow out of a control of your own, out of its shape, its tint and its icon.

*Recording: A round teal pane of glass with a compass needle hangs over a coast. A tap turns the pane into a menu of map styles: the glass stretches out of the circle and the needle fades on it. A row is chosen and the menu flows back into the circle.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const MapStyleMenu({super.key}) extends StatefulWidget {
  @override
  State<MapStyleMenu> createState() => _MapStyleMenuState();
}

class _MapStyleMenuState() extends State<MapStyleMenu> {
  static const _styles = [
    ('Explore', CupertinoIcons.map),
    ('Satellite', CupertinoIcons.globe),
    ('Transit', CupertinoIcons.tram_fill),
  ];
  var _style = 0;

  @override
  Widget build(BuildContext context) => GlassMenuAnchor(
    menuChildren: [
      for (final (i, (title, icon)) in _styles.indexed)
        GlassMenuItem(
          title: title,
          icon: Icon(icon),
          state: i == _style ? GlassMenuItemState.on : GlassMenuItemState.off,
          onPressed: () => setState(() => _style = i),
        ),
    ],
    builder: (context, controller, child) => Compass(onTap: controller.open),
  );
}

/// A control of the app's own: a round pane of glass with a needle.
class const Compass({required final VoidCallback onTap, super.key})
    extends StatelessWidget {
  static const _tint = Color(0xCC0C5C63);

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: 'Map style',
    child: GestureDetector(
      onTap: onTap,
      child: const GlassSource(
        description: GlassSourceDescription(
          shape: LiquidOval(),
          tint: _tint,
          semanticLabel: 'Map style',
        ),
        child: GlassSurface(
          shape: LiquidOval(),
          glass: Glass.regular(tint: _tint),
          child: GlassSourceContent(
            child: CustomPaint(painter: _Needle(), size: Size.square(72)),
          ),
        ),
      ),
    ),
  );
}

class const _Needle() extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, size.height / 2)
      ..rotate(0.5);
    for (final (color, tip) in const [
      (Color(0xFFFF6A4D), -25.0),
      (Color(0xFFFFFFFF), 25.0),
    ]) {
      canvas.drawPath(
        Path()..addPolygon([
          Offset(0, tip),
          const Offset(8, 0),
          const Offset(-8, 0),
        ], true),
        Paint()..color = color,
      );
    }
    canvas.drawCircle(
      Offset.zero,
      2.5,
      Paint()..color = const Color(0xFF0C5C63),
    );
  }

  @override
  bool shouldRepaint(_Needle oldDelegate) => false;
}
```

## Use it

`GlassButton` already does this. You need it for a control that you draw: put a `GlassSource` around
its body and tell it what the body looks like.

- `shape` is the outline the glass starts from, a capsule by default.
- `tint` is the color of the glass at rest. The menu's glass starts in it and lets go of it on the
  way.
- `semanticLabel` names the menu for a screen reader, and comes from the control so that you write
  it once.

Put a `GlassSourceContent` around what stands on the glass. That is the part the menu carries along:
the needle above is drawn live on the menu's glass, so a control that changes while its menu is open
shows the change.

The control hides while the menu is out and returns in the frame the menu lands. Its touches, keys,
focus and semantics stay its own.

- `shape`: `LiquidShape`. The outline of the control's body.
- `tint`: `Color?`. The color of the control's glass at rest, or null for untinted glass.
- `semanticLabel`: `String?`. What accessibility calls the control, which names the presentation; null for the presentation's own name.

## A control without glass

Nothing here is required. A menu grows out of any widget: its glass spreads from the widget's box
while the widget fades, and gathers there again at the end.

*Recording: Three album covers stand side by side. A tap on the middle one opens a glass menu out of the cover, with Play next and Add to shelf.*

```dart
class const Cover(final Photo photo, final String title, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassMenuAnchor(
    semanticLabel: title,
    menuChildren: [
      GlassMenuItem(
        title: 'Play next',
        icon: const Icon(CupertinoIcons.text_insert),
        onPressed: () {},
      ),
      GlassMenuItem(
        title: 'Add to shelf',
        icon: const Icon(CupertinoIcons.add),
        onPressed: () {},
      ),
    ],
    builder: (context, controller, child) => GestureDetector(
      onTap: controller.open,
      child: ClipRRect(
        borderRadius: const BorderRadius.all(Radius.circular(10)),
        child: Image(
          image: photo.image,
          width: 92,
          height: 92,
          fit: BoxFit.cover,
        ),
      ),
    ),
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

## A sheet out of a control

A sheet and a page ask for the source by name. Make one `MotionSource`, put it in a
`GlassZoomSource` around the control, and give the same one to `showGlassSheet`, `GlassPageRoute` or
`GlassPage`:

*Recording: A glass strip at the bottom of a phone shows the song that plays. A tap turns the strip into a sheet with the cover and the buttons. A drag down turns the sheet back into the strip.*

```dart
final _strip = MotionSource(debugLabel: 'Now playing');

void _open() => showGlassSheet<void>(
  context: context,
  source: _strip,
  detents: const [GlassSheetDetent.medium],
  showDragHandle: true,
  semanticLabel: 'Now playing',
  builder: (context) => const _Track(),
);

@override
Widget build(BuildContext context) => Align(
  alignment: const Alignment(0, 0.92),
  child: GlassZoomSource(
    source: _strip,
    child: GestureDetector(
      onTap: _open,
      child: const GlassSource(
        description: GlassSourceDescription(semanticLabel: 'Now playing'),
        child: GlassSurface(child: GlassSourceContent(child: _Strip())),
      ),
    ),
  ),
);
```

The `GlassSource` inside does the same work as under a menu. The sheet starts as the strip's glass,
in its shape. Without it the sheet still grows out of the strip, as a picture that crossfades.

The body has to be the main thing in the `GlassZoomSource`: at least half its width and height, and
over its center. A glass button in the corner of a card doesn't speak for the card, and a sheet out
of that card grows from the whole card.

## Know that you are a source

A control can look different where something may grow out of it. Two questions answer that, and
both rebuild the control if the answer changes:

- `GlassSource.isSourceAt` is true under a `GlassMenuAnchor` or a `GlassZoomSource`.
- `GlassSource.isPressedAt` is true under a menu and not in a `GlassZoomSource`. The menu presses the
  control itself, by its own measure, so a control with a press of its own should rest there or the
  two add up.

```dart
Widget build(BuildContext context) {
  final face = GlassSource(
    description: const GlassSourceDescription(shape: LiquidOval()),
    child: child,
  );
  return GlassSource.isPressedAt(context)
      ? face
      : AnimatedScale(
          scale: isDown ? 1.1 : 1,
          duration: const Duration(milliseconds: 120),
          child: face,
        );
}
```

A `GlassSource` inside another one is only its child, so you can build a control out of a
`GlassButton` and describe the whole. Outside a presentation both widgets are only their child.

## Grow something else

For a presentation of your own, put a `GlassSourceScope` around the control and give it a
`MotionSource`. A `GlassSource` below then reports to it, and `MotionSource.geometry` says where the
body stands and how fast it moves:

```dart
GlassSourceScope(
  source: source,
  presses: false,
  child: const Compass(),
)
```

Hand the same source to a `Presentation` and the body hides while the presentation shows.
[Presentations](motion/presentations) has a card that grows out of its button this way.

Set `presses` to false unless your presentation scales the control under the finger as a menu does.
The scope gives you the place of the body and no more. The description and the content are read by
the package's own menus, sheets and pages only, so pass your presentation the shape and the tint
yourself.

## Test it

The control stays in the tree while its menu is open, so a finder still finds it.
`pickGlassMenuItem` taps it, picks a row and waits until the menu has flowed back:

```dart
testWidgets('the map turns to satellite', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: MapPage()));
  await tester.pickGlassMenuItem(find.byType(Compass), 'Satellite');
  expect(find.text('Satellite map'), findsOneWidget);
});
```

## Reference

In UIKit a sheet or a page takes a source view through `.zoom(sourceViewProvider:)`, and SwiftUI
marks it with `matchedTransitionSource(id:in:)`. A menu grows out of its button by itself in both.

- GlassSource: The body of a control that a presentation around it, such as the menu of a `GlassMenuAnchor`, grows out of: the presentation grows out of `child`'s box and reads `description` when it opens.
- GlassSourceContent: The part of a glass control's body that a presentation growing out of the control, such as the menu of a `GlassMenuAnchor`, draws in the control's place while it hides the control: what the control draws on its glass, such as a button's label, which rides the presentation's glass as the control's glass hands over to it.
- GlassSourceDescription: What a presentation that grows out of a control carries of it: the outline of its body, its tint, and its name.
- GlassSourceScope: Puts the `source` a presentation grows out of above [`child`](https://api.flutter.dev/flutter/widgets/ProxyWidget/child.html), for a `GlassSource` in it to show; a `GlassMenuAnchor` puts one around its control, and a `GlassZoomSource` around what a sheet zooms out of.
