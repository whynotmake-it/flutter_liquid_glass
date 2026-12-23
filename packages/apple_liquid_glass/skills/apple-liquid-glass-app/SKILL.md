---
name: apple-liquid-glass-app
description: >-
  Use for any work on the UI of a Flutter app that has apple_liquid_glass (iOS
  27 Liquid Glass widgets) in its pubspec.yaml, also when the request names no
  package: a new page, settings, lists, tabs, navigation, sheets, menus,
  alerts, toasts, forms, search, theming, dark mode, a control of your own,
  or a move from Material or Cupertino. Use it too when glass looks flat, gray
  or like a plain blur. Covers GlassScope, GlassTabScaffold, GlassPageScaffold,
  GlassButton, GlassListSection, showGlassSheet, GlassMenuAnchor, GlassSurface
  and the other Glass widgets.
---

# Apps on apple_liquid_glass

## Look it up before you write it

The package is newer than what you were trained on, so a class or parameter you
seem to remember is probably a guess. Its whole documentation is installed with
it and matches the version in this project. Run this in the app's root:

```sh
dart run apple_liquid_glass:docs search "ask before a sheet closes"
dart run apple_liquid_glass:docs show widgets/sheet
dart run apple_liquid_glass:docs show widgets/sheet#ask-before-it-closes
dart run apple_liquid_glass:docs api GlassSwitch GlassSheetDetent.medium
```

- `show` prints a page: a complete program that compiles, then one section for
  each thing the widget can do. A long page ends in the list of its sections.
  Read a widget's page before you use it for the first time. It costs less than
  one wrong guess.
- `api` prints the import, the parameters and what each one means, from the
  installed sources. `api --short` leaves the explanations out, which suits a
  question about several names at once. When the analyzer says that a name does
  not exist, ask `api` or `search`. Don't try another spelling.
- `list` names every page.
- The first run in a project takes up to half a minute, because Dart builds the
  package's shaders. After that it takes a second.

Search the package's sources only when the docs leave a question open.

## Which widget, which page

Use the package's widget where one exists. A Material or Cupertino control
beside them ignores the app's glass, theme and Reduce Transparency.

| For | Use | Page |
| --- | --- | --- |
| an app with tabs, a sidebar on a tablet | `GlassTabScaffold` of `GlassTab`s | `widgets/tab-scaffold` |
| tabs whose pages a router keeps | `GlassFloatingTabBar` | `guide/existing-app#with-go_router` |
| a page, `Scaffold` with an `AppBar` | `GlassPageScaffold`, `GlassNavigationBar`, `GlassToolbar` | `widgets/page-scaffold` |
| buttons in a bar | `GlassBarButton`, `GlassBarItem`, `GlassBarSpacer` | `widgets/bar-items` |
| a push, a page that zooms out of a card | `GlassTabStack.of(context).push(GlassPage(...))`, `GlassPageRoute` | `widgets/page-route` |
| `ListTile`s, a settings page | `GlassListSection` of `GlassListRow`s | `widgets/list` |
| `Dismissible`, swipe to delete | `GlassSwipeActions` | `widgets/swipe-actions` |
| `showModalBottomSheet` | `showGlassSheet` | `widgets/sheet` |
| `showDialog`, an action sheet | `showGlassAlert`, `showGlassActionSheet` | `widgets/alert` |
| `PopupMenuButton`, a long press menu | `GlassMenuAnchor`, `GlassContextMenu` | `widgets/menu`, `widgets/context-menu` |
| `DropdownMenu` | `GlassPopUpButton` | `widgets/pop-up-button` |
| `SnackBar` | `showGlassToast` | `widgets/toast` |
| a button of any kind | `GlassButton` (`.prominent`, `.tinted`, `.filled`, `.plain`) | `widgets/button` |
| a switch, slider, stepper, segments | `GlassSwitch`, `GlassSlider`, `GlassStepper`, `GlassSegmentedControl` | `widgets/switch` and so on |
| text input, search | `GlassTextField`, `GlassTextView`, `GlassSearchField` | `widgets/text-field`, `widgets/search-field` |
| a date, a time, wheels | `GlassDatePicker`, `GlassCompactDatePicker`, `GlassTimePicker`, `GlassPicker` | `widgets/date-picker`, `widgets/picker` |
| progress, pull to refresh | `GlassProgressView`, `GlassActivityIndicator`, `GlassSliverRefreshControl` | `widgets/progress`, `widgets/refresh` |
| glass behind a widget of your own | `GlassSurface` | `glass/surface` |
| glass that merges, splits, turns into other glass | `GlassContainer` of `GlassIsland`s | `glass/containers` |
| a control with your look and iOS behavior | its `style`, then a `Raw*` core | `guide/customization`, `widgets/raw` |

More names, one by one: `guide/from-cupertino` and
`guide/existing-app#what-takes-the-place-of-what`. Whole small apps to take
from: `list gallery`.

## Setting up an app

A missing step doesn't fail. The app draws a simpler glass, and it looks like a
bug in the widgets. `guide/install` has each step in full.

1. Flutter GPU is off by default, and without it every glass is fake glass, a
   blur that bends nothing. Turn it on in each platform folder the app ships:
   - iOS, macOS: `<key>FLTEnableFlutterGPU</key><true/>` in `Info.plist`.
   - Android: `<meta-data
     android:name="io.flutter.embedding.android.EnableFlutterGPU"
     android:value="true" />` inside `<application>` of the main
     `AndroidManifest.xml`.
   - Windows, Linux: one line in `main.cpp` and in `my_application.cc`.
