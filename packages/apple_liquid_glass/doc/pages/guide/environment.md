---
title: Windows and size classes
words: MediaQuery, responsive, ipad, tablet, foldable, breakpoints, screen size
names: GlassBarColumn, GlassBarColumnSide, GlassEnvironment, GlassEnvironmentOverride, GlassFormFactor, GlassInsets, GlassKeyboard, GlassKeyboardDismissBehavior, GlassKeyboardDismissRegion, GlassKeyboardGuide, GlassKeyboardInsets, GlassKeyboardPhase, GlassKeyboardReading, GlassSizeClass, GlassWindowControls, glassKeyboardDuration
---

# Windows and size classes

How much room a page has and what takes some of it - size classes, safe areas, window buttons, a fold, the keyboard - and how to lay out for each.

*Recording: A finger drags the corner of an app window. As it gets narrow the map beside the list goes away, and the bar's first button keeps clear of the window buttons throughout.*

```dart
Widget build(BuildContext context) => GlassPageScaffold(
  navigationBar: GlassNavigationBar(
    title: const Text('Trails'),
    leading: [
      GlassBarItem(
        icon: const Icon(CupertinoIcons.line_horizontal_3_decrease),
        semanticLabel: 'Filter',
        onPressed: () {},
      ),
    ],
    trailing: [
      GlassBarItem(
        icon: const Icon(CupertinoIcons.plus),
        semanticLabel: 'Add a trail',
        onPressed: () {},
      ),
    ],
  ),
  child: GlassEnvironment.of(context).isRegularWidth
      ? const Row(
          children: [
            SizedBox(width: 320, child: TrailList()),
            Expanded(child: TrailMap()),
          ],
        )
      : const TrailList(),
);
```

## Lay out for the size class

`GlassEnvironment.of` describes the window your widget is in. The question you ask it most is whether
there is room for two things side by side, and `GlassEnvironment.isRegularWidth` answers it, as in the
code above.

A `GlassSizeClass` is iOS's coarse measure: compact or regular, once across and once down. Laying out by it
instead of by a width of your own means your page changes at the same moment as the widgets around it.
Under a `GlassScope` a widget that reads the environment builds again when a class flips, and sleeps
through every other step of a window that is being resized. Without a scope the class is worked out from
the nearest `MediaQuery`, on every step.

| Window | Across | Down |
| --- | --- | --- |
| Phone in portrait | compact | regular |
| Phone in landscape | compact, regular from 900 points | compact |
| iPad or desktop window, 668 points wide or more | regular | regular |
| Narrower iPad or desktop window | compact | regular |

The 668 was measured on iPadOS: a window is compact at 667 points and regular at 669. The 900 stands
between the sizes Apple documents for a regular iPhone Pro Max and for its smaller neighbors. On an
iPhone or an iPad the scope asks UIKit for its own answer, and the numbers fill in everywhere else.

Several widgets turn on the class by themselves. In a regular width a
[tab scaffold](widgets/tab-scaffold) trades its tab bar for a sidebar. In a compact one a
[split view](widgets/split-view) stacks its columns and a [popover](widgets/popover) opens as a
sheet. Use those before you branch on your own.

- `formFactor`: `GlassFormFactor`. Phone, tablet or desktop.
- `horizontalSizeClass`: `GlassSizeClass`. The window's size class across.
- `verticalSizeClass`: `GlassSizeClass`. The window's size class up and down.
- `windowControls`: `GlassWindowControls`. The window buttons the first row makes room for.
- `barColumn`: `GlassBarColumn`. iPhone Duo's bar column, or `GlassBarColumn.none`.
- `occlusions`: `List<Rect>`. What the hardware covers inside the window, such as the Duo's status cluster and camera, in the window's coordinates.
- `windowCornerRadius`: `double?`. The radius of the window's corners in points, or null where it is not known.
- `isRegularWidth`: `bool`. Whether the window is regular across.
- `isRegularHeight`: `bool`. Whether the window is regular up and down.

## Phone, tablet or desktop

`GlassEnvironment.formFactor` says what kind of device it is, whatever the window is doing. It is
taken from the display: one whose shorter side has 700 points or more is a tablet, and a desktop
system is a desktop.

- `phone`: A phone, the Duo's two displays included.
- `tablet`: A tablet, in a window or full screen.
- `desktop`: A desktop window.

