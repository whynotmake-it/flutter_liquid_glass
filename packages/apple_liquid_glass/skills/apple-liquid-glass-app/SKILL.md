---
name: apple-liquid-glass-app
description: >-
  Use when building, theming or changing screens of a Flutter app with the
  apple_liquid_glass package (GlassScope, GlassTabScaffold,
  GlassPageScaffold, GlassButton, GlassListSection, showGlassSheet,
  GlassMenuAnchor, GlassSurface and the other Glass widgets), or when making
  a control of your own on it.
---

# Apps on apple_liquid_glass

Every widget draws through one of three renderers: liquid glass, fake glass or
flat.

## Setup

- Full glass draws through Flutter GPU, which is off by default. Turn it on:
  `FLTEnableFlutterGPU` in `Info.plist` (iOS, macOS), the
  `io.flutter.embedding.android.EnableFlutterGPU` meta-data in
  `AndroidManifest.xml`, `project.set_enable_flutter_gpu(true)` in
  `windows/runner/main.cpp`, and `fl_dart_project_set_enable_flutter_gpu` in
  `linux/runner/my_application.cc`. Without it the app draws fake glass.
- Call `await precacheGlass()` before `runApp`, so the first frame draws the
  renderer's pick.
- Put one `GlassScope` in `WidgetsApp.builder`, or in the builder of
  `MaterialApp` or `CupertinoApp`, above the navigator. Controls with no
  `GlassScope` or `GlassRendererScope` above them draw flat.
- Route pages through `GlassPageRoute` (`pageRouteBuilder`).
- The package installs the renderer's frame composer. An app that wants no
  copies calls `installLiquidGlassComposer(readsCopies: false)` from
  `package:liquid_glass_renderer/composer.dart` before `precacheGlass()`. A
  later call changes nothing.

## Pages and bars

- Build pages from the scaffolds. The root is a `GlassTabScaffold` of
  `GlassTab`s. Each page is a `GlassPageScaffold` with a `GlassNavigationBar`
  and an optional `GlassToolbar`. Put the page's scroll view inside a
  `GlassContentScroll`, so the bars follow it and draw their edge effect.
- Glass on content that scrolls costs least where the content moves by whole
  device pixels. `GlassContentScroll` and `GlassPageView` see to it; give any
  other scroll view, and one with physics of its own,
  `WholePixelScrollPhysics(parent: ...)`.
- Push inside a tab with `GlassTabStack.of(context).push(GlassPage(...))`.
- To turn the tab bar into a pushed page's own line, as a chat's message field
  and send button, build the page with `GlassPageScaffold(hidesTabBar: true)`
  and draw the line as `GlassIsland`s with ids in a
  `GlassContainer(slot: GlassTabBar.maybeSlotOf(context))`. The glass of the
  tabs becomes the island nearest to them and the circle beside them the one
  nearest to it: it stays on screen, moves, swells and springs back as its
  content changes, and the pop turns it back. Without the slot the bar fades.
  Give the field's island `carriesChild: false`: its text then stays where it
  is laid out.
- Don't branch on the window's width. The scaffold's `layout` policy,
  `GlassTabLayoutPolicy.automatic`, puts the tabs in a bottom bar on a phone
  and in a sidebar on an iPad. Where the window is wide enough, a tab with a
  `detailPlaceholderBuilder` shows its root page beside the page pushed on it.
  Pages keep their state when the layout changes.
- Bar buttons are `GlassBarItem`s: `GlassBarButton`,
  `GlassBarButton.prominent`, `GlassBarSearchItem` and `GlassBarCustomItem`. A
  `GlassBarSpacer` splits them into capsules. Give every item that shows only
  an icon a `semanticLabel`.
- `GlassNavigationBar.preferredSize` is 54 points without a `searchField`, the
  row of an iPhone and an iPad. On the iPhone Duo the row is 58. To lay out
  against a bar, read `extentOf(context)`.

## Controls

