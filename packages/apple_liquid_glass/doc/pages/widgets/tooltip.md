---
title: Tooltip
names: GlassTooltip, GlassTooltipBuilder, GlassTooltipConfiguration, GlassTooltipDetails, GlassTooltipMetrics, GlassTooltipStyle, RawTooltipClaim, RawTooltipScope
---

# Tooltip

Names what a mouse rests on, with the keys that do the same, and names it for screen readers too.

*Recording: A mouse rests on the pencil of a row of round glass buttons and a small glass hint says Pencil P under it. It moves to the scissors, and after half a second the hint there says Cut out C.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/tooltip/_mouse.dart';

class const DrawingTools({super.key}) extends StatefulWidget {
  @override
  State<DrawingTools> createState() => _DrawingToolsState();
}

class _DrawingToolsState() extends State<DrawingTools> {
  static const _tools = [
    (CupertinoIcons.pencil, 'Pencil', 'P'),
    (CupertinoIcons.paintbrush, 'Brush', 'B'),
    (CupertinoIcons.scissors, 'Cut out', 'C'),
    (CupertinoIcons.eyedropper, 'Pick a color', 'I'),
  ];
  var _tool = 0;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      for (final (i, (icon, name, key)) in _tools.indexed)
        GlassTooltip(
          message: name,
          shortcut: Text(key),
          child: GlassButton(
            onPressed: () => setState(() => _tool = i),
            isSelected: i == _tool,
            child: Icon(icon),
          ),
        ),
    ],
  );
}
```

## Use it

Wrap a control in `GlassTooltip` and give it a `message`. That names a button that shows only a
glyph, for the eye and for a screen reader, so the button needs no `semanticLabel` of its own.

`shortcut` follows the message in a quieter color. Write the keys there. The tooltip shows them and
binds nothing, so the shortcut itself is your app's.

The hint shows half a second after a mouse comes onto the child, whether it rests there or moves on
it. It leaves at once when the mouse leaves or presses, and after a press it waits until the mouse has
gone and come back. A finger never shows it. Don't put anything into a tooltip that somebody on a
phone needs to know.

The hint stands on the nearest `Overlay`, which every navigator brings. Above the navigator there is
none, so a tooltip on a toast throws the moment it would show.

## Name the parts of a drawing

A chart is one widget with many things in it. `configurationAt` gets the mouse's position in the
child and answers with a `GlassTooltipConfiguration`: what to say there, and the `rect` to stand
by. Return null where there is nothing to name.

*Recording: A mouse rests on a bar of a rainfall chart and the hint under it says October, 83 mm. It moves to July, and after half a second the hint there says July, 18 mm.*

```dart
static Rect _barOf(int month) {
  const slot = 26.0;
  final height = _size.height * _rain[month] / 100;
  return Rect.fromLTWH(
    month * slot + 3,
    _size.height - height,
    slot - 6,
    height,
  );
}

