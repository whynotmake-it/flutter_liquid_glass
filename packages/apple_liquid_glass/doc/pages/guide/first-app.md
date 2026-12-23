---
title: Your first app
words: get started, getting started, tutorial, hello world, primary constructor, class const
---

# Your first app

Build a small app for a greenhouse in six steps, from one page to tabs, switches, a sheet and a theme of its own.

*Recording: A greenhouse app in greens and paper white. The drip line is switched on, the tab bar's lens is dragged to Beds, a sheet grows out of the plus button, and a new bed called Saffron joins the list*

Where you will be after the sixth step.

You need a Flutter project with the package in it and Flutter GPU turned on, as in
[Install](guide/install). Everything below goes into `lib/main.dart`, and after every step you have
an app that runs. From the second step on you see the classes that are new or changed; the whole file
is under "The whole demo" below them.

If the project is fresh from `flutter create`, delete `test/widget_test.dart`: it tests the counter
app you are about to replace. Run on a real phone or on your desktop, since the iOS Simulator draws
only [fake glass](guide/renderers).

## 1. One page with a large title

Replace `lib/main.dart` with this, under two imports:

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';
```

*Recording: A page titled Devices with one blue glass button, which lifts and stretches after a finger that pulls it*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await precacheGlass();
  runApp(const GreenhouseApp());
}

class const GreenhouseApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'Greenhouse',
    color: const Color(0xFF34C759),
    debugShowCheckedModeBanner: false,
    pageRouteBuilder: <T>(settings, builder) =>
        GlassPageRoute<T>(builder: builder, settings: settings),
    builder: (context, child) => GlassScope(child: child!),
    home: const DevicesPage(),
  );
}

class const DevicesPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Devices')),
    child: Center(
      child: GlassButton.prominent(
        onPressed: () => debugPrint('Looking around'),
        child: const Text('Find devices'),
      ),
    ),
  );
}
```

There is no `MaterialApp` here: `WidgetsApp` is Flutter's own, and the glass widgets need nothing
more. Three lines do the work:

- `precacheGlass` loads the shaders, so the first frame already shows real glass.
- `GlassScope` stands in `builder`, above the navigator. Pages, sheets and menus are all pushed below
  it, and take their theme, renderer and accessibility settings from it.
- `pageRouteBuilder` says what kind of route `home` is, and `WidgetsApp` does not start without one.
  A `GlassPageRoute` slides in as pages do on iOS and can be swiped away.

`GlassPageScaffold` is the page: a background, a bar at the top and your content under it. A
`largeTitle` is the big one that stands below the bar until the page scrolls.

Pull the button around before you go on. The stretch is the button's own, and you wrote no code for
it.

### A word on the syntax

`class const GreenhouseApp({super.key})` is a primary constructor: the constructor's parameters stand
after the class name, and `final` or `var` in front of one makes it a field. Dart has them since
3.13. These two classes are the same:

```dart
class const BedName(final String name, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Text(name);
}

class OldBedName extends StatelessWidget {
  const OldBedName(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) => Text(name);
}
```

Write whichever you like: the package takes both.

## 2. A list with switches

Add `CupertinoIcons` to the imports, a class for a device, and a list in place of the button.

```dart
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
```

*Recording: A list of devices in two groups, Water and Climate. A finger drags the first switch and its thumb lifts into a lens, then the heater is tapped on and off*

```dart
class Device(
  final String name,
  final IconData icon,
  final Color color, {
  var bool on = false,
});

class const DevicesPage({super.key}) extends StatefulWidget {
  @override
  State<DevicesPage> createState() => _DevicesPageState();
}

class _DevicesPageState() extends State<DevicesPage> {
  final _water = [
    Device('Drip line', CupertinoIcons.drop_fill, GlassColors.systemBlue),
    Device('Mist', CupertinoIcons.cloud_drizzle_fill, GlassColors.systemTeal),
  ];
  final _climate = [
    Device('Roof vents', CupertinoIcons.wind, GlassColors.systemIndigo),
    Device('Heater', CupertinoIcons.flame_fill, GlassColors.systemOrange),
    Device(
      'Grow lights',
      CupertinoIcons.lightbulb_fill,
      GlassColors.systemYellow,
      on: true,
    ),
  ];

  Widget _row(Device device) => GlassListRow(
    leading: Icon(
      device.icon,
      color: GlassDynamicColor.resolve(device.color, context),
    ),
    title: Text(device.name),
    accessories: [
      GlassListAccessory.custom(
        GlassSwitch(
          value: device.on,
          onChanged: (on) => setState(() => device.on = on),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Devices')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            header: const Text('Water'),
            children: [for (final device in _water) _row(device)],
          ),
          GlassListSection(
            header: const Text('Climate'),
            footer: const Text('The vents close when it rains.'),
            children: [for (final device in _climate) _row(device)],
          ),
        ],
      ),
    ),
  );
}
```