- Use the package's widget for an iOS control, not a Material or Cupertino
  one, so it draws with the app's renderer:

  | iOS | apple_liquid_glass |
  | --- | --- |
  | `UIButton`, SwiftUI `Button` with `.glass` | `GlassButton` (`.prominent`, `.clear`, `.plain`, `.gray`, `.tinted`, `.filled`) |
  | `UISwitch`, `UISlider`, `UIStepper` | `GlassSwitch`, `GlassSlider`, `GlassStepper` |
  | `UISegmentedControl`, `UIPageControl` | `GlassSegmentedControl`, `GlassPageControl` |
  | `UITextField`, `UITextView`, `UISearchBar` | `GlassTextField`, `GlassTextView`, `GlassSearchField` |
  | inset grouped `UITableView` | `GlassListSection` of `GlassListRow`s in a `ListView` |
  | `UIDatePicker`, `UIPickerView` | `GlassDatePicker`, `GlassTimePicker`, `GlassCompactDatePicker`, `GlassPicker` |
  | `UIProgressView`, `UIActivityIndicatorView`, `UIRefreshControl` | `GlassProgressView`, `GlassActivityIndicator`, `GlassSliverRefreshControl` |
  | `UIMenu` from a button, context menu | `GlassMenuAnchor`, `GlassContextMenu` |
  | alert, action sheet, sheet, popover | `showGlassAlert`, `showGlassActionSheet`, `showGlassSheet`, `showGlassPopover` |
  | `UISplitViewController` | `GlassSplitView` |
  | SwiftUI `GlassEffectContainer`, `glassEffectID` | `GlassContainer`, `GlassIsland` |

- The widgets draw UIKit's look and layout on every platform.
- A list row's controls go in its `accessories`:
  `GlassListAccessory.custom(GlassSwitch(...))`,
  `GlassListAccessory.disclosureIndicator()` and
  `GlassListAccessory.detail()`.
- A text field's edit menu is the platform's own. Don't draw one. Pass
  `contextMenuBuilder` only where no menu shows, as on iOS before 16.
- Keep a value a finger drives out of the page's `setState`. A slider tells
  its value in every frame of a drag, and a `setState` in the page's `State`
  builds the whole page each time, which warms a phone. Hold the value in a
  `ValueNotifier`, and put the slider and what shows the value each in a
  `ValueListenableBuilder`. A debug build prints which control does this
  (`debugWarnWastedFrames`).
- To give a control your own look, try the widget's `style` first, then the
  theme's `styles`, then the `Raw*` core in `raw.dart` (`RawGlassButton`,
  `RawGlassSwitch`, `RawGlassSlider` and others). A `Raw*` core runs the
  control's motion, input, focus, keys and semantics, and your builder draws
  it.

## Presentations

- `showGlassToast` needs a `GlassToaster` above the navigator and under the
  `GlassScope`.
- For a sheet or page that grows out of a control and lands back in it, wrap
  the control in `GlassZoomSource(source: ...)`. Pass the same `MotionSource`
  to `showGlassSheet(source: ...)` or `GlassPage(source: ...)`.

## Theme and traits

- Theme the app once with `GlassScope(theme: GlassThemeData(...))`.
  `primaryColor` is the accent and `fontFamily` the font of every label.
  `styles` holds one `*Style` per widget class, each built with that class's
  `styleFrom`. A nested `GlassTheme` merges into the one above it.
- Light and dark are traits, not theme. Follow the platform, set
  `GlassScope(traits: GlassTraitsOverrideData(brightness: ...))`, or wrap a
  subtree in a `GlassTraitsOverride`. Around a page it reaches the page's
  bars too. A bar unlike its page takes
  `GlassNavigationBarStyle(brightness: ...)` or `GlassToolbarStyle`'s.
- Reduce Motion, Reduce Transparency, Increase Contrast, Bold Text and text
  scale reach every widget through `GlassTraits`. Don't read them yourself to
  restyle a package widget.
- Size classes come from the app's window. A `MediaQuery` with another size
  changes none of them. To draw a phone inside a larger window, as a preview
  does, wrap it in a `GlassEnvironmentOverride` that sets `formFactor`,
  `horizontalSizeClass` and `verticalSizeClass`.