You rarely need it. A narrow window on an iPad should lay out like a phone, and the size class already
says so. Ask for the form factor where the hand matters: controls within a thumb's reach on a phone,
for example.

## Safe areas

Safe areas are Flutter's. Read `MediaQuery.paddingOf` as in any app, or let a `ListView` take it. Under
a [page scaffold](widgets/page-scaffold) that padding also holds the bars, so a list starts below
the navigation bar and ends above the toolbar, and scrolls under both.

A list with a `padding` of its own no longer takes that room, and its last row ends up under the bar. Add
the two, and read the room below the scaffold, because the page's own `context` stands above it and knows
nothing of the bars:

```dart
GlassContentScroll(
  child: Builder(
    builder: (context) => ListView(
      padding: MediaQuery.paddingOf(context).add(const EdgeInsets.all(16)),
      children: const [Text('Fern'), Text('Cactus')],
    ),
  ),
)
```

Two helpers go further:

- `GlassInsets.paddingAboveKeyboardOf` is the safe area with its bottom raised to the keyboard while
  one is up.
- `GlassInsets.overlayPaddingOf` is for something that floats, such as a menu of your own. It keeps
  clear of the keyboard too, and of a fold.

The side margin of a phone's page also depends on its width: 16 points, and 20 from 414 points wide.
`GlassEnvironment.phoneLayoutMargin` gives it, from `GlassEnvironment.compactPhoneMargin`,
`GlassEnvironment.widePhoneMargin` and `GlassEnvironment.widePhoneWidth`.

## Window buttons

An iPad app in a window has its close, minimize and zoom buttons at the top left, over your page. They
are not part of the safe area. Only the first row of bars makes room: its first item moves past the
buttons, while the title stays on the window's center and the content below stays where it was.

On an iPad the `GlassScope` reads where they are. A desktop app that hides its title bar says so itself, at
the top of its tree:

```dart
GlassEnvironmentOverride(
  windowControls: GlassWindowControls(
    left: defaultTargetPlatform == TargetPlatform.macOS ? 78 : null,
    right: defaultTargetPlatform == TargetPlatform.windows ? 138 : null,
  ),
  child: app,
)
```

`GlassWindowControls.left` and `GlassWindowControls.right` run from the window's edge to the far side
of the last button. Set `GlassWindowControls.lineCenter` if you can't move the buttons yourself.
Otherwise center them `GlassWindowControls.rowCenter`, 22 points, below the top padding, on the line
of the bar's items. `GlassWindowControls.none` takes the room away again, and
`GlassWindowControls.isEmpty` tells a bar of your own that there is nothing to avoid.

## A phone that folds

*Recording: A phone half open like a book. A photo of an aurora fills the left half and camera settings the right, with the crease free between them. An alert stands on the left half.*

```dart
@override
Widget build(BuildContext context) {
  final fold = GlassInsets.verticalBandOf(context);
  return Row(
    children: [
      Expanded(
        child: Image(
          image: Photo.aurora.image,
          height: double.infinity,
          fit: BoxFit.cover,
        ),
      ),
      SizedBox(width: fold?.width ?? 0),
      const Expanded(child: CameraSettings()),
    ],
  );
}
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

When a hinge or a half open fold splits the view from top to bottom, `GlassInsets.verticalBandOf`
gives the strip it takes, and null when there is nothing to avoid. Put the border between two panes on
it, as above. A [split view](widgets/split-view) does that by itself.

What floats keeps to one side without your help. A menu or popover opens on the side of its button, an
alert on the left part, or the lower one when the phone stands like a laptop. For a layer of your own
pass the center of its source to `GlassInsets.overlayPaddingOf` as `anchorPoint`.

### The iPhone Duo's bar column

The iPhone Duo can keep a column free at the side of the screen, beside its clock and camera, for an
app's bars. By default the widgets lay it out as any iPhone, with the status bar on top. To have the
column, ask for it:

```dart
GlassScope(
  barColumnBehavior: GlassBarColumnBehavior.automatic,
  child: app,
)
```

`GlassEnvironment.barColumn` then says where it is: `GlassBarColumn.side` is one of
`GlassBarColumnSide`, and `GlassBarColumn.reservedWidth` the room kept for it, 84 points (measured on
the simulator). On every other device it is `GlassBarColumn.none`. The bars of the package stay where
they are and keep clear of the column, so what stands in it is yours to draw.

`GlassEnvironment.occlusions` lists what the hardware covers inside the window, such as the Duo's
camera and status cluster. Bars step around each. Read it before you draw into a corner of the
screen.

## The keyboard

A page scaffold ends its content at the keyboard, and a [keyboard bar](widgets/safe-area-bar) rides
on top of it. For something of your own that should rise with the keyboard, there is
`GlassKeyboardGuide`:

*Recording: A tap on a caption field brings up the keyboard, and the glass card that holds the field rises with it. Done sends both down.*

```dart
late final _keyboard = GlassKeyboardGuide(
  clock: MotionClockScope.of(context),
);