`GlassListSection` is a card of rows with a header above it and a footer below, and `GlassListRow`
puts each part in its place. A control goes into the row's `accessories`, where the row centers it
and keeps its text clear of it.

`GlassContentScroll` around the list tells the page's bars how far it has scrolled. That is what
folds the large title into the bar and blurs the rows that pass under it. Give one to every page that
scrolls.

`GlassColors.systemBlue` is a light and a dark color in one. The glass widgets pick the right one
themselves, but `Icon` and `Text` are Flutter's and cannot, so they get theirs from
`GlassDynamicColor.resolve`. Without it a debug build stops at an assertion.

A `GlassSwitch` keeps no state. It shows `value`, asks for a new one through `onChanged`, and slides
back when you do not give it, as Flutter's own does.

## 3. Tabs

`home` becomes a `GlassTabScaffold`, and the second tab shows the beds of the greenhouse. The devices
page stays as it is.

*Recording: The tab bar's lens is dragged from Devices to Beds. The list of beds scrolls under the glass bar and its large title folds into the top*

```dart
class const GreenhouseApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'Greenhouse',
    color: const Color(0xFF34C759),
    debugShowCheckedModeBanner: false,
    pageRouteBuilder: <T>(settings, builder) =>
        GlassPageRoute<T>(builder: builder, settings: settings),
    builder: (context, child) => GlassScope(child: child!),
    home: GlassTabScaffold(
      tabs: [
        GlassTab(
          id: 'devices',
          icon: const Icon(CupertinoIcons.power),
          label: const Text('Devices'),
          builder: (context) => const DevicesPage(),
        ),
        GlassTab(
          id: 'beds',
          icon: const Icon(CupertinoIcons.tree),
          label: const Text('Beds'),
          builder: (context) => const BedsPage(),
        ),
      ],
    ),
  );
}

class const Bed(final String name, final int moisture, final Color color);

const planted = [
  Bed('Tomatoes', 41, GlassColors.systemRed),
  Bed('Lemons', 68, GlassColors.systemYellow),
  Bed('Basil', 35, GlassColors.systemGreen),
  Bed('Lavender', 22, GlassColors.systemPurple),
  Bed('Carrots', 57, GlassColors.systemOrange),
  Bed('Blueberries', 73, GlassColors.systemIndigo),
  Bed('Radishes', 49, GlassColors.systemPink),
  Bed('Mint', 80, GlassColors.systemMint),
  Bed('Cress', 64, GlassColors.systemTeal),
  Bed('Beans', 52, GlassColors.systemBrown),
];

class const BedsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Beds')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            header: const Text('Soil moisture'),
            children: [
              for (final bed in planted)
                GlassListRow(
                  leading: Icon(
                    CupertinoIcons.circle_fill,
                    color: GlassDynamicColor.resolve(bed.color, context),
                  ),
                  title: Text(bed.name),
                  detail: Text('${bed.moisture}%'),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
```

Every tab has a navigator, a state and a scroll position of its own, and keeps them while you are on
another one. The `id` is what the scaffold knows a tab by, so do not change it between builds.

Hold an iPad sideways, or widen a desktop window past 1024 points, and the bar turns into a sidebar.
You do not check a width for that: [Tabs and sidebar](widgets/tab-scaffold) has the rules and how
to change them.

## 4. A page for each bed

A row that opens something gets an `onPressed` and a disclosure indicator, the small chevron at its
end.

*Recording: A tap on Lavender slides its page in. Water now is pressed, a toast says Lavender watered, and a swipe from the edge brings the list back*

