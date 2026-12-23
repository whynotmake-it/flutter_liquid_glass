---
title: Every setting, every window
---

# Every setting, every window

Run one test under every text size, trait and window a user may have, and under the keyboard.

*Recording: One page steps through six settings: default text, very large text that makes its rows grow and wrap, bold text, dark, Reduce Transparency and right to left.*

One page under six settings. A loop in a test covers twenty-five.

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';

class const SettingsTour({super.key}) extends StatefulWidget {
  @override
  State<SettingsTour> createState() => _SettingsTourState();
}

class _SettingsTourState() extends State<SettingsTour> {
  static const _settings = [
    (name: 'Large', scale: 1.0, rtl: false, traits: GlassTraitsOverrideData()),
    (
      name: 'AX3',
      scale: 40 / 17,
      rtl: false,
      traits: GlassTraitsOverrideData(),
    ),
    (
      name: 'Bold Text',
      scale: 1.0,
      rtl: false,
      traits: GlassTraitsOverrideData(boldText: true),
    ),
    (
      name: 'Dark',
      scale: 1.0,
      rtl: false,
      traits: GlassTraitsOverrideData(brightness: Brightness.dark),
    ),
    (
      name: 'Reduce Transparency',
      scale: 1.0,
      rtl: false,
      traits: GlassTraitsOverrideData(reduceTransparency: true),
    ),
    (
      name: 'Right to left',
      scale: 1.0,
      rtl: true,
      traits: GlassTraitsOverrideData(),
    ),
  ];

  var _at = 0;

  @override
  Widget build(BuildContext context) {
    final setting = _settings[_at];
    return MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(setting.scale)),
      child: Directionality(
        textDirection: setting.rtl ? TextDirection.rtl : TextDirection.ltr,
        child: GlassTraitsOverride(
          data: setting.traits,
          child: BasilPage(
            setting: setting.name,
            onNext: () => setState(() => _at = (_at + 1) % _settings.length),
          ),
        ),
      ),
    );
  }
}

class const BasilPage({
  required final String setting,
  required final VoidCallback onNext,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Basil')),
    toolbar: GlassToolbar(
      items: [
        const GlassBarSpacer.flexible(),
        GlassBarButton(label: Text(setting), onPressed: onNext),
        const GlassBarSpacer.flexible(),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            header: const Text('Today'),
            children: [
              GlassListRow(
                leading: const Icon(CupertinoIcons.drop),
                title: const Text('Water at noon'),
                accessories: [
                  GlassListAccessory.custom(
                    GlassSwitch(
                      value: true,
                      semanticLabel: 'Water at noon',
                      onChanged: (_) {},
                    ),
                  ),
                ],
              ),
              const GlassListRow(
                leading: Icon(CupertinoIcons.sun_max),
                title: Text('Light'),
                detail: Text('6 h'),
              ),
              const GlassListRow(
                leading: Icon(CupertinoIcons.thermometer),
                title: Text('Soil'),
                subtitle: Text('A little dry'),
              ),
            ],
          ),
          Center(
            child: GlassButton.prominent(
              onPressed: () {},
              child: const Text('Water now'),
            ),
          ),
        ],
      ),
    ),
  );
}
```

## Run a screen under every setting

A page breaks at sizes its author never sees. `GlassAccessibilitySettings.all` lists the text sizes
and accessibility settings of iOS, together with dark mode, right to left and a few more. A loop makes
a test of each:

```dart {1,6}
for (final setting in GlassAccessibilitySettings.all) {
  testWidgets('beds in ${setting.name}', (tester) async {
    GlassTestWindows.iPhone.apply(tester);
    await tester.pumpWidget(
      GlassTestApp(
        builder: (context, page) => setting.wrap(page!),
        home: const BedsPage(),
      ),
    );
    await tester.settleMotion();

    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

    await tester.tapGlassBarItem(const ValueKey('add'));
    expect(find.byType(GlassTextField), findsOneWidget);
  });
}
```

A `Row` or `Column` whose children do not fit throws an overflow, which fails the test by itself. Text
that is cut off with an ellipsis throws nothing, so ask for it with a finder or a golden. The two
guidelines are flutter_test's: every target a finger can hit is at least 44 x 44 points and has a
label. The last lines use the page, because a sheet has to fit too. `builder` puts the setting above
the navigator, so the sheet takes it.

One test per setting gives each its own name in the output. `flutter test --name AX4` runs one again.

### The settings

Body text is 17 pt at Large, 14 at xSmall, 28 at AX1 and 53 at AX5. So the page above is laid out
with letters three times their usual size.

A row is a `GlassAccessibilitySetting`. Make your own for a pair that has bitten you:

```dart
const large = GlassAccessibilitySetting(
  name: 'AX1 bold with contrast',
  textScale: 28 / 17,
  traits: GlassTraitsOverrideData(boldText: true, highContrast: true),
);
```

- `name`: `String`. What a test calls the setting, such as `AX5` or `Bold Text`.
- `textScale`: `double`. The scale of text: the body text's size at this setting over its size at Large, the default; 1 is Large.
- `direction`: `TextDirection`. The reading direction.
- `traits`: `GlassTraitsOverrideData`. The traits the setting sets, such as Bold Text, or dark through `GlassTraitsOverrideData.brightness`; a null field keeps the enclosing value.

`GlassAccessibilitySetting.wrap` lays the setting over what is there: a `MediaQuery` with the text
scale, a `Directionality`, a `GlassTraitsOverride` with the traits. Under a plain `WidgetsApp` it goes
into `WidgetsApp.builder` the same way. A test about one trait can give it to the `traits` of
`GlassTestApp` instead.

## Windows

`GlassTestWindow.apply` sizes the test's view, sets its safe areas and its fold, and puts everything
back when the test ends. `GlassTestWindows.all` is the list to loop over:

```dart {9,12}
const withSideColumn = [
  GlassTestWindows.duoCover,
  GlassTestWindows.duoCoverLandscapeCameraLeft,
  GlassTestWindows.duoInner,
  GlassTestWindows.duoInnerHalfOpen,
];