- Colors are `GlassColors`, the iOS palette, and `GlassDynamicColor` for
  light, dark and high contrast. Text styles come from
  `GlassTheme.textStyleOf(context, role)`, which scales by the role's Dynamic
  Type curve.

## Renderers and glass of your own

- `GlassScope` uses `AdaptiveGlassRenderer`. It draws liquid glass where the
  device draws it well, and fake glass elsewhere and on the web.
  `GlassRendererScope` changes the renderer for a subtree. `FlatGlassRenderer`
  draws no glass.
- Glass of your own is a `GlassSurface`, which follows the app's renderer. A
  body that moves every frame is a `GlassSurface.live`. Don't use the
  renderer's `LiquidGlassLayer` in an app on this package, because it ignores
  the renderer the app picks.
- Glass of any other shape is a `GlassSurface` with an `outline`: one of
  Flutter's borders, such as `StarBorder`, or any path of the body's size as a
  `GlassPathBorder`.
  - The surface clips its content to the outline.
  - Give `GlassPathBorder` a top-level or static function. A closure made in
    `build` measures the outline again on every build.
  - Inside a `GlassGroup` or `GlassContainer` the body draws flat.
  - `GlassSurface.interactive` and `.live` take a `shape` only. An outline that
    moves is a `GlassSurface.written` whose frames carry a `GlassOutline`.
- Glass that grows out of, merges with and flies to other glass is a
  `GlassContainer` of `GlassIsland`s with ids. Islands closer than the
  container's spacing fuse into one body only on liquid glass.
- Two things look like bugs and match iOS. A dragged lens's rim bends the text
  it crosses into blobs with colored fringes. Under Reduce Transparency, glass
  keeps a wide blur and a nearly flat face instead of turning opaque.
- For motion of your own (springs, interactions, presentations), see the
  `apple-liquid-glass-motion` skill. For tests, see the
  `apple-liquid-glass-test-widget-tests` skill of `apple_liquid_glass_test`.

## Examples

An app of two tabs. Every sample here imports the main library, Flutter's
widgets and, for icons, `CupertinoIcons` from the `cupertino_ui` package (with
`cupertino_icons` for its font):

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await precacheGlass();
  runApp(const GardenApp());
}

class GardenApp extends StatelessWidget {
  const GardenApp({super.key});

  @override
  Widget build(BuildContext context) => WidgetsApp(
    color: const Color(0xFF34C759),
    pageRouteBuilder: <T>(settings, builder) =>
        GlassPageRoute<T>(builder: builder, settings: settings),
    builder: (context, child) => GlassScope(
      theme: const GlassThemeData(primaryColor: GlassColors.systemGreen),
      child: GlassToaster(child: child!),
    ),
    home: GlassTabScaffold(
      tabs: [
        GlassTab(
          id: 'plants',
          icon: const Icon(CupertinoIcons.leaf_arrow_circlepath),
          label: const Text('Plants'),
          builder: (context) => const PlantsPage(),
        ),
        GlassTab(
          id: 'settings',
          icon: const Icon(CupertinoIcons.gear),
          label: const Text('Settings'),
          builder: (context) => const GlassPageScaffold(
            navigationBar: GlassNavigationBar(largeTitle: Text('Settings')),
            child: Center(child: Text('Nothing to set')),
          ),
        ),
      ],
    ),
  );
}

class PlantsPage extends StatefulWidget {
  const PlantsPage({super.key});

  @override
  State<PlantsPage> createState() => _PlantsPageState();
}