2. `await precacheGlass()` before `runApp`. Otherwise the first frames draw fake
   glass and then change.
3. One `GlassScope` in the `builder` of the app's `WidgetsApp`, `MaterialApp`
   or `CupertinoApp`. There it stands above the navigator. Inside `home` or a
   page it doesn't reach sheets, alerts and pushed pages, and they come up flat
   and gray.
4. `GlassToaster` right under the scope, if the app shows toasts.

The iOS Simulator and the web draw fake glass with every step done.

## What compiles and is still wrong

- **Colors.** `GlassColors` are dynamic. The package's widgets resolve them.
  Flutter's own `Text`, `Icon` and `ColoredBox` don't: pass them
  `GlassDynamicColor.resolve(GlassColors.systemRed, context)`. The app's accent
  for something you draw yourself is `GlassTheme.tintOf(context)`, already
  resolved.
- **Scrolling.** A page's scroll view goes inside a `GlassContentScroll`. The
  bars then follow it, the large title folds, and content starts below the bar.
  A `ListView` with a `padding` of its own no longer keeps clear of the bars or
  the keyboard. Give it `MediaQuery.paddingOf(context)` plus yours, with the
  `context` of a `Builder` right around the list.
- **A value under a finger.** A slider reports every frame of a drag. Keep the
  value in a `ValueNotifier` and put a `ValueListenableBuilder` around the
  slider and one around what shows the value. A `setState` in the page builds
  the whole page each time, and the phone gets warm.
- **Alerts.** An action closes the alert by itself. A `Navigator.pop` in its
  callback closes the page below as well. The future completes with the action.
- **Sheets that ask before closing.** Use a `PopScope` inside the sheet when it
  depends on what was typed, and `isDismissible: false` when it always asks.
  Ask from `onDismissAttempt`.
- **Growing out of a control.** Give the control and `showGlassSheet` or
  `GlassPage` the same `MotionSource`: a bar item takes it as `zoomSource`,
  anything else stands in a `GlassZoomSource`.
- **Controls in a row** go into `GlassListRow.accessories`. A bar item or button
  that shows only an icon needs a `semanticLabel`.
- **Light and dark** are not in the theme. The app follows the system. To force
  one, set `traits: GlassTraitsOverrideData(brightness: ...)` on the scope, or
  wrap a part of the app in a `GlassTraitsOverride`.
- **Window width.** Don't branch on it. `GlassTabScaffold` moves between a tab
  bar and a sidebar and keeps the pages' state.
- **A tab bar that turns into the page's own controls**, as in Messages: islands
  in a `GlassContainer(slot: GlassTabBar.maybeSlotOf(context))` on a page with
  `hidesTabBar: true`. Without the slot the bar only fades. `gallery/chat` and
  `widgets/tab-bar` show it.
- **Glass of your own** is a `GlassSurface`, not the renderer's
  `LiquidGlassLayer`, which ignores the renderer the app picked and the system's
  settings. To show that it is disabled, dim what stands on it. An `Opacity`
  that stays over glass costs a new image in every frame that moves below.
- **Glass in list rows** is drawn again in every frame of a scroll. In content,
  use the flat kinds, such as `GlassButton.gray` and `.plain`
  (`guide/performance`).

Two things look like bugs and match iOS: the rim of a dragged lens bends text
into colored blobs, and under Reduce Transparency glass keeps a wide blur.

## Before you say it is done

- `flutter analyze` finds every name that doesn't exist.
- `grep -rl EnableFlutterGPU ios macos android` names one file for each of these
  folders the app has. Nothing else tells you that one is missing: the app runs,
  with fake glass there.
- A widget test finds what compiles and doesn't work, such as an unresolved
  color or a page that overflows at a large text size. Use the
  `apple-liquid-glass-test-widget-tests` skill, from `apple_liquid_glass_test`.
- Springs, gestures and transitions of your own: the
  `apple-liquid-glass-motion` skill.

## An app to start from

`CupertinoIcons` come from the `cupertino_ui` package, their font from
`cupertino_icons`. A text field's `TextInputAction` and `TextCapitalization` are
Flutter's and need `package:flutter/services.dart`.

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
  final _add = MotionSource(debugLabel: 'add a plant');
  var _watered = false;

  Future<void> _empty() async {
    final chosen = await showGlassAlert(
      context: context,
      title: const Text('Delete every plant?'),
      actions: const [
        GlassAlertAction.cancel(child: Text('Cancel')),
        GlassAlertAction.destructive(child: Text('Delete')),
      ],
    );
    if (!mounted || !(chosen?.isDestructive ?? false)) return;
    showGlassToast(
      context: context,
      builder: (context, toast) =>
          const GlassToast(title: Text('Every plant deleted')),
    );
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Plants'),
      trailing: [
        GlassBarItem(
          zoomSource: _add,
          icon: const Icon(CupertinoIcons.add),
          semanticLabel: 'Add a plant',
          onPressed: () => showGlassSheet<void>(
            context: context,
            source: _add,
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
          GlassListSection(
            children: [
              GlassListRow(
                title: Text(
                  'Delete all',
                  style: TextStyle(
                    color: GlassDynamicColor.resolve(
                      GlassColors.systemRed,
                      context,
                    ),
                  ),
                ),
                onPressed: _empty,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
```