for (final window in GlassTestWindows.all) {
  if (withSideColumn.contains(window)) continue;
  testWidgets(
    'the garden on ${window.name}',
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    (tester) async {
      window.apply(tester);
      await tester.pumpWidget(const GardenApp());
      await tester.settleMotion();

      await tester.selectGlassTab('plants');
      expect(find.byType(PlantsPage), findsOneWidget);
    },
  );
}
```

The loop leaves out four windows of the iPhone Duo, Apple's folding iPhone. In those the status bar
stands in a column at the side, which an app gets only when it
[asks for the column](guide/scope#the-side-column-of-an-iphone-duo). An app that asks for it tests
those four, and leaves out `duoCoverClassic` and `duoInnerClassic`. The window alone decides here: a
test has no iOS for `GlassScope.barColumnBehavior` to ask.

The variant matters for the column. flutter_test runs as Android, where the widgets look for none.

The pictures share one scale. The tinted edge is the safe area, and the amber band is a fold.

**iPhone**

**iPhone Duo**

**iPad**

The cover and the inner screen of the Duo stand here twice: `Classic` without the side column, as an
app gets them by default, and with the wide edge where the column is.

For another window, such as the narrowest your desktop app allows, write one:

```dart
testWidgets('the garden fits its smallest window', (tester) async {
  const GlassTestWindow(
    'smallest desktop window',
    size: Size(360, 480),
    devicePixelRatio: 2,
  ).apply(tester);
  await tester.pumpWidget(const GardenApp());
  await tester.settleMotion();
  expect(find.byType(BedsPage), findsOneWidget);
});
```

- `name`: `String`. What a test calls the window, such as `iPhone portrait`.
- `size`: `Size`. The window's size, in points.
- `padding`: `EdgeInsets`. The window's safe area, in points, which `apply` sets as both the view's padding and its view padding.
- `devicePixelRatio`: `double`. The device pixels of a point.
- `displayFeatures`: `List<DisplayFeature>`. The view's display features, in points, such as a fold.
- `display`: `Size`. The size of the display the window lies on, in points.

## The keyboard

A test shows no keyboard, so a page that keeps its button above one looks fine and never moves.
`GlassTestKeyboard` stands in for the system's. Hand it to the scope and raise it:

```dart
testWidgets('the note field rides the keyboard', (tester) async {
  GlassTestWindows.iPhone.apply(tester);
  final keyboard = GlassTestKeyboard();
  await tester.pumpWidget(
    GlassTestApp(keyboardReader: keyboard, home: const NotesPage()),
  );
  double bottom() => tester.getRect(find.byType(GlassTextField)).bottom;
  final atRest = bottom();

  await tester.raiseGlassKeyboard(keyboard, height: 336);
  expect(bottom(), lessThan(874 - 336));

  await tester.dragGlassKeyboard(keyboard, [300, 240, 200]);
  expect(bottom(), inExclusiveRange(874 - 336, 874 - 200));

  await tester.lowerGlassKeyboard(keyboard);
  expect(bottom(), atRest);
});
```

The window is 874 points tall and the keyboard covers 336 of them. Halfway through, a finger drags
the keyboard down to 200 and holds it there, and the field has to be under the finger, not where the
drag began.

`GlassTestKeyboard.reads` lists the heights the scope read, frame by frame, and
`GlassTestKeyboard.armed` where the fingers that may drag it came down. `GlassTestKeyboard.announce`
and `GlassTestKeyboard.move` are the two halves of the actions above, for a keyboard that does
something stranger. With `tracks: false` the scope hears the announcements and reads no frames.
