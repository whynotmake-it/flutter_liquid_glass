---
title: Testing an app
words: widget test, WidgetTester, pumpAndSettle, unit test
names: GlassAccessibilitySetting, GlassAccessibilitySettings, GlassContainerBody, GlassContainerBodyKind, GlassContainerProbe, GlassContainerProbing, GlassFinders, GlassFrameWork, GlassFrameWorkTester, GlassKeyboardTester, GlassSemanticsFinders, GlassTestApp, GlassTestKeyboard, GlassTestScope, GlassTestWindow, GlassTestWindows, GlassTester, MotionClockTester, glassPumpStep
---

# Testing an app

Drive a screen the way a finger does, wait until its springs rest, and check what a user would see.

export const rowsOf = (owner, entries) =>
  Object.entries(entries).map(([name, text]) => {
    const id = `apple_liquid_glass_test/${owner}#${name}`;
    return { name, id, href: linkTo(id), html: docHtml(text) };
  });

`apple_liquid_glass_test` helps you write widget tests for an app on `apple_liquid_glass`. It taps,
drags and swipes the widgets as a finger does, waits until their springs have come to rest, and finds
the parts they draw themselves.

*Recording: A finger turns on the switch of the Basil row, swipes the Mint row open, taps Remove, and removes the row in the alert that asks.*

The page most tests here run on. Its code is what they test.

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const BedsPage({super.key}) extends StatefulWidget {
  @override
  State<BedsPage> createState() => _BedsPageState();
}

class _BedsPageState() extends State<BedsPage> {
  final _watered = {'Tomatoes': true, 'Basil': false, 'Mint': true};

  Future<void> _add() async {
    final name = await showGlassSheet<String>(
      context: context,
      detents: const [GlassSheetDetent.medium],
      semanticLabel: 'New bed',
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Align(
          alignment: Alignment.topCenter,
          child: GlassTextField(
            placeholder: 'Name the bed',
            onSubmitted: (name) => Navigator.pop(context, name),
          ),
        ),
      ),
    );
    if (name != null && mounted) setState(() => _watered[name] = false);
  }

  Future<bool> _confirmRemoval(String bed) async {
    final choice = await showGlassAlert(
      context: context,
      title: Text('Remove $bed?'),
      message: const Text('Its watering schedule goes with it.'),
      actions: const [
        GlassAlertAction.cancel(child: Text('Cancel')),
        GlassAlertAction.destructive(child: Text('Remove')),
      ],
    );
    return choice?.isDestructive ?? false;
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Beds'),
      trailing: [
        GlassBarButton(
          key: const ValueKey('add'),
          icon: const Icon(CupertinoIcons.plus),
          semanticLabel: 'New bed',
          onPressed: _add,
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            header: const Text('Watered today'),
            ids: _watered.keys.toList(),
            children: [for (final bed in _watered.keys) _bed(bed)],
          ),
          const LitresSection(),
        ],
      ),
    ),
  );

  Widget _bed(String bed) => GlassSwipeActions(
    trailing: [
      GlassSwipeAction(
        title: 'Remove',
        destructive: true,
        confirm: () => _confirmRemoval(bed),
        onPressed: () => setState(() => _watered.remove(bed)),
      ),
    ],
    child: GlassListRow(
      title: Text(bed),
      accessories: [
        GlassListAccessory.custom(
          GlassSwitch(
            value: _watered[bed]!,
            semanticLabel: 'Water $bed',
            onChanged: (on) => setState(() => _watered[bed] = on),
          ),
        ),
      ],
    ),
  );
}

class const LitresSection({super.key}) extends StatefulWidget {
  @override
  State<LitresSection> createState() => _LitresSectionState();
}

class _LitresSectionState() extends State<LitresSection> {
  var _litres = 4.0;

  @override
  Widget build(BuildContext context) => GlassListSection(
    header: Text('${_litres.round()} litres a bed'),
    children: [
      GlassListRow(
        title: GlassSlider(
          value: _litres,
          max: 10,
          semanticLabel: 'Litres a bed',
          onChanged: (litres) => setState(() => _litres = litres),
        ),
      ),
    ],
  );
}
```

## Write a first test

The package goes beside `flutter_test`. It is not on pub.dev yet, so it comes from Git, and if your
`pubspec.yaml` is the one from [Install](guide/install#add-the-packages), it is there already:

```yaml title="pubspec.yaml"
dev_dependencies:
  flutter_test:
    sdk: flutter
  apple_liquid_glass_test: any

dependency_overrides:
  apple_liquid_glass_test:
    git:
      url: https://github.com/Tembeon/flutter_liquid_glass.git
      ref: main
      path: packages/apple_liquid_glass_test