```dart
class const BedsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Beds')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            header: const Text('Soil moisture'),
            children: [
              for (final bed in planted)
                GlassListRow(
                  leading: Icon(
                    CupertinoIcons.circle_fill,
                    color: GlassDynamicColor.resolve(bed.color, context),
                  ),
                  title: Text(bed.name),
                  detail: Text('${bed.moisture}%'),
                  accessories: const [GlassListAccessory.disclosureIndicator()],
                  onPressed: () => GlassTabStack.of(context).push(
                    GlassPage(title: bed.name, child: BedPage(bed)),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class const BedPage(final Bed bed, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(title: Text(bed.name)),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            header: const Text('Soil'),
            children: [
              GlassListRow(
                title: const Text('Moisture'),
                detail: Text('${bed.moisture}%'),
              ),
              const GlassListRow(
                title: Text('Last watered'),
                detail: Text('Yesterday'),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(GlassListSection.margin),
            child: GlassButton.prominent(
              onPressed: () => showGlassToast(
                context: context,
                builder: (context, toast) =>
                    GlassToast(title: Text('${bed.name} watered')),
              ),
              child: const Text('Water now'),
            ),
          ),
        ],
      ),
    ),
  );
}
```

`GlassTabStack.of(context).push` opens the page inside the tab, so the tab bar stays where it is. On
an iPad the same call can put the page [beside the list](widgets/tab-scaffold). The page comes as a
`GlassPage`, a description of it that the tab turns into a route. Its back button is there by itself:
a chevron, which a screen reader calls by the title of the page below.

A toast is a short message that goes away by itself. It needs a `GlassToaster` to show in, and
without one `showGlassToast` throws. The toaster goes under the scope and above the navigator, so
that a toast outlives the page that asked for it:

```dart {2}
Widget scoped(BuildContext context, Widget? child) =>
    GlassScope(child: GlassToaster(child: child!));
```

Give your `WidgetsApp` this `builder` in place of the one from the first step.

## 5. A sheet that adds a bed

`BedsPage` becomes a stateful widget with a list of its own, and its bar gets a plus.

*Recording: A sheet grows out of the plus button. Saffron is typed into its field, the check mark is tapped, the sheet shrinks back into the button and Saffron slides into the list*

```dart
class const BedsPage({super.key}) extends StatefulWidget {
  @override
  State<BedsPage> createState() => _BedsPageState();
}

class _BedsPageState() extends State<BedsPage> {
  final _add = MotionSource();
  final _beds = [...planted];

  Future<void> _plant() async {
    final name = await showGlassSheet<String>(
      context: context,
      source: _add,
      detents: const [GlassSheetDetent.medium],
      builder: (context) => const NewBedSheet(),
    );
    if (name == null || !mounted) return;
    setState(() => _beds.insert(0, Bed(name, 100, GlassColors.systemCyan)));
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      largeTitle: const Text('Beds'),
      trailing: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.add),
          semanticLabel: 'New bed',
          zoomSource: _add,
          onPressed: _plant,
        ),
      ],
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            header: const Text('Soil moisture'),
            ids: _beds,
            children: [
              for (final bed in _beds)
                GlassListRow(
                  leading: Icon(
                    CupertinoIcons.circle_fill,
                    color: GlassDynamicColor.resolve(bed.color, context),
                  ),
                  title: Text(bed.name),
                  detail: Text('${bed.moisture}%'),
                  accessories: const [GlassListAccessory.disclosureIndicator()],
                  onPressed: () => GlassTabStack.of(context).push(
                    GlassPage(title: bed.name, child: BedPage(bed)),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

class const NewBedSheet({super.key}) extends StatefulWidget {
  @override
  State<NewBedSheet> createState() => _NewBedSheetState();
}

class _NewBedSheetState() extends State<NewBedSheet> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _done() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    navigationBar: GlassNavigationBar(
      title: const Text('New bed'),
      leading: [
        GlassBarButton(
          icon: const Icon(CupertinoIcons.xmark),
          semanticLabel: 'Cancel',
          onPressed: () => Navigator.pop(context),
        ),
      ],
      trailing: [
        GlassBarButton.prominent(
          icon: const Icon(CupertinoIcons.check_mark),
          semanticLabel: 'Plant',
          onPressed: _done,
        ),
      ],
    ),
    child: ListView(
      children: [
        GlassListSection(
          footer: const Text('Freshly planted beds start at 100%.'),
          children: [
            GlassTextFieldRow(
              field: GlassTextField(
                controller: _name,
                placeholder: 'What grows in it',
                autofocus: true,
                onSubmitted: (_) => _done(),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
```

