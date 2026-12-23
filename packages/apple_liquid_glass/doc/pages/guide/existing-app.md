---
title: In an app you already have
words: material, MaterialApp, migrate, go_router, router
---

# In an app you already have

Put a GlassScope into a MaterialApp, a CupertinoApp or a router, then move to glass one page or one control at a time.

*Recording: An old settings page made of Cupertino widgets. A tap on Playback slides in a new page with a glass switch and a slider, and a swipe takes it away again*

The first page is Cupertino, the second is glass. The app around them is still a CupertinoApp.

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart';

const oldTheme = CupertinoThemeData(
  textTheme: CupertinoTextThemeData(
    textStyle: TextStyle(
      color: CupertinoColors.label,
      fontFamily: 'Inter',
      fontSize: 17,
    ),
    navTitleTextStyle: TextStyle(
      color: CupertinoColors.label,
      fontFamily: 'Inter',
      fontSize: 17,
      fontWeight: FontWeight.w600,
    ),
  ),
);

class const OldApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CupertinoApp(
    debugShowCheckedModeBanner: false,
    builder: (context, child) => GlassScope(child: GlassToaster(child: child!)),
    theme: oldTheme,
    home: const OldSettingsPage(),
  );
}

class const OldSettingsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CupertinoPageScaffold(
    backgroundColor: CupertinoColors.systemGroupedBackground,
    navigationBar: const CupertinoNavigationBar(middle: Text('Settings')),
    child: SafeArea(
      child: CupertinoListSection.insetGrouped(
        children: [
          const CupertinoListTile(title: Text('Profile')),
          const CupertinoListTile(title: Text('Notifications')),
          CupertinoListTile(
            title: const Text('Playback'),
            trailing: const CupertinoListTileChevron(),
            onTap: () => Navigator.push(
              context,
              GlassPageRoute<void>(
                builder: (context) => const NewPlaybackPage(),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class const NewPlaybackPage({super.key}) extends StatefulWidget {
  @override
  State<NewPlaybackPage> createState() => _NewPlaybackPageState();
}

class _NewPlaybackPageState() extends State<NewPlaybackPage> {
  var _gapless = false;
  final _volume = ValueNotifier(0.4);

  @override
  void dispose() {
    _volume.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(
      leading: [
        GlassBarButton(
          icon: const GlassBackChevron(),
          semanticLabel: GlassLocalizations.of(context).backButtonLabel,
          onPressed: () => Navigator.maybePop(context),
        ),
      ],
      title: const Text('Playback'),
    ),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            children: [
              GlassListRow(
                title: const Text('Gapless'),
                accessories: [
                  GlassListAccessory.custom(
                    GlassSwitch(
                      value: _gapless,
                      onChanged: (on) => setState(() => _gapless = on),
                    ),
                  ),
                ],
              ),
            ],
          ),
          GlassListSection(
            header: const Text('Volume limit'),
            children: [
              GlassListRow(
                child: ValueListenableBuilder(
                  valueListenable: _volume,
                  builder: (context, volume, _) => GlassSlider(
                    value: volume,
                    onChanged: (volume) => _volume.value = volume,
                    semanticLabel: 'Volume limit',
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

You do not have to start over. Glass pages are routes on the navigator you have, and glass controls
stand on the pages you have. [Install](guide/install) the packages, then make one change first: a
`GlassScope` above the navigator, which gives all glass below it a theme and a way to draw.

Then look at `environment: sdk:` in your `pubspec.yaml`. It has to be `^3.13.0` or higher, even if your
Flutter is newer, or the samples here stop at `class const`:
[A word on the syntax](guide/first-app#a-word-on-the-syntax). For a Material app with go_router, a
whole `main.dart` stands [below](#with-go_router).

## Put the scope in the builder

`MaterialApp`, `CupertinoApp` and their `.router` forms all have a `builder`, which wraps the
navigator. The scope goes there:

**MaterialApp**

```dart {2-5}
MaterialApp(
  builder: (context, child) => DefaultTextStyle(
    style: const TextStyle(),
    child: GlassScope(child: GlassToaster(child: child!)),
  ),
  theme: materialTheme,
  home: const HomePage(),
)
```

**CupertinoApp**

```dart {3}
CupertinoApp(
  builder: (context, child) =>
      GlassScope(child: GlassToaster(child: child!)),
  theme: cupertinoTheme,
  home: const HomePage(),
)
```

Why there and not around one page: a sheet, a menu and a pushed page are built by the navigator, so
they see what is above the navigator and nothing of the page that opened them. With the scope lower
down, the page would be glass and its sheets flat.

`GlassToaster` is where [toasts](widgets/toast) show. Leave it out if you never call
`showGlassToast`.

The `DefaultTextStyle` is for `MaterialApp`, which draws two yellow lines under text outside a
`Material`, as a warning. A glass page has no `Material`, so the empty style takes the warning away
and lets the scope set iOS's text.

Two steps are not about widgets. [Turn on Flutter GPU](guide/install#turn-on-flutter-gpu) in each
platform's folder, or the glass blurs and never bends. And wait for `precacheGlass` in `main`, as
[Install shows](guide/install#load-the-shaders-before-the-first-frame), so that it is there from
the first frame.

## Bring your theme along

The scope reads the system and not your old theme. Three things usually need a line:

```dart
Widget scoped(BuildContext context, Widget? child) {
  final old = CupertinoTheme.of(context);
  return GlassScope(
    traits: GlassTraitsOverrideData(
      brightness: CupertinoTheme.brightnessOf(context),
    ),
    theme: GlassThemeData(
      primaryColor: old.primaryColor,
      fontFamily: 'Inter',
    ),
    child: child!,
  );
}
```

- **Brightness.** The glass is light or dark as the system is. If your app forces one, or has a
  switch for it, pass it as a trait. In a `MaterialApp` it is `Theme.of(context).brightness`.
- **Accent.** `primaryColor` colors prominent buttons, the selected tab, sliders and the cursor.
- **Font.** Text on glass is San Francisco on Apple's systems and the platform's font elsewhere,
  until you name one.

The scope also sets the style of plain `Text` and the color of plain `Icon`s below it. A Material
`Scaffold` sets its text again and does not notice, but its bare icons turn black, or white in dark
mode. If yours had another color, put your `IconTheme` back around the old pages.

## Move a page at a time

Push the new page with `GlassPageRoute`, from old code or new:

```dart
void openPlayback(BuildContext context) {
  Navigator.push(
    context,
    GlassPageRoute<void>(builder: (context) => const Player()),
  );
}
```

It slides over the old page, and a finger can swipe it back. Its back button is yours to add: a
`GlassNavigationBar` makes one by itself only when the page below is glass too. Over an old page, put
it in `leading`:

```dart
GlassNavigationBar(
  leading: [
    GlassBarButton(
      icon: const GlassBackChevron(),
      semanticLabel: GlassLocalizations.of(context).backButtonLabel,
      onPressed: () => Navigator.maybePop(context),
    ),
  ],
  title: const Text('Playback'),
)
```

Take it out once the page below has moved.

Named routes keep working if you build the route yourself:

```dart
Route<void>? onGenerateRoute(RouteSettings settings) => switch (settings.name) {
  '/player' => GlassPageRoute<void>(
    settings: settings,
    builder: (context) => const Player(),
  ),
  _ => null,
};
```

Glass pages that follow each other share one bar, whose buttons turn into each other as the pages
change. So move pages in the order people walk through them.

A Material widget needs a `Material` above it, and a glass page has none. If you put a Material
`TextField` or `ListTile` on one, wrap it in a transparent `Material`.

## Or a control at a time

A glass control needs only the scope. A `GlassSwitch` works in a Material `ListTile`, and a
`GlassButton` floats over the map you already show. The functions work from old pages too:
`showGlassSheet`, `showGlassAlert` and the rest take any `BuildContext` under the navigator, and give
back a future as `showDialog` does.

Glass shows what is behind it, and a plain white page gives a `GlassButton` nothing to bend. Use
`GlassButton.prominent` there, or one of the flat kinds such as `GlassButton.tinted`.

## Keep your own tabs

`GlassTabScaffold` keeps a navigator for every tab. If your app does that already, take the bar
alone and float it over what you have:

```dart
GlassFloatingTabBar(
  tabBar: GlassTabBar(
    selectedIndex: tab,
    onDestinationSelected: (index) => setState(() => tab = index),
    destinations: const [
      GlassTabDestination(
        icon: Icon(CupertinoIcons.house),
        label: Text('Home'),
      ),
      GlassTabDestination(
        icon: Icon(CupertinoIcons.gear),
        label: Text('Settings'),
      ),
    ],
  ),
  child: IndexedStack(
    index: tab,
    children: const [HomePage(), SettingsPage()],
  ),
)
```

The pages get the height of the bar as bottom padding, so a list ends above it.

## What takes the place of what

| Material | Glass | What changes |
| --- | --- | --- |
| `NavigationBar`, `BottomNavigationBar` | [`GlassFloatingTabBar`](widgets/floating-tab-bar) with a `GlassTabBar` | It goes around the pages and floats over them. Two to five tabs |
| `NavigationRail`, `NavigationDrawer` | [`GlassTabScaffold`](widgets/tab-scaffold) | One widget for the tabs and their pages. A wide window shows the tabs as a sidebar |
| `Scaffold` with an `AppBar` | [`GlassPageScaffold`](widgets/page-scaffold) with a [`GlassNavigationBar`](widgets/navigation-bar) | `actions` are `trailing`, a list of `GlassBarButton`. The page scrolls under the bar |
| `MaterialPageRoute`, `MaterialPage` | [`GlassPageRoute`, `GlassPage`](widgets/page-route) | A swipe takes the page back on every platform |
| `Card` with `ListTile`s | [`GlassListSection`](widgets/list) with `GlassListRow`s | The section draws the card and the lines between rows. `onTap` is `onPressed`, and `trailing` is `accessories`, a list |
| `showModalBottomSheet` | [`showGlassSheet`](widgets/sheet) | Name the heights it rests at in `detents`. A list in it moves the sheet too, without a `DraggableScrollableSheet` |
| `showDialog` with an `AlertDialog` | [`showGlassAlert`](widgets/alert) | An action closes the alert itself, so take the `Navigator.pop` out of its callback |
| `PopupMenuButton` | [`GlassMenuAnchor`](widgets/menu) | The button turns into the menu. Each `GlassMenuItem` has its own `onPressed`, in place of one `onSelected` |
| `DropdownMenu` | [`GlassPopUpButton`](widgets/pop-up-button) | The button shows the choice, and the menu checks it |
| `SnackBar` | [`showGlassToast`](widgets/toast) | It needs the `GlassToaster` [above](#put-the-scope-in-the-builder) and no `Scaffold` |
| `FilledButton`, `TextButton` | [`GlassButton`](widgets/button) | `GlassButton.filled` and `GlassButton.plain` are flat too. `GlassButton.prominent` is glass in your accent |
| `Switch` | [`GlassSwitch`](widgets/switch) | In a row it goes into `accessories` |
| `Slider` | [`GlassSlider`](widgets/slider) | `divisions: 4` is `ticks: 5`: you count the stops |
| `SegmentedButton` | [`GlassSegmentedControl`](widgets/segmented-control) | One choice, so `groupValue` is a value and not a set |
| `TextField` | [`GlassTextField`](widgets/text-field) | No `InputDecoration`: `placeholder`, `labelText` and `errorText` are parameters |
| `CircularProgressIndicator` | [`GlassActivityIndicator`, `GlassProgressView`](widgets/progress) | The first one spins, the second one shows a `value` |

`Checkbox` and `Radio` have [no counterpart](guide/from-cupertino#what-has-no-counterpart), since iOS
has neither. The Material ones go on working beside glass.

## With go_router

This is a whole `lib/main.dart`: a Material app with three tabs under a glass bar, a page that opens
inside a tab, a sheet, and one page that is still Material. It needs `go_router` and `material_ui`
beside [the packages](guide/install#add-the-packages). If your app still imports
`package:flutter/material.dart`, keep that line in place of `material_ui`.

```dart title="lib/main.dart" {7,16,60,73-77,90-92}
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await precacheGlass();
  runApp(const GardenApp());
}

const beds = {'Basil': 35, 'Mint': 80, 'Tomatoes': 41};
const tasks = {'Water': 'Two liters a bed.', 'Weed': 'Along the path.'};

final router = GoRouter(
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => GardenTabs(shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/',
              pageBuilder: (context, state) =>
                  glassPage(state, 'Beds', const BedsPage()),
              routes: [
                GoRoute(
                  path: 'bed/:name',
                  pageBuilder: (context, state) {
                    final name = state.pathParameters['name']!;
                    return glassPage(state, name, BedPage(name));
                  },
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/tasks',
              pageBuilder: (context, state) =>
                  glassPage(state, 'Tasks', const TasksPage()),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/settings',
              builder: (context, state) => const SettingsPage(),
            ),
          ],
        ),
      ],
    ),
  ],
);

Page<void> glassPage(GoRouterState state, String title, Widget child) =>
    GlassPage(key: state.pageKey, title: title, child: child);

class const GardenApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => MaterialApp.router(
    theme: ThemeData(colorSchemeSeed: Colors.green),
    darkTheme: ThemeData(
      colorSchemeSeed: Colors.green,
      brightness: Brightness.dark,
    ),
    routerConfig: router,
    builder: (context, child) {
      final theme = Theme.of(context);
      return DefaultTextStyle(
        style: const TextStyle(),
        child: GlassScope(
          traits: GlassTraitsOverrideData(brightness: theme.brightness),
          theme: GlassThemeData(primaryColor: theme.colorScheme.primary),
          child: child!,
        ),
      );
    },
  );
}

class const GardenTabs(final StatefulNavigationShell shell, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassFloatingTabBar(
    tabBar: GlassTabBar(
      selectedIndex: shell.currentIndex,
      onDestinationSelected: (index) =>
          shell.goBranch(index, initialLocation: index == shell.currentIndex),
      destinations: const [
        GlassTabDestination(icon: Icon(Icons.grass), label: Text('Beds')),
        GlassTabDestination(icon: Icon(Icons.checklist), label: Text('Tasks')),
        GlassTabDestination(icon: Icon(Icons.tune), label: Text('Settings')),
      ],
    ),
    child: shell,
  );
}

class const GardenList(
  final String title,
  final List<GlassListRow> rows, {
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: GlassNavigationBar(title: Text(title)),
    child: GlassContentScroll(
      child: ListView(children: [GlassListSection(children: rows)]),
    ),
  );
}

class const BedsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GardenList('Beds', [
    for (final name in beds.keys)
      GlassListRow(
        title: Text(name),
        accessories: const [GlassListAccessory.disclosureIndicator()],
        onPressed: () => context.go('/bed/$name'),
      ),
  ]);
}

class const BedPage(final String name, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GardenList(name, [
    GlassListRow(
      title: const Text('Soil moisture'),
      detail: Text('${beds[name]}%'),
    ),
  ]);
}

class const TasksPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GardenList('Tasks', [
    for (final MapEntry(key: task, value: hint) in tasks.entries)
      GlassListRow(
        title: Text(task),
        onPressed: () => showGlassSheet<void>(
          context: context,
          detents: const [GlassSheetDetent.medium],
          showDragHandle: true,
          builder: (context) => Center(child: Text(hint)),
        ),
      ),
  ]);
}

class const SettingsPage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Settings')),
    body: ListView(children: const [AboutListTile(applicationName: 'Garden')]),
  );
}
```

- **The tabs.** `goBranch` shows a tab as you left it. Tap the tab you are on, and `initialLocation`
  takes it back to its first page. The bar takes `selectedIndex` from the shell, so a link to `/tasks`
  moves the bar as well.
- **The pages.** `GlassPage` is a `Page`, so it goes into `pageBuilder` in place of a `builder`. A
  swipe back pops the route, and the address follows. The page of a bed gets its back button by
  itself, because the page below is a `GlassPage` too, and a screen reader calls it by that page's
  `title`. While the page below is still an old one with a `builder`, add the button
  [as above](#move-a-page-at-a-time).
- **The key.** `state.pageKey` tells the navigator which route a page belongs to. Without it, going
  from one route to another changes the page in place and nothing slides.
- **The sheet.** It covers the tab bar, and the address stays `/tasks` while it is open.
  [A sheet can have an address too](widgets/sheet#open-it-by-route).
- **The old page.** Settings stays as it was. Its `ListView` ends above the bar by itself.

## When it is all glass

Once no page needs Material or Cupertino, `WidgetsApp` can take the place of the old app. It asks for
a `color` and a `pageRouteBuilder`, both in [Your first app](guide/first-app#1-one-page-with-a-large-title).
There is no hurry, and nothing breaks if you never do it.