@override
Widget build(BuildContext context) => GlassTooltip(
  message: 'Rain by month',
  configurationAt: (position) {
    final month = position.dx ~/ 26;
    final bar = _barOf(month);
    if (position.dy < bar.top) return null;
    return GlassTooltipConfiguration(
      '${_months[month]}, ${_rain[month]} mm',
      rect: bar,
    );
  },
  child: const CustomPaint(size: _size, painter: _Chart(_barOf)),
);
```

Moving to another region hides the hint and starts the wait again. Two answers are the same region
when their `message` and `rect` are equal, so return the rect of the bar and not one around the mouse:
a rect that follows the mouse starts the wait over with every move. The position and the rect always
count from the left, in right to left languages as well.

A rebuild of the tooltip asks `configurationAt` again where the mouse rests, so a hint over a live
chart keeps up with its numbers. A region that slides under a mouse that doesn't move, with no
rebuild, shows nothing until it does.

Screen readers read `message` for the whole child and none of the regions. If they matter, give each
one a `Semantics` node of its own.

## Turn it off

`enabled: false` shows no hint and still names the child for screen readers. Use it where the label
is already on the screen, such as a sidebar that is open and has titles beside its glyphs:

```dart
GlassTooltip(
  message: 'Archive',
  enabled: isCollapsed,
  child: archiveButton,
)
```

## Change its look

*Recording: A mouse rests on a round glass button with a red microphone. The hint under it is dark blue with white text: Record a voice note, and Cmd R in pink.*

```dart
@override
Widget build(BuildContext context) => GlassTooltip(
  message: 'Record a voice note',
  shortcut: const Text('Cmd R'),
  style: const GlassTooltipStyle(
    backgroundColor: Color(0xF21B2440),
    textStyle: TextStyle(
      color: Color(0xFFFFFFFF),
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
    shortcutColor: Color(0xFFFFA7A0),
    waitDuration: Duration(milliseconds: 250),
    metrics: GlassTooltipMetrics(
      radius: 14,
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      gap: 10,
    ),
  ),
  child: GlassButton(
    onPressed: () {},
    child: Icon(
      CupertinoIcons.mic,
      color: GlassColors.systemRed.resolveFrom(context),
    ),
  ),
);
```

`GlassTooltipStyle` belongs in the theme more often than on one tooltip, so that every hint of an app
looks and waits the same.

- `backgroundColor`: `Color?`. The tint of the panel's glass, or null for untinted glass, the default.
- `textStyle`: `TextStyle?`. The panel's text, the message and the shortcut, over the theme's footnote style, 13 points regular; its color is the message's.
- `shortcutColor`: `Color?`. The shortcut; the secondary label of `GlassTheme.colorsOf` by default.
- `waitDuration`: `Duration?`. How long a mouse is over the child, moving or still, before the hint shows, half a second by default.
- `metrics`: `GlassTooltipMetrics?`. The geometry of the panel and of its place; null leaves it to the theme, then the defaults of `GlassTooltipMetrics`.
- `builder`: `GlassTooltipBuilder?`. Builds the panel in place of the default glass panel, or null for the default.

- `radius`: `double`. The radius of the panel's corners, 10 by default.
- `padding`: `EdgeInsets`. The space around the panel's text, 10 across and 6 down by default.
- `shortcutGap`: `double`. The space between the message and the shortcut, 12 by default.
- `maxWidth`: `double`. The widest the panel grows, 320 by default.
- `gap`: `double`. The space between the child and the panel, 6 by default.
- `margin`: `double`. The least space between the panel and the edges of the safe area, 8 by default.

## Make it yours

`GlassTooltipStyle.builder` draws the whole panel. The tooltip keeps the wait, the place and the
name for screen readers, and your panel lets the mouse through as the glass one does.

As iOS draws it:

```dart
class const DrawingTools({super.key}) extends StatefulWidget {
  @override
  State<DrawingTools> createState() => _DrawingToolsState();
}

class _DrawingToolsState() extends State<DrawingTools> {
  static const _tools = [
    (CupertinoIcons.pencil, 'Pencil', 'P'),
    (CupertinoIcons.paintbrush, 'Brush', 'B'),
    (CupertinoIcons.scissors, 'Cut out', 'C'),
    (CupertinoIcons.eyedropper, 'Pick a color', 'I'),
  ];
  var _tool = 0;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 12,
    children: [
      for (final (i, (icon, name, key)) in _tools.indexed)
        GlassTooltip(
          message: name,
          shortcut: Text(key),
          child: GlassButton(
            onPressed: () => setState(() => _tool = i),
            isSelected: i == _tool,
            child: Icon(icon),
          ),
        ),
    ],
  );
}
```

Style:

```dart
@override
Widget build(BuildContext context) => GlassTooltip(
  message: 'Record a voice note',
  shortcut: const Text('Cmd R'),
  style: const GlassTooltipStyle(
    backgroundColor: Color(0xF21B2440),
    textStyle: TextStyle(
      color: Color(0xFFFFFFFF),
      fontSize: 14,
      fontWeight: FontWeight.w600,
    ),
    shortcutColor: Color(0xFFFFA7A0),
    waitDuration: Duration(milliseconds: 250),
    metrics: GlassTooltipMetrics(
      radius: 14,
      padding: EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      gap: 10,
    ),
  ),
  child: GlassButton(
    onPressed: () {},
    child: Icon(
      CupertinoIcons.mic,
      color: GlassColors.systemRed.resolveFrom(context),
    ),
  ),
);
```

Your parts:

```dart
/// A tooltip that shows its shortcut as the key to press.
class const KeycapHint({
  required final GlassTooltipDetails details,
  super.key,
}) extends StatelessWidget {
  static const _ink = Color(0xFF26221C);

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: const _Bubble(Color(0xFFFFD84D)),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(14, 15, 9, 9),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Text(
            details.message,
            style: const TextStyle(
              color: _ink,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (details.shortcut case final key?)
            DecoratedBox(
              decoration: const BoxDecoration(
                color: Color(0xFFFFFBEF),
                borderRadius: BorderRadius.all(Radius.circular(6)),
                boxShadow: [BoxShadow(color: _ink, offset: Offset(0, 3))],
                border: Border.fromBorderSide(
                  BorderSide(color: _ink, width: 1.5),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                child: DefaultTextStyle.merge(
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                  child: key,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
```

The builder gets a `GlassTooltipDetails`:

- `message`: `String`. What the hint says: the message of the region the mouse rests on (`GlassTooltipConfiguration.message`), or the tooltip's own.
- `metrics`: `GlassTooltipMetrics`. The tooltip's geometry: the tooltip places the panel by its `GlassTooltipMetrics.gap`, `GlassTooltipMetrics.margin` and `GlassTooltipMetrics.maxWidth`, and the panel draws by the rest.
- `shortcut`: `Widget?`. What follows `message`, such as the keys of the command, or null for none (`GlassTooltip.shortcut`).

Of the metrics, `gap`, `margin` and `maxWidth` still place your panel. `radius`, `padding` and
`shortcutGap` are yours to read or to ignore, and so are the colors and the text style. The panel
stands below its child and above it where the room below runs out. The details don't say which, so
an arrow that points up, as in the yellow bubble, needs a child with room below.

### Write another tooltip

If you want a hint that behaves in a different way, you can still name controls the way this one
does. A glass button makes a semantics node of its own, so a label on a widget around it lands on a
node that nobody visits. `RawTooltipScope` hands the message down, and the control under it puts it
on its own node:

```dart
class Hint extends StatefulWidget {
  const Hint({required this.message, required this.child, super.key});

  final String message;
  final Widget child;

  @override
  State<Hint> createState() => _HintState();
}

class _HintState extends State<Hint> {
  final _claims = ValueNotifier(0);

  @override
  void dispose() {
    _claims.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _claims,
    builder: (context, claims, child) =>
        Semantics(tooltip: claims == 0 ? widget.message : null, child: child),
    child: RawTooltipScope(
      message: widget.message,
      claims: _claims,
      child: widget.child,
    ),
  );
}
```

`claims` counts the controls that took the message. While it is above zero your widget says nothing
itself, or the name would be read twice.

`RawGlassButton`, `RawGlassSelector`, `RawGlassSwitch`, `RawGlassSlider` and `GlassMenuAnchor` take
the message. A control of yours with its own semantics node does it too, once its state mixes in
`RawTooltipClaim`:

```dart
class _DialState extends State<Dial> with RawTooltipClaim {
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    tooltip: tooltip,
    child: const CustomPaint(size: Size.square(64)),
  );
}
```

## Accessibility

- **Screen reader.** `message` is read as the tooltip of the child, whether the hint shows or not.
  The hint itself is hidden from screen readers.
- **Keys.** The hint takes no focus and adds no stop for Tab. It does not show for keyboard focus.
- **Mouse.** Every click, scroll and drag reaches what lies under the hint, and the child gets each
  touch it would get without a tooltip.
- **Text size.** The text grows with the setting, and wraps at `maxWidth`.

The child gets no layer of its own, so glass beside it is drawn as before.

## Test it

`GlassTester.showGlassTooltip` rests a mouse on a widget, waits as long as the tooltip's style says and returns
the mouse. Move it away to take the hint down:

```dart
testWidgets('the brush names its key', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: Editor()));
  final mouse = await tester.showGlassTooltip(find.byIcon(CupertinoIcons.paintbrush));
  expect(find.text('B'), findsOneWidget);

  await mouse.moveTo(Offset.zero);
  await tester.pump();
  expect(find.text('B'), findsNothing);
});
```

Pass `at` for a point in the child, as `configurationAt` gets it.

## Reference

UIKit calls this `UIToolTipInteraction`, SwiftUI `help(_:)` and Flutter `Tooltip`. The wait, the
sizes and the place are the package's: nothing here is measured on iOS.

- `message`: `String`. What the hint says, and what screen readers read as the tooltip of `child`.
- `child`: `Widget`. What the hint names.
- `shortcut`: `Widget?`. What follows the message in the hint, such as the keys of the command, in the style's `GlassTooltipStyle.shortcutColor`, the secondary label by default; null for none. It follows the message of every region `configurationAt` gives.
- `enabled`: `bool`, by default `true`. Whether a resting mouse shows the hint; screen readers read `message` either way.
- `style`: `GlassTooltipStyle?`. The look, over the theme's and the tooltip's defaults.
- `configurationAt`: `GlassTooltipConfiguration? Function(Offset position)?`. The hint for the region of `child` at a mouse's position, in `child`'s own box, or null for no hint there; with no function the hint says `message` for the whole of `child`.

- GlassTooltip: A hint that names `child` while a mouse is over it.
- GlassTooltipBuilder: Builds the panel of a `GlassTooltip` from `GlassTooltipDetails`.
- GlassTooltipConfiguration: What a `GlassTooltip` shows over one region of its child: a message and the rect the hint stands by.
- GlassTooltipDetails: What a `GlassTooltip` gives the builder of its panel.
- GlassTooltipMetrics: The geometry of a `GlassTooltip`: its panel and where the panel stands.
- GlassTooltipStyle: The look of a `GlassTooltip`; a null field leaves it to the theme's style, then the default.
- RawTooltipClaim: Takes the message of the `RawTooltipScope` around a control as its own, counted while it stands there.
- RawTooltipScope: The message a tooltip names its child with, for a control under it that reads it as its own tooltip: a glass button's semantics node is its own, and a tooltip around it would name a node the screen reader passes by.