```

The override stands beside the two for `apple_liquid_glass` and `liquid_glass_renderer`. Give all three
the same `ref`.

This test does what the recording does, and `flutter test` runs it with no flags. Only a test that
draws [liquid glass](testing/goldens#pick-the-glass) needs two:

```dart title="test/beds_test.dart" {6,9-10,12-14}
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:apple_liquid_glass_test/apple_liquid_glass_test.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(MotionClock.debugReset);

  testWidgets('a bed goes once the alert agrees', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(const GlassTestApp(home: BedsPage()));

    await tester.toggleGlassSwitch(find.byType(GlassSwitch).at(1));
    await tester.pickGlassSwipeAction(find.glassListRow('Mint'), 'Remove');
    await tester.pickGlassAlertAction('Remove');

    expect(find.glassListRow('Mint'), findsNothing);
  });
}
```

- `setUp(MotionClock.debugReset)` starts each test on a fresh motion clock. The clock belongs to the
  process. Without the reset, a spring that is still moving or the end of a toast's stay carries over
  from the test before.
- `GlassTestWindows.iPhone` lays the view out as an iPhone, safe areas included. Without it a test
  runs in flutter_test's 800 x 600 box, which no phone has. [Every setting, every
  window](testing/accessibility#windows) lists the others.
- `GlassTestApp` is a small app around the page. [Choose the shell](#choose-the-shell) says what is in
  it.
- Each action waits until the screen rests, so there is no `pump` between them.

To reset the clock for every file at once, put it in the package's test configuration:

```dart title="test/flutter_test_config.dart"
import 'dart:async';