class _PlantsPageState extends State<PlantsPage> {
  var _watered = false;

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Plants'),
      trailing: [
        GlassBarItem(
          icon: const Icon(CupertinoIcons.add),
          semanticLabel: 'Add a plant',
          onPressed: () => showGlassSheet<void>(
            context: context,
            detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
            builder: (context) => const Center(child: Text('New plant')),
          ),
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              GlassListRow(
                title: const Text('Watered today'),
                accessories: [
                  GlassListAccessory.custom(
                    GlassSwitch(
                      value: _watered,
                      onChanged: (on) => setState(() => _watered = on),
                    ),
                  ),
                ],
              ),
              GlassListRow(
                title: const Text('Fern'),
                accessories: const [GlassListAccessory.disclosureIndicator()],
                onPressed: () => GlassTabStack.of(context).push(
                  const GlassPage(
                    title: 'Fern',
                    child: GlassPageScaffold(
                      navigationBar: GlassNavigationBar(title: Text('Fern')),
                      child: Center(child: Text('Water weekly')),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
```

A button whose glass grows into a menu, and an alert that completes with the
action chosen:

```dart
Widget sortButton(BuildContext context) => GlassMenuAnchor(
  menuChildren: [
    GlassMenuItem(title: 'Name', onPressed: () => debugPrint('by name')),
    GlassMenuItem(
      title: 'Delete All',
      destructive: true,
      onPressed: () async {
        final chosen = await showGlassAlert(
          context: context,
          title: const Text('Delete every plant?'),
          actions: const [
            GlassAlertAction.cancel(child: Text('Cancel')),
            GlassAlertAction.destructive(child: Text('Delete')),
          ],
        );
        if (chosen?.isDestructive ?? false) debugPrint('deleted');
      },
    ),
  ],
  builder: (context, controller, child) => GlassButton(
    onPressed: controller.open,
    child: const Text('Sort'),
  ),
);
```

A sheet that zooms out of the button that shows it:

```dart
class DetailsButton extends StatefulWidget {
  const DetailsButton({super.key});

  @override
  State<DetailsButton> createState() => _DetailsButtonState();
}

class _DetailsButtonState extends State<DetailsButton> {
  final _source = MotionSource(debugLabel: 'details');

  @override
  Widget build(BuildContext context) => GlassZoomSource(
    source: _source,
    child: GlassButton(
      onPressed: () => showGlassSheet<void>(
        context: context,
        source: _source,
        builder: (context) => const Center(child: Text('Details')),
      ),
      child: const Text('Details'),
    ),
  );
}
```

A theme for the whole app, and one button's own style:

```dart
const leafGreen = GlassDynamicColor.withBrightness(
  color: Color(0xFF34C759),
  darkColor: Color(0xFF30D158),
);

Widget themedApp(Widget app) => GlassScope(
  theme: GlassThemeData(
    primaryColor: leafGreen,
    textTheme: const GlassTextTheme(body: TextStyle(fontFamily: 'Inter')),
    styles: [GlassSwitch.styleFrom(activeTrackColor: leafGreen)],
  ),
  child: app,
);

Widget bigSave(VoidCallback onSave) => GlassButton.prominent(
  onPressed: onSave,
  style: GlassButton.styleFrom(padding: const EdgeInsets.all(20)),
  child: const Text('Save'),
);
```

A glass card that follows the app's renderer:

```dart
const card = GlassSurface(
  shape: LiquidRoundedSuperellipse(radius: 24),
  role: GlassRole.panel,
  child: Padding(padding: EdgeInsets.all(20), child: Text('A glass card')),
);
```

Glass in the shape of a star, and of a path drawn by hand:

```dart
const star = GlassSurface(
  outline: StarBorder(points: 5, pointRounding: 0.4),
  child: SizedBox.square(dimension: 160, child: Center(child: Text('Star'))),
);

Path kitePath(Size size) => Path()
  ..moveTo(size.width / 2, 0)
  ..lineTo(size.width, size.height * 0.4)
  ..lineTo(size.width / 2, size.height)
  ..lineTo(0, size.height * 0.4)
  ..close();

const kite = GlassSurface(
  outline: GlassPathBorder(kitePath),
  child: SizedBox(width: 140, height: 180),
);
```

A button of your own look on the glass button's behavior:

```dart
Widget pillButton(VoidCallback onPressed) => RawGlassButton(
  onPressed: onPressed,
  builder: (context, details) => GlassSurface.live(
    frame: details.body,
    states: details.statesListenable,
    glass: const Glass.regular(tint: Color(0xFFFF9500)),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: details.label,
    ),
  ),
  child: const Text('Water'),
);
```
