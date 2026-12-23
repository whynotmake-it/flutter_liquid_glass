---
title: Menus, sheets and alerts
names: AlertMotion, ContextHoldMotion, EdgeAttachedSheetStance, FloatingSheetStance, FormSheetStance, FullScreenMotion, FullScreenSheetStance, MenuActivated, MenuArea, MenuAttachment, MenuBlob, MenuBody, MenuCapsuleSource, MenuCard, MenuDividerSpec, MenuEvent, MenuFlexShape, MenuHighlightChanged, MenuLayout, MenuLoadingSpec, MenuMotion, MenuPlaced, MenuPlacedKind, MenuPlacement, MenuRowSpec, MenuSectionSpec, MenuSource, MenuSpec, MenuSpecSize, MenuTarget, MenuTargetKind, MenuWidgetSpec, PopoverMotion, PopoverPlacement, PopoverShape, SheetDetentChanged, SheetDetentHeights, SheetDismissRefused, SheetDismissed, SheetEvent, SheetLayout, SheetMotion, SheetRecede, SheetStance, SheetZoom, ToastMotion, placePopover
---

# Menus, sheets and alerts

The laws of what comes over a page: a sheet that follows a finger and picks its height, a button that melts into a menu, a popover that finds its side, and the timing of alerts and full-screen pages.

*Recording: A round glass button melts into a menu of four rows and back. For a moment the two are one body with a neck between them. A plot beside it draws the progress, the rows fading in and the glyph fading out.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';

class const BareMenu(final MenuMotion motion, {super.key})
    extends StatefulWidget {
  static const room = Size(230, 250);
  static const button = Rect.fromLTWH(172, 10, 48, 48);
  static const items = ['Rename', 'Duplicate', 'Move', 'Archive'];

  @override
  State<BareMenu> createState() => _BareMenuState();
}

class _BareMenuState() extends State<BareMenu> {
  late final _glass = MotionSelect(widget.motion).select((menu) {
    if (!menu.isPresented) return const GlassFrame(rect: BareMenu.button);
    final MenuBody(:shape, :outline) = menu.rootBody;
    if (outline != null) return GlassFrame(outline: outline);
    return GlassFrame(
      rect: shape.outerRect,
      shape: LiquidRoundedSuperellipse(radius: shape.tlRadiusX),
    );
  });
  late final _body = MotionSelect(widget.motion).select(
    (menu) => menu.isPresented ? menu.rootBody.shape : RRect.zero,
  );
  late final _contentPlace = MotionSelect(widget.motion).select(
    (menu) => menu.contentRect.topLeft,
  );
  late final _contentScale = MotionSelect(widget.motion)
      .select((menu) => menu.contentScale);
  late final _content = MotionSelect(widget.motion).select(
    (menu) => menu.isPresented ? menu.contentOpacity.clamp(0.0, 1.0) : 0.0,
  );
  late final _glyphPlace = MotionSelect(widget.motion).select(
    (menu) => menu.isPresented
        ? menu.buttonBlob.rect.center - BareMenu.button.center
        : Offset.zero,
  );
  late final _glyph = MotionSelect(widget.motion).select(
    (menu) => menu.isPresented ? menu.buttonLookOpacity.clamp(0.0, 1.0) : 1.0,
  );