import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUp(MotionClock.debugReset);
  await testMain();
}
```

## Choose the shell

`GlassTestApp` is a small app around one page: a `WidgetsApp` that pushes every route as a
`GlassPageRoute`, under a `GlassTestScope`, which is a `GlassScope` that draws its glass flat. Flat
glass reads nothing of the GPU, so the pixels are the same on every machine. Layout, motion, input
and semantics are those of any app.

- `home`: `Widget`. The first page.
- `navigatorKey`: `GlobalKey<NavigatorState>?`. The key of the app's navigator, to push and pop pages from a test.
- `theme`: `GlassThemeData`, by default `const GlassThemeData()`. The theme of the controls, as an app gives it (`GlassScope.theme`).
- `traits`: `GlassTraitsOverrideData`, by default `const GlassTraitsOverrideData()`. The settings the pages see in place of the platform's, such as Reduce Motion or another place of the Liquid Glass slider (`GlassScope.traits`).
- `keyboardReader`: `GlassKeyboardReader?`. What reads the software keyboard in place of the platform, such as a `GlassTestKeyboard` the test moves, or null for the default (`GlassScope.keyboardReader`).
- `textDirection`: `TextDirection`, by default `TextDirection.ltr`. The reading direction of the pages.
- `builder`: `TransitionBuilder?`. Wraps every page under the scope and above the navigator.

`builder` wraps every page under the scope and above the navigator, so a sheet or a menu the page
shows takes the wrap too. A page that shows toasts needs a `GlassToaster` there, since `showGlassToast`
throws without one:

```dart
await tester.pumpWidget(
  GlassTestApp(
    builder: (context, page) => GlassToaster(child: page!),
    home: const BedsPage(),
  ),
);
```

`GlassTestApp` lists no localization delegates, so the widgets in it speak English. Pump your own
app where the test is about its routes, its languages or its `GlassScope`:

```dart
testWidgets('the app opens on its beds', (tester) async {
  GlassTestWindows.iPhone.apply(tester);
  await tester.pumpWidget(const GardenApp());
  await tester.settleMotion();

  await tester.selectGlassTab('Plants');
  expect(find.byType(PlantsPage), findsOneWidget);
});
```

`GardenApp` stands for your app here. It has two tabs, Beds and Plants, under a plain `GlassScope`.

Under `flutter test` a `GlassScope` reads none of the machine's settings. It takes the traits you give
it and the defaults of a fresh phone for the rest.

## Act as a finger

`GlassTester` adds an action to `WidgetTester` for nearly everything a user does to the widgets. An
action finds its target where the screen shows it, sends the touches of a finger, and waits with
[`settleMotion`](testing/motion). When the target is missing, it fails with a sentence, such as `The menu
shows no entry Weekdays.`

`tap(find.text(...))` works on a `GlassButton`, and stops working in these places:

- **The same title stands twice.** While the alert is up, `Remove` is the title of the row's action
  and of the alert's. `pickGlassAlertAction` looks inside the topmost dialog.
- **Something else takes the touch.** A bar draws its items itself and hears their taps, a menu draws
  its entries as one.
- **The gesture has a shape.** A slider ignores the first points of a drag, a menu that a finger
  holds open picks nothing until the finger has left the button, and a sheet reads the speed you let
  go at.

The actions follow three verbs: `select` chooses among stops, `set` gives a continuous value, `pick`
performs an entry.

### Controls

The page under this test holds one of each control, and a line of text that says what they are set to:

```dart
testWidgets('basil gets a schedule of its own', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: SchedulePage()));

  await tester.setGlassSlider(find.byType(GlassSlider), 6);
  await tester.stepGlassStepper(find.byType(GlassStepper));
  await tester.selectGlassSegment(
    find.byType(GlassSegmentedControl<Soil>),
    Soil.clay,
  );
  await tester.selectGlassDate(
    find.byType(GlassDatePicker),
    DateTime(2027, 3, 8),
  );

  expect(find.text('6 litres, 2 times a day, clay, from 3/8'), findsOneWidget);
});
```

The first argument finds the control or a widget around it. A control shows what your app passes
back, so an action that repeats itself until the value is right fails when `onChanged` never reaches
the value.

### Text and search

```dart
testWidgets('a new bed joins the list', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: BedsPage()));

  await tester.tapGlassBarItem(const ValueKey('add'));
  await tester.submitGlassText(find.byType(GlassTextField), 'Rosemary');

  expect(find.glassListRow('Rosemary'), findsOneWidget);
});
```

### Lists

```dart
testWidgets('a swiped row closes and keeps its bed', (tester) async {
  await tester.pumpWidget(const GlassTestApp(home: BedsPage()));
  final mint = find.glassListRow('Mint');

  await tester.swipeGlassRow(mint);
  expect(find.text('Remove').hitTestable(), findsOneWidget);

  await tester.closeGlassSwipeActions(mint);
  expect(find.text('Remove').hitTestable(), findsNothing);
  expect(mint, findsOneWidget);
});
```

A row may be named by anything in it, such as its title. The controls a list shows while it edits are
there only under a `GlassListEditing` that is on, and the actions on them say so when they are
missing.

### Bars, tabs and pages

```dart
testWidgets('a plant opens, and a swipe goes back', (tester) async {
  GlassTestWindows.iPhone.apply(tester);
  await tester.pumpWidget(const GardenApp());
  await tester.selectGlassTab('plants');

  await tester.tap(find.glassListRow('Basil'));
  await tester.settleMotion();
  expect(find.byType(PlantPage), findsOneWidget);

  await tester.swipeGlassPageBack();
  expect(find.byType(PlantPage), findsNothing);
});
```

A plain `tap` starts the push here, so the test waits by itself. A test that taps and expects at once
finds the page still on its way in.

### Menus, alerts and sheets

```dart
testWidgets('the plants sort by light', (tester) async {
  GlassTestWindows.iPhone.apply(tester);
  await tester.pumpWidget(const GlassTestApp(home: PlantsPage()));

  await tester.pickGlassMenuItem(
    find.glassBarItem(const ValueKey('sort')),
    'Light',
    submenus: ['Sort by'],
  );

  final basil = tester.getTopLeft(find.glassListRow('Basil'));
  final mint = tester.getTopLeft(find.glassListRow('Mint'));
  expect(basil.dy, lessThan(mint.dy));
});
```

The finder of a sheet action names anything inside the sheet, such as its title.

## Find what the widgets draw

The same word often stands in several places: a tab's title is also the title of its page. These
finders ask for the part.

## Look inside a glass container

The islands of a `GlassContainer` hand their glass to it, and it draws them apart, as one body, or
still fading out. `GlassContainerProbing.probeGlassContainer` lists the bodies it draws now:

```dart
testWidgets('water and light share one body of glass', (tester) async {
  await tester.pumpWidget(
    const GlassTestApp(
      home: Center(
        child: GlassContainer(
          key: ValueKey('care'),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassIsland(id: 'water', union: 'care', child: Text('Water')),
              GlassIsland(id: 'light', union: 'care', child: Text('Light')),
              SizedBox(width: 24),
              GlassIsland(id: 'more', child: Text('More')),
            ],
          ),
        ),
      ),
    ),
  );
  await tester.settleMotion();

  final probe = tester.probeGlassContainer(
    find.byKey(const ValueKey('care')),
  );
  expect(probe.unions, hasLength(1));
  expect(probe.islands.map((body) => body.id), ['more']);
});
```

A probe is the container at one moment, so make another after a pump. It reads what the container
means to draw: a clip or an opacity above it is not in there. The bars of a page hold their items in
containers too, so name yours with a key. `GlassContainerProbing.probeGlassContainers` takes every
container the finder finds.
`GlassContainerProbe.island` gives the body of one island, or null while a union draws it.

- `bodies`: `List<GlassContainerBody>`. Every body the container draws now: islands that draw their own glass, then unions, then islands leaving, whatever their opacity.
- `islands`: `List<GlassContainerBody>`. The bodies of the islands that draw glass of their own.
- `unions`: `List<GlassContainerBody>`. The bodies of the unions.
- `leaving`: `List<GlassContainerBody>`. The bodies of the islands that are leaving.
- `shownByContainer`: `List<GlassContainerBody>`. The bodies the container draws itself, the unions and the islands leaving, that show now: `GlassContainerBody.opacity` above 0. The islands' own bodies are in `islands`.

Each `GlassContainerBody` says where it is and how far it has come:

- `kind`: `GlassContainerBodyKind`. What drew the body.
- `frame`: `GlassFrame`. The frame the body draws, as the surface under it follows it.
- `rect`: `Rect`. Where the body is drawn, in global coordinates, before `scaleX` and `scaleY`.
- `id`: `Object?`. The `GlassIsland.id` of an `GlassContainerBodyKind.island`, or null for a body that has none or of another kind.
- `opacity`: `double`. How present the body is, 0 gone to 1 fully there.
- `scaleX`: `double`. The horizontal scale of the body about the center of `rect`.
- `scaleY`: `double`. The vertical scale of the body about the center of `rect`.
- `swell`: `double`. The larger of `scaleX` and `scaleY`.
- `scaledRect`: `Rect`. Where the body shows: `rect` scaled by `scaleX` and `scaleY` about its center.
- `isShown`: `bool`. Whether the body shows at all: its `opacity` is above 0.

Its `kind` is a `GlassContainerBodyKind`: `island`, `union`, or `leaving` for an island that is gone
from the tree and still fades out where it was.

## Reference

- GlassAccessibilitySetting: One setting a test runs a screen under: a Dynamic Type size, a reading direction and the traits a `GlassTraitsOverride` sets, dark among them.
- GlassAccessibilitySettings: The accessibility settings iOS offers, one row each, for a test to run a screen under: each Dynamic Type size and each trait a `GlassTraitsOverrideData` carries.
- GlassContainerBody: One glass body a `GlassContainer` draws now: where it is, how present it is and how far it is scaled.
- GlassContainerBodyKind: What drew a `GlassContainerBody`.
- GlassContainerProbe: What one `GlassContainer` draws now, as a test reads it.
- GlassContainerProbing: The probe of a container.
- GlassFinders: Finders for the widgets of `apple_liquid_glass`.
- GlassFrameWork: What the frames of a stretch of a test did on the UI thread, from `GlassFrameWorkTester.watchFrameWork`.
- GlassFrameWorkTester: Checks on what a screen costs while nothing changes on it and while a finger moves.
- GlassKeyboardTester: Moves a `GlassTestKeyboard` as iOS moves the software keyboard.
- GlassSemanticsFinders: Finders for what the widgets of `apple_liquid_glass` read to assistive technology, for what is not one widget of its own.
- GlassTestApp: The shell a test pumps a screen in: a [`WidgetsApp`](https://api.flutter.dev/flutter/widgets/WidgetsApp-class.html) that pushes every route as a `GlassPageRoute`, under a `GlassTestScope`.
- GlassTestKeyboard: A software keyboard a test moves, which the `GlassScope` given it (`GlassScope.keyboardReader`) reads as it reads iOS's.
- GlassTestScope: A `GlassScope` whose glass draws the same on every machine, for goldens and pixel tests: the flat renderer, which reads nothing of the GPU.
- GlassTestWindow: A window of an iPhone, an iPhone Duo or an iPad as iOS 27.2 reports it to an app, in points: its size, its safe area, the display it lies on and the display's pixel ratio. `apply` lays a test's view out as the window.
- GlassTestWindows: The windows iOS 27.2 gives an app on an iPhone, an iPhone Duo and an iPad, as `GlassTestWindow`s, one row each: the device in each orientation, and an iPad's narrowest and widest app windows.
- GlassTester: What the widgets of `apple_liquid_glass` take from a test, as a user gives it.
- MotionClockTester: What a test of a tree that moves on a `ManualMotionClock` takes from it: frames on that clock, and checks that the tree moves on it alone.
- glassPumpStep: The step of every pump `GlassTester` makes, `GlassTester.settleMotion`'s by default: 16 ms of the binding's test time, about a frame of a 60 Hz display.