@override
void didChangeDependencies() {
  super.didChangeDependencies();
  _keyboard.read(context);
}
```

`GlassKeyboardGuide.read` takes in what the keyboard is doing, and `GlassKeyboardGuide.value` is the
height to stand at in this frame. On iOS the system announces a keyboard before it moves, so the guide
runs to the final height on the keyboard's own spring (`GlassKeyboardGuide.springs`, toward
`GlassKeyboardGuide.target`). Elsewhere, and while a finger drags the keyboard, it follows the height
frame by frame. It is a `ValueListenable`: hand it to a `ValueListenableBuilder` or to a render
object, and the page itself doesn't rebuild.

Two more members cover rare cases. `GlassKeyboardGuide.held` freezes the guide while you animate the
part some other way, and `jump` in `GlassKeyboardGuide.read` skips the spring.

### Ask what it is doing

`GlassKeyboard.of` gives the keyboard's phase and the height it will rest at, known on iOS as it starts
to move. `GlassKeyboard.heightOf` is its height in this frame, and rebuilds the widget that asks in
every frame of the move.

- `hidden`: Off the screen.
- `showing`: On its way in.
- `shown`: At rest on the screen.
- `hiding`: On its way out.
- `interactive`: Following a finger that drags it down, until the finger lets go; see `GlassKeyboardDismissRegion`.

- `phase`: `GlassKeyboardPhase`. What the keyboard is doing.
- `restHeight`: `double`. The height the keyboard rests at, or heads to while it moves, over the bottom of the screen, or of the box `GlassKeyboard.of` reads it in: zero while it hides, and the open height while a finger drags it.
- `duration`: `Duration`. How long the keyboard's present move takes; zero when the platform gives no time.
- `isVisible`: `bool`. Whether any of the keyboard is on the screen or on its way there.

A phone's keyboard takes 383 ms to show or hide (`glassKeyboardDuration`, measured on the iOS 27.2
simulator).

### Let a finger put it away

`GlassContentScroll.keyboardDismissBehavior` decides what a drag on the list does to the keyboard:

- `manual`: A drag leaves the keyboard.
- `onDrag`: The keyboard hides as a drag starts to scroll.
- `interactive`: The keyboard follows a finger that drags down into it, and hides once the finger lets go low enough or fast enough; see `GlassKeyboardDismissRegion`.

The interactive one is iOS's: pull the list down into the keyboard and it follows your finger, as in
Messages. Only iOS lets a finger carry its keyboard, so elsewhere the same setting hides it as the drag
begins. Around anything that is not a `GlassContentScroll`, put a `GlassKeyboardDismissRegion`. It
does nothing outside iOS.

**With an accessory view of your own** The drag needs a place in Flutter's text input view on iOS. If your app or a plugin has already put
an `inputAccessoryView` there, the keyboard can't follow a finger. The log says so once, a
`GlassContentScroll` hides the keyboard as the drag begins, and a `GlassKeyboardDismissRegion` does
nothing.

### In a box that ends higher

Both reads tell how far the keyboard reaches over the bottom of your widget's box. A sheet that ends
above the screen's bottom corrects the number for its content. If you build such a container, wrap
its content in `GlassKeyboardInsets` with the part of the keyboard that lies over it:

```dart
GlassKeyboardInsets(
  height: math.max(0, GlassKeyboard.heightOf(context) - gap),
  restHeight: math.max(0, GlassKeyboard.of(context).restHeight - gap),
  child: panel,
)
```

## Say it yourself

`GlassEnvironmentOverride` replaces any part of the environment for the widgets below it. What you
leave null stays the window's own. The demo on top uses one to be a window inside a page. A preview of
a phone in your settings screen needs the same, together with a `MediaQuery` of its size:

```dart
GlassEnvironmentOverride(
  formFactor: GlassFormFactor.phone,
  horizontalSizeClass: GlassSizeClass.compact,
  windowControls: GlassWindowControls.none,
  child: preview,
)
```

If something opens in the preview, give it a `Navigator` of its own under a `PresentationContext`, with
the override above both. Menus, alerts and sheets then stay inside and lay out by the preview. Without
one they open over the whole window, and by its size class.

A `MediaQuery` alone changes no size class under a `GlassScope`. The class belongs to the window, and a
smaller box in it is still in that window.

## Test it

`GlassTestWindows` of `apple_liquid_glass_test` has the windows an iPhone, an iPhone Duo and an iPad
give an app, with their safe areas:

```dart
testWidgets(
  'the map stands beside the list on an iPad',
  variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  (tester) async {
    GlassTestWindows.iPadPro11.apply(tester);
    await tester.pumpWidget(const GlassTestApp(home: TrailsPage()));
    expect(find.byType(TrailMap), findsOneWidget);
  },
);
```

Keep the `variant`: the size classes, the fold and the Duo's column come out as on iOS only in a test that
runs as iOS.

A `GlassTestKeyboard` moves the keyboard. The scope reads it in place of iOS through
`GlassScope.keyboardReader`, one `GlassKeyboardReading` a frame:

```dart
final keyboard = GlassTestKeyboard();
await tester.pumpWidget(
  GlassTestApp(keyboardReader: keyboard, home: const CaptionPage()),
);
await tester.raiseGlassKeyboard(keyboard, height: 336);
```

## Reference

- GlassBarColumn: The column iPhone Duo keeps along one side of the window for an app's bars, beside its status cluster.
- GlassBarColumnSide: The physical side of the window a `GlassBarColumn` runs along, the same whatever the reading direction.
- GlassEnvironment: What the system decides about the window and what it takes of it: the kind of device, the size classes, the window buttons and corners, iPhone Duo's bar column and what the hardware covers.
- GlassEnvironmentOverride: Gives the subtree below it what the app knows of the window: a desktop app's window buttons and corners, or a pose to try a layout in.
- GlassFormFactor: The kind of device an app runs on, which decides where its bars go before any size does: the Duo's inner display and an iPad window of the same size are both regular in width and height, yet the Duo keeps its tabs at the bottom and the iPad puts them at the top.
- GlassInsets: What a glass overlay reads of the screen's insets.
- GlassKeyboard: The software keyboard as the platform reports it: what it is doing, the height it rests at or heads to over the bottom of the screen, and how long its move takes.
- GlassKeyboardDismissBehavior: How a scroll view lets the software keyboard go as a finger drags it.
- GlassKeyboardDismissRegion: Lets a finger that starts a drag on [`child`](https://api.flutter.dev/flutter/widgets/SingleChildRenderObjectWidget/child.html) pull the software keyboard down, as UIKit's interactive keyboard dismissal does under a scroll view: the keyboard follows the finger once it reaches the keyboard's top, and hides when the finger lets go low enough or fast enough, or rises back.
- GlassKeyboardGuide: Where what rides on the software keyboard stands over the bottom of its box, in each frame: a bar seated on the keyboard, a panel kept above it.
- GlassKeyboardInsets: Gives `child` the keyboard in the terms of its own box: how far it reaches over the box's bottom in this frame (`height`, the bottom view inset `GlassKeyboard.heightOf` reads) and where it comes to rest there (`restHeight`, which `GlassKeyboard.of` reads while the platform reports the keyboard), written together so they cannot disagree.
- GlassKeyboardPhase: What the software keyboard is doing.
- GlassKeyboardReading: The keyboard's frame as the platform reads it in one display frame, off a probe that rides on the keyboard's top.
- GlassSizeClass: How much room the window has along one axis.
- GlassWindowControls: The window buttons in the first row of the window: a close, minimize and zoom group on an iPad in a window or on a desktop whose app draws its own title bar.
- glassKeyboardDuration: How long UIKit's notifications say the keyboard takes to show or hide, as measured on the iOS 27.2 simulator.