  void _toggle() {
    final menu = widget.motion;
    final now = menu.clock.now;
    menu.isOpen ? menu.close(now) : menu.open(now);
  }

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: widget.motion,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _toggle,
      child: SizedBox.fromSize(
        size: BareMenu.room,
        child: Stack(
          children: [
            Positioned.fill(
              child: GlassSurface.live(
                frame: _glass,
                child: const SizedBox.expand(),
              ),
            ),
            Positioned.fromRect(
              rect: BareMenu.button,
              child: MotionTransition(
                offset: _glyphPlace,
                opacity: _glyph,
                child: const Icon(CupertinoIcons.ellipsis, size: 24),
              ),
            ),
            ClipRRect(
              clipper: MenuClip(_body),
              child: MotionTransition(
                offset: _contentPlace,
                scale: _contentScale,
                alignment: Alignment.topLeft,
                opacity: _content,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    vertical: widget.motion.metrics.topInset,
                    horizontal: widget.motion.metrics.plainTitleStart,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final item in BareMenu.items)
                        SizedBox(
                          height: widget.motion.rowHeight,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            widthFactor: 1,
                            child: Text(item),
                          ),
                        ),
                    ],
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

class MenuClip(final ValueListenable<RRect> body) extends CustomClipper<RRect> {
  this : super(reclip: body);

  @override
  RRect getClip(Size size) => body.value;

  @override
  bool shouldReclip(MenuClip oldClipper) => oldClipper.body != body;
}

class const MenuDemo({super.key}) extends StatefulWidget {
  @override
  State<MenuDemo> createState() => _MenuDemoState();
}

class _MenuDemoState() extends State<MenuDemo> {
  final _motion = MenuMotion(
    source: MenuSource(BareMenu.button),
    bounds: BareMenu.room,
    itemCount: BareMenu.items.length,
    metrics: const GlassMenuMetrics(width: 160),
  );

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.alpine,
    plot: LawPlot(
      law: _motion,
      lines: [
        Line('Progress', GlassColors.systemBlue, () => _motion.progress),
        Line('Content', GlassColors.systemOrange, () => _motion.contentOpacity),
        Line('Glyph', GlassColors.systemPink, () => _motion.buttonLookOpacity),
      ],
    ),
    child: BareMenu(_motion),
  );
}
```

`LawStage`, `LawPlot` and `Line` are in a file beside this one.

`Photo` is this site's set of pictures. Put an image of yours in its place.

A law is the movement of one presentation as a class, without the widget. For a menu, a sheet or an alert as iOS
has it, take [`GlassMenuAnchor`](widgets/menu), [`showGlassSheet`](widgets/sheet) or
[`showGlassAlert`](widgets/alert), which run these already. Take the law when you draw the thing yourself, or need
to know where it would stand.

These laws move and place. What puts a layer over the page, holds the focus and takes the back gesture is a
[presentation](motion/presentations); most of the motions here have `open` and `leave` and drop into one.
[The laws of iOS motion](motion/laws) shows how to host them.

## Come and go

Three presentations are a single spring each:

| Law | What it moves | Spring |
| --- | --- | --- |
| `AlertMotion` | The alert shrinks from 1.2 times its size while it and the dimming fade in. It leaves by fading at its size | 0.275 s |
| `FullScreenMotion` | A page comes up from the bottom edge | 0.344 s |
| `PopoverMotion` | The popover grows out of the tip of its arrow | 0.345 s with a small overshoot; 0.373 s on the way out |

Read `pose` from the alert and the popover and hand it to a [`MotionTransition`](motion/transitions);
`FullScreenMotion.progress` runs from 0 to 1 and takes the height of the page, so it knows when it has arrived.
All three turn around where they stand when somebody dismisses them early. Under Reduce Motion the alert and the
popover only fade.

`ToastMotion` has no counterpart on iOS, so its numbers are the library's own. It is a set of static values and no
motion: `ToastMotion.planner` moves the stack in a [`MotionLayout`](motion/layout), `ToastMotion.drag` is the
resistance to a finger that pulls the wrong way, and `ToastMotion.dismisses` says whether a swipe up was enough: 16
points, or 300 points a second.

## Follow a finger and pick a height

*Recording: A glass sheet peeks in from the bottom edge. A flick sends it to half the height, where it still floats, and a second one to the top, where it docks at the edges and turns opaque. The plot draws its height, its dock and its fill.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/laws/_plot.dart';

class const BareSheet(final SheetMotion motion, {super.key})
    extends StatefulWidget {
  @override
  State<BareSheet> createState() => _BareSheetState();
}

class _BareSheetState() extends State<BareSheet> {
  static const _peek = GlassSheetDetent.height(98);

  late double _height;

  late final _interactions = [
    DragInteraction(
      axis: Axis.vertical,
      onStart: (drag) => widget.motion
        ..press(drag.time)
        ..dragStart(drag.time, 0),
      onUpdate: (drag) =>
          widget.motion.dragUpdate(drag.time, drag.translation.dy),
      onEnd: (drag) => widget.motion.dragEnd(drag.time, drag.velocity.dy),
      onCancel: widget.motion.dragCancel,
    ),
  ];
  late final _glass = widget.motion.select(
    (sheet) => GlassFrame(
      shape: LiquidRoundedSuperellipse(
        radius: sheet.topRadiusFor(28) * sheet.scale,
      ),
      rect: sheet.visibleRect(_height),
    ),
  );
  late final _fill = widget.motion.select((sheet) => sheet.fill);
  late final _top = widget.motion.select(
    (sheet) => sheet.visibleRect(_height).top,
  );

  @override
  void initState() {
    super.initState();
    widget.motion.open(widget.motion.clock.now);
  }

  @override
  Widget build(BuildContext context) => MotionScope(
    motion: widget.motion,
    child: LayoutBuilder(
      builder: (context, constraints) {
        _height = constraints.maxHeight;
        widget.motion.layout(
          widget.motion.clock.now,
          SheetLayout(
            size: constraints.biggest,
            detents: const [
              _peek,
              GlassSheetDetent.medium,
              GlassSheetDetent.large,
            ],
            selected: _peek,
          ),
        );
        return InputRegion(
          interactions: _interactions,
          child: Stack(
            fit: StackFit.expand,
            children: [
              GlassSurface.live(
                role: GlassRole.panel,
                frame: _glass,
                child: MotionTransition(
                  opacity: _fill,
                  child: ColoredBox(
                    color: GlassColors.systemBackground.resolveFrom(context),
                  ),
                ),
              ),
              MotionTransition(translateY: _top, child: const RouteNote()),
            ],
          ),
        );
      },
    ),
  );
}

class const RouteNote({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SizedBox(height: 7),
      DecoratedBox(
        decoration: BoxDecoration(
          color: GlassColors.tertiaryLabel.resolveFrom(context),
          borderRadius: BorderRadius.circular(3),
        ),
        child: const SizedBox(width: 36, height: 5),
      ),
      const SizedBox(height: 12),
      const Text(
        'Harbour to lighthouse',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
      const Text('4.1 km on foot'),
    ],
  );
}

class const SheetDemo({super.key}) extends StatefulWidget {
  @override
  State<SheetDemo> createState() => _SheetDemoState();
}

class _SheetDemoState() extends State<SheetDemo> {
  final _motion = SheetMotion.presented();

  @override
  Widget build(BuildContext context) => LawStage(
    photo: Photo.coast,
    plot: LawPlot(
      law: _motion,
      seconds: 1.5,
      lines: [
        Line('Height', GlassColors.systemBlue, () {
          final heights = _motion.heights;
          return heights.isEmpty ? 0 : _motion.height / heights.last;
        }),
        Line('Dock', GlassColors.systemOrange, () => _motion.dock),
        Line('Fill', GlassColors.systemPink, () => _motion.fill),
      ],
    ),
    child: BareSheet(_motion),
  );
}
```

`LawStage`, `LawPlot` and `Line` are in a file beside this one.

`Photo` is this site's set of pictures. Put an image of yours in its place.

A detent is a height a sheet rests at. `SheetLayout` turns the ones you name into points. Give it the size of the page
and the detents, and `SheetMotion.layout` takes the result whenever either changes. Until the first one the sheet has
no height to go to, and `open` waits for it. `resolve` returns the `SheetDetentHeights`, if all you want is the numbers.

`SheetMotion` does the rest. Feed it the drag. A slow release settles on the detent nearest to the finger. From 250
points a second on, the motion looks 0.099 seconds ahead of the finger and takes the detent nearest to that, and from
1000 it goes at least one detent further. It settles on a spring of 0.344 seconds that swings past a little. A sheet
that still floats at its largest detent stretches by up to 100 points when it is pulled over it. Then draw what the
motion says:

`website/demos/lib/demos/laws/sheet.dart`

```dart
late final _glass = widget.motion.select(
  (sheet) => GlassFrame(
    shape: LiquidRoundedSuperellipse(
      radius: sheet.topRadiusFor(28) * sheet.scale,
    ),
    rect: sheet.visibleRect(_height),
  ),
);
late final _fill = widget.motion.select((sheet) => sheet.fill);
late final _top = widget.motion.select(
  (sheet) => sheet.visibleRect(_height).top,
);
```

| Read | For |
| --- | --- |
| `visibleRect` | Where the sheet is. A small one floats 8 points from the edges, and one of 100 points or less is a capsule 28 points from them |
| `dock` | How far it has come to the edges of the screen, 0 to 1 |
| `fill` | How far its glass has turned into an opaque ground |
| `dimming` | The shade on the page behind, 0 to 1, to multiply with the opacity of your color |
| `recede` | How far a docked sheet beneath steps back |
| `scale` | How much smaller than the page it is drawn while it floats, with the swell under a finger |
| `bottomRadius`, `topRadiusFor` | Its corners at full size, so multiply them by `scale` |

`animateTo` goes to a height from code, `pick` to one a person chose, and `tapDragHandle` to the next one up, or from
the top back to the smallest. `drainEvents` tells you what happened:

| `SheetEvent` | |
| --- | --- |
| `SheetDetentChanged` | It settles on another height, `byUser` unless `animateTo` sent it there |
| `SheetDismissed` | A drag closed it. A form sheet only asks to: you close it |
| `SheetDismissRefused` | A sheet that must not close came down more than 50 points under a finger, and springs back. Ask about unsaved changes here |

A sheet that grows out of a button hands you a `SheetZoom` in `zoom`: the rect, its radius and how
much of the button still shows.

### Where a sheet stands

A window decides the form of a sheet, and `SheetStance.of` says which. It gives a card only when you ask for one with
`form: true`:

| Stance | How the sheet stands |
| --- | --- |
| `EdgeAttachedSheetStance` | On the bottom edge and as wide as the window: a phone held upright, a narrow tablet window |
| `FloatingSheetStance` | Clear of the edges at every height, all corners 32 points: a wide tablet window |
| `FormSheetStance` | A card in the middle that stays put under a finger. It leaves when the drag ends 450 points down or faster than 1000 a second |
| `FullScreenSheetStance` | Over everything: a window too low for more, such as a phone on its side |

`SheetStance.formSize` gives the size of the card, and `SheetLayout.recede` a `SheetRecede` for the sheets under a
stack: they shrink about their top edge until 16 points of margin show at each side, 20 on a phone wider than 402.

## Melt a button into a menu

`MenuMotion` runs one progress and draws two bodies from it. The menu grows from half the height of the button; the button
shrinks to a quarter and slides toward it. While they are close, their outlines are blurred together, which makes the
neck in the demo.

`rootBody` is what to draw. It is a `MenuBody`: a rounded rect as `shape`, or an `outline` while the two are one. A
`GlassFrame` takes either:

`website/demos/lib/demos/laws/menu.dart`

```dart
late final _glass = MotionSelect(widget.motion).select((menu) {
  if (!menu.isPresented) return const GlassFrame(rect: BareMenu.button);
  final MenuBody(:shape, :outline) = menu.rootBody;
  if (outline != null) return GlassFrame(outline: outline);
  return GlassFrame(
    rect: shape.outerRect,
    shape: LiquidRoundedSuperellipse(radius: shape.tlRadiusX),
  );
});
```

**Two methods called select** `MenuMotion.select` chooses a row, at a time you give. It hides the `select` with which you read a value from every
other motion, so `menu.select((menu) => menu.progress)` does not compile. Write
`MotionSelect(menu).select((menu) => menu.progress)`.

The rows go where `contentRect` says, at `contentScale`, `contentOpacity` and `contentBlur`, clipped to `menuBlob`. The
button's glyph has the same as `buttonLookOpacity`, `buttonLookBlur` and `buttonBlob`. Both blobs are a `MenuBlob`, a rect
that knows the size it was scaled from.

| | |
| --- | --- |
| Opens on | 0.35 s, damping 0.75 |
| Closes on | 0.49 s, damping 0.8 |
| A context menu does both on | 0.284 s, damping 0.81 |
| A submenu opens on | 0.395 s, damping 0.86 |
| Rows that appear while it is open | Grow it on 0.565 s, damping 0.84 |

Reduce Motion fades a button's menu in and out at its place, with no neck. `fadesInPlace` tells you so. A context menu
still opens by its morph and only fades on the way out.

### Its rows

A plain `itemCount` makes equal rows. For anything else, describe the rows as `MenuSpec`s and let `MenuLayout.build` place
them:

```dart
final menu = MenuMotion(
  source: MenuSource(button),
  bounds: const Size(402, 874),
  padding: const EdgeInsets.only(top: 62, bottom: 34),
  layout: ({required reversed}) => MenuLayout.build(
    const [
      MenuRowSpec(title: 'Rename', hasIcon: true),
      MenuRowSpec(title: 'Move to', hasIcon: true, submenu: true),
      MenuDividerSpec(),
      MenuSectionSpec(
        title: 'Sort',
        singleSelection: true,
        children: [
          MenuRowSpec(title: 'By name', marked: true),
          MenuRowSpec(title: 'By date'),
        ],
      ),
    ],
    reversed: reversed,
  ),
);
```

It is `reversed` for a menu that opens upward, so that the first row stays next to the button. `MenuLayout.build`
measures no text: each title gets one line unless you give it `titleLines`. A row with a `submenu` opens nothing until
you set `submenuLayout` on the motion.

- MenuDividerSpec: The line between two groups of a list.
- MenuLoadingSpec: A row that stands for a group still loading.
- MenuRowSpec: An item or a submenu: a row, or a cell in a group of cells.
- MenuSectionSpec: A group of its own, with an optional header.
- MenuWidgetSpec: A free-form row of the presenter's own.

A `MenuSpecSize` turns the first rows of a section into cells beside each other: four with `MenuSpecSize.small`, three
with `MenuSpecSize.medium`, and the rest stay rows below them. `MenuSpecSize.palette` makes a strip of all.
`GlassMenuMetrics` holds the measures, 250 points wide with rows of 42.

A `MenuLayout` then holds two lists. Each `MenuPlaced` is something to draw, its `MenuPlacedKind` telling a row from a
header, a separator or a cell. Each `MenuTarget` is something to touch, and its `MenuTargetKind` says what a tap does:
run an action, open a submenu or go back.

### Its touches

You recognize the gesture and tell the motion what came of it: `openAfterTap`, `holdOpen` for a finger that stays and
slides onto a row, `select`, `highlight`, `back`, `close`. A finger on the open menu goes to `pointerDown`, `pointerMove`
and `pointerUp`; the menu stretches after it and `touchGlow` lights the spot. That chooses nothing yet: `highlight` what
`rowAt` finds as the finger moves, and `select` it at the lift. Both count in the menu's targets, which leave out
disabled rows. `areaAt` returns a `MenuArea`:

- `list`: The top card's list: its rows, its headers and the gaps between its sections, which a finger slides over.
- `widgetRow`: A free-form row of the top card, whose own content takes the touch.
- `beside`: The list showing beside the top submenu card.
- `off`: Off the menu.

What you act on comes out of `drainEvents` as a `MenuEvent`. `MenuHighlightChanged` is the moment for a haptic,
`MenuActivated` the one to run the action. The menu then closes by itself, unless the row's `keepsOpen` or the menu's
`dismissOnSelect` says otherwise.

An open submenu is a `MenuCard` in `cards`, on top of the list it came from. `cardGlow` and `cardFlex`, a `MenuFlexShape`,
are the touch on it.

### Its source

`MenuSource` is the rect the menu grows from. For one button in a capsule of several, use a `MenuCapsuleSource`, which knows
both. `sourceMoved` follows a source that moves while the menu is open, in the coordinates of the screen, and the menu
closes into it there. `MenuMotion.place` returns the `MenuPlacement` a menu of some size gets, without running
anything.

A context menu has no button. `MenuMotion.context` takes a `MenuAttachment` with the view that is held and the preview
lifted off it and stands 16 points from the preview. Where the two don't fit, `previewShift` says how far to move the
preview. Before that comes the hold, here of a view 300 points long:

```dart
final hold = ContextHoldMotion();

late final scale = hold.select((hold) => 1 + hold.growth / 300);
```

`ContextHoldMotion` grows the held view, by nothing for the first 0.184 seconds and then by up to 15 points along its
longer side. It opens no menu itself. Call `down` and `release` from your long press, and open the menu after 0.78
seconds, `ContextHoldMotion.openAfter`, or when a finger lifts after `ContextHoldMotion.commitAfter`, 0.42. A finger that
lifts earlier opens nothing, and the view drops back. Under Reduce Motion the view does not grow.

## Point at something

*Recording: A red glass pin on a map of the coast is dragged across the bay. Its note closes, and opens again where the pin lands: above it where there is room, below it near the top edge, with the arrow on the pin.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const PinnedNote({super.key}) extends StatefulWidget {
  @override
  State<PinnedNote> createState() => _PinnedNoteState();
}

class _PinnedNoteState() extends State<PinnedNote> {
  static const _pinSize = Size.square(48);
  static const _noteSize = Size(178, 66);

  final _popover = PopoverMotion();
  late final _pose = _popover.select((popover) => popover.pose);

  var _pin = const Offset(56, 52);
  late var _dropped = _pin;

  late final _interactions = [
    DragInteraction(
      onStart: (drag) => _popover.leave(drag.time),
      onUpdate: (drag) => setState(() => _pin = _dropped + drag.translation),
      onEnd: (drag) => _drop(drag.time),
      onCancel: _drop,
    ),
  ];

  static Rect _around(Offset pin) => Rect.fromCenter(
    center: pin,
    width: _pinSize.width,
    height: _pinSize.height,
  );

  void _drop(double t) {
    setState(() => _dropped = _pin);
    _popover.open(t);
  }

  @override
  void initState() {
    super.initState();
    _popover.open(_popover.clock.now);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final room = constraints.biggest;
      final place = placePopover(
        size: _noteSize,
        source: _around(_dropped),
        screen: room,
      );
      final shape = PopoverShape(
        content: place.content,
        arrowDirection: place.arrowDirection,
        arrowCenter: place.arrowCenter,
        cornerRadius: 22,
      );
      return Stack(
        children: [
          Positioned.fill(
            child: MotionScope(
              motion: _popover,
              child: MotionTransition(
                pose: _pose,
                alignment: FractionalOffset(
                  place.anchor.dx / room.width,
                  place.anchor.dy / room.height,
                ),
                child: GlassSurface.written(
                  role: GlassRole.panel,
                  frame: AlwaysStoppedAnimation(
                    GlassFrame(outline: shape.outline),
                  ),
                  child: Stack(
                    children: [
                      Positioned.fromRect(
                        rect: place.content,
                        child: const Center(
                          child: Text(
                            'Last boat at 18:40\nfrom the north pier',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned.fromRect(
            rect: _around(_pin),
            child: InputRegion(
              interactions: _interactions,
              child: const GlassSurface.interactive(
                glass: Glass.regular(tint: Color(0xFFFF3B30)),
                shape: LiquidOval(),
                child: Center(child: Icon(CupertinoIcons.location_solid)),
              ),
            ),
          ),
        ],
      );
    },
  );
}
```

`placePopover` finds the side of the source where a box fits. It tries above, below, trailing and leading, and the place
where the box slides least wins. `PopoverShape` then draws box and arrow as one outline:

`website/demos/lib/demos/laws/popover.dart`

```dart
final place = placePopover(
  size: _noteSize,
  source: _around(_dropped),
  screen: room,
);
final shape = PopoverShape(
  content: place.content,
  arrowDirection: place.arrowDirection,
  arrowCenter: place.arrowCenter,
  cornerRadius: 22,
);
```

`size` is what your content would like. The `PopoverPlacement` it returns has the box as `content` and the tip of the
arrow as `anchor`, which is the point to scale about. Lay your content out in `content`: where no side has the room, the
box is smaller than you asked, unless you allow it to cover the source with `canOverlapSource`. It keeps 10 points from
the sides of the window and out of the safe area you pass as `padding`.

`permittedArrowDirections` limits the sides it tries, as a set of `GlassPopoverArrowDirection`:

- `down`: The popover sits above its source; the arrow points down.
- `up`: The popover sits below its source; the arrow points up.
- `left`: The popover sits to the right of its source; the arrow points left.
- `right`: The popover sits to the left of its source; the arrow points right.

Take the shape alone for a bubble on a chart or a callout in a tour. `PopoverShape.path` works on any canvas, and
`PopoverShape.outline` is a `GlassOutline`, the form in which glass takes a shape that is no rounded rect.

## Everything on this page

- AlertMotion: The motion of an iOS 27 alert: the dimming, the alert's opacity and its scale.
- ContextHoldMotion: A finger resting on a context menu's view before its menu opens, as UIKit's `UIContextMenuInteraction` runs it: the view grows by `growthAfter` while the finger rests, and keeps its size under Reduce Motion, as UIKit does.
- EdgeAttachedSheetStance: A sheet that hangs from the window's bottom edge across it, as every sheet on a phone in portrait does (UIKit's edge-attached sheet).
- FloatingSheetStance: A sheet with detents that stands clear of the window's edges at `frame`, every corner `SheetLayout.detachedRadius`, as a page sheet does in a tablet's wide window and a form sheet with detents in a regular one.
- FormSheetStance: A form sheet's card at `frame` (`SheetStance.formFrame`): it stands clear of the window's edges, never follows a finger and leaves on `SheetLayout.formReleaseDismisses`.
- FullScreenMotion: A full-screen presentation's slide: `progress` runs from 0, the page below the screen, to 1, the page covering it.
- FullScreenSheetStance: A sheet that covers the window at every detent, as UIKit's sheet does where the window is compact in height (a phone in landscape).
- MenuActivated: The action of `target` runs, before the menu starts closing.
- MenuArea: Where a point lies on an open menu, as a touch that lands there finds it (`MenuMotion.areaAt`).
- MenuAttachment: Where a context menu stands and what it grows out of: UIKit's context menu attaches to the lifted preview of the held view and grows out of the held view's center, on glass of its own.
- MenuBlob: One of the two shapes a menu morph is drawn from.
- MenuBody: The glass body of the root menu in a frame (`MenuMotion.rootBody`): its rounded rect `shape`, and the `outline` the menu and its source draw as one, or null when the shape alone is drawn.
- MenuCapsuleSource: A capsule of a bar: all of it morphs and shrinks to a square, while the menu grows out of the tapped item and lands where the capsule says, not where the item does.
- MenuCard: One card of a menu as drawn at the time the motion was last advanced to: the root list is card 0, each open submenu stacks one more.
- MenuDividerSpec: The line between two groups of a list.
- MenuEvent: What a `MenuMotion` tells its host, at the motion `time` it happened.
- MenuFlexShape: How a flex moves a frame: the shift of its center and the growth of its width and height.
- MenuHighlightChanged: The highlighted target changed from `from` to `to` (null for none).
- MenuLayout: The laid out content of one menu card: its height, what it draws and where it reacts to touches.
- MenuLoadingSpec: A row that stands for a group still loading.
- MenuMotion: The motion of a glass button turning into its menu and back: a pure function of the touches it is fed and the time it is advanced to.
- MenuPlaced: One element of a laid out menu.
- MenuPlacedKind: The kind of a `MenuPlaced` element.
- MenuPlacement: Where a menu stands once open (`MenuMotion.place`, `MenuMotion.placeAttached`): its frame, whether it opens downward, and how far a context menu's preview moves with it.
- MenuRowSpec: An item or a submenu: a row, or a cell in a group of cells.
- MenuSectionSpec: A group of its own, with an optional header.
- MenuSource: What a menu grows out of, in an overlay's coordinates.
- MenuSpec: What the layout of a menu reads of one of its entries: its kind, its size and whether it has an icon, with no widget.
- MenuSpecSize: How the elements of a group of a menu are laid out.
- MenuTarget: A place in a menu that reacts to a touch.
- MenuTargetKind: What choosing a `MenuTarget` does.
- MenuWidgetSpec: A free-form row of the presenter's own.
- PopoverMotion: The motion of an iOS 27 popover: one progress that scales the popover about its arrow tip from `hiddenScale` and fades it in on a spring of response 0.345 s and damping 0.8, and shrinks and fades it back on one of 0.373 s and 0.85.
- PopoverPlacement: Where a popover sits relative to its source, as UIKit places an action sheet presented from a source view on iOS 27.
- PopoverShape: The outline of an iOS 27 popover: its content box and its arrow as one shape, the path UIKit's popover chrome draws and shades as one glass.
- SheetDetentChanged: A settle picked detent `index`; `byUser` when a drag or a drag handle tap picked it, not the app.
- SheetDetentHeights: A sheet's detents as `SheetLayout.resolve` resolves them: their heights, ascending, and what each height is.
- SheetDismissRefused: A released drag pulled a sheet that is not dismissible further down than 50 points, a quarter of the 200 it gives at most (`SheetTuning.refusedPullExtent`); the sheet returns to its smallest detent.
- SheetDismissed: A released drag dismisses the sheet.
- SheetEvent: What a `SheetMotion` tells its host.
- SheetLayout: What a sheet's host tells its law (`SheetMotion.layout`): the room the sheet has and the detents it rests at.
- SheetMotion: The motion of an iOS 27 sheet: its height between detents, its translation while presenting and dismissing, how far it docks to the screen edges and how much it dims what is behind it.
- SheetRecede: How a docked sheet recedes behind a sheet stacked on it: drawn at `scale`, then moved by `shift`.
- SheetStance: Where a sheet stands in its window, decided in one place from the window and what the sheet asks for, as UIKit's sheet presentation decides it.
- SheetZoom: A sheet's zoom out of its source or back into it, while the zoom draws the sheet.
- ToastMotion: How a toast moves.
- placePopover: Places a popover of `size` next to `source` inside `screen`, the way UIKit places an iOS 27 popover with any arrow direction.