A sheet is a page that covers part of the one below, and here its content is `NewBedSheet`. Three
things are new:

- `_add` is a `MotionSource`, a name for a place on the screen. The bar button marks it with
  `zoomSource` and the sheet is told to come from it, so its glass grows out of the button and goes
  back into it. Leave both out and the sheet slides up from the bottom.
- `showGlassSheet` gives back what `Navigator.pop` was called with, or null when the user drags the
  sheet down. `detents` are the heights it rests at: `medium` is about half the screen.
- `ids` tells the section which row is which. With them a new row slides open; without them the list
  changes at once.

The sheet's own bar is the same `GlassNavigationBar`, and the prominent button is the check mark
people know from iOS 27 for "done". A form of one row has nowhere to scroll, so this list goes without
a `GlassContentScroll`.

## 6. A theme of its own

So far the app looks like Settings. A few colors and one `GlassThemeData` make it yours.

*Recording: The same app in greens and paper white, with a moss green title, switches and tab*

```dart
const moss = GlassDynamicColor.withBrightness(
  color: Color(0xFF47702F),
  darkColor: Color(0xFFA3CF7F),
);
const paper = GlassDynamicColor.withBrightness(
  color: Color(0xFFEFEDE1),
  darkColor: Color(0xFF11160E),
);
const card = GlassDynamicColor.withBrightness(
  color: Color(0xFFFCFAF2),
  darkColor: Color(0xFF1F271A),
);

final greenhouseTheme = GlassThemeData(
  primaryColor: moss,
  colorScheme: const GlassColorScheme(
    label: GlassDynamicColor.withBrightness(
      color: Color(0xFF232B1C),
      darkColor: Color(0xFFF0F3E8),
    ),
  ),
  styles: [
    GlassNavigationBar.styleFrom(foregroundColor: moss),
    GlassListSection.styleFrom(backgroundColor: card),
    GlassSwitch.styleFrom(activeTrackColor: moss),
  ],
);

class const GreenhouseApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => WidgetsApp(
    title: 'Greenhouse',
    color: moss.color,
    debugShowCheckedModeBanner: false,
    pageRouteBuilder: <T>(settings, builder) =>
        GlassPageRoute<T>(builder: builder, settings: settings),
    builder: (context, child) => GlassScope(
      theme: greenhouseTheme,
      child: GlassToaster(child: child!),
    ),
    home: GlassTabScaffold(
      tabs: [
        GlassTab(
          id: 'devices',
          icon: const Icon(CupertinoIcons.power),
          label: const Text('Devices'),
          builder: (context) => const DevicesPage(),
        ),
        GlassTab(
          id: 'beds',
          icon: const Icon(CupertinoIcons.tree),
          label: const Text('Beds'),
          builder: (context) => const BedsPage(),
        ),
      ],
    ),
  );
}
```

- `primaryColor` is the accent: buttons, the selected tab, the cursor in a text field.
- `colorScheme` replaces colors of the system wherever the widgets use them. `label` is the color of
  text.
- `styles` holds one entry for each kind of widget you want to change, made by that widget's
  `styleFrom`, and says only what differs from iOS. The switch needs one, since on iOS it is green
  whatever the accent is.

`moss` is a light and a dark color again, this time of your own, so dark mode is done too: the
recording follows the theme of this site.

The background of a page is not part of the theme. Pass `paper` as the `backgroundColor` of the
devices page, the beds page and the page of one bed, in place of
`GlassColors.systemGroupedBackground`.

## Where to go from here

- Look up a widget in [Widgets](widgets/button). Each page has its variants, how to restyle it and
  how to test it.
- Change more than colors: [Four levels of customization](guide/customization).
- See larger screens with their code: [Greenhouse](gallery/greenhouse) and
  [Trips](gallery/trips).
- Write the first test: [Testing an app](testing/overview).
