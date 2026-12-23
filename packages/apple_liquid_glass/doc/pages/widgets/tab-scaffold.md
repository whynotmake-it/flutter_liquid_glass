---
title: Tabs and sidebar
words: CupertinoTabScaffold, NavigationRail, NavigationDrawer, Drawer, sidebar
names: GlassSelectTabIntent, GlassTab, GlassTabController, GlassTabLayout, GlassTabLayoutPolicy, GlassTabLayoutState, GlassTabPlacement, GlassTabScaffold, GlassTabSidebar, GlassTabSidebarPanel, GlassTabSidebarRow, GlassTabSidebarRowBuilder, GlassTabSidebarRowDetails, GlassTabSidebarStyle, GlassTabStack
---

# Tabs and sidebar

The frame of an app with tabs. A tab bar on a phone, a sidebar in a wide window, and each tab keeps its own stack of pages through both.

*Recording: A pointer drags a window from the width of a phone to the width of an iPad. The tab bar at the bottom gives way to a sidebar, and the photos fill the new width; dragged back, the bar returns.*

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoIcons;
import 'package:flutter/widgets.dart';
import 'package:glass_docs_demos/demos/tab_scaffold/_photos.dart';
import 'package:glass_docs_demos/demos/tab_scaffold/_window.dart';

class const PhotosApp({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => GlassTabScaffold(
    layout: const GlassTabLayoutPolicy.desktop(),
    tabs: [
      GlassTab(
        id: 'library',
        icon: const Icon(CupertinoIcons.photo),
        selectedIcon: const Icon(CupertinoIcons.photo_fill),
        label: const Text('Library'),
        builder: (context) => const PhotoGrid('Library'),
      ),
      GlassTab(
        id: 'places',
        icon: const Icon(CupertinoIcons.map),
        selectedIcon: const Icon(CupertinoIcons.map_fill),
        label: const Text('Places'),
        badge: const GlassBadge.count(3),
        builder: (context) => const PhotoGrid('Places', from: 2),
      ),
      GlassTab(
        id: 'shared',
        icon: const Icon(CupertinoIcons.person_2),
        selectedIcon: const Icon(CupertinoIcons.person_2_fill),
        label: const Text('Shared'),
        builder: (context) => const PhotoGrid('Shared', from: 4),
      ),
    ],
  );
}
```

`PhotoGrid` is in a file beside this one.

## Use it

`GlassTabScaffold` is usually the `home` of an app. Give it a `GlassTab` for each place your app has,
two to five on a phone:

- `id` names the tab. Its pages, its state and its saved layout go by it, so you can reorder, add and
  remove tabs and each keeps what it had.
- `icon` and `label` are what the bar and the sidebar show. `selectedIcon`, `badge`, `enabled` and
  the rest of a `GlassTabDestination` work as on the [tab bar's page](widgets/tab-bar).
- `builder` builds the tab's first page, usually a [`GlassPageScaffold`](widgets/page-scaffold).

A tab is built when it is first selected. After that it stays: scroll positions, text and pages are
there when the user comes back. While it is out of sight its animations are paused.

The [tab bar](widgets/tab-bar) of the scaffold is set up by parameters of the same names:
`minimizeBehavior`, `bottomAccessory`, `accessoryBuilder` and `style`. The circle beside the tabs is
`search` or `action`, one of the two.

## Open pages inside a tab

*Recording: A tap on an album opens its photo over the list, under the same tab bar. A tap on the selected tab goes back to the list.*

```dart
GestureDetector(
  onTap: () => GlassTabStack.of(context).push(
    GlassPage<void>(child: AlbumView(album, _photos[album]!)),
  ),
```

Every tab is a stack of pages. `GlassTabStack.of` finds the one your widget is on:

- `GlassTabStack.push` opens a `GlassPage` on top of the page that asked. Whatever stood above that
  page goes, so a list beside its detail replaces the detail.
- `GlassTabStack.pop` takes the page off, `GlassTabStack.popToRoot` all of them.
- `GlassTabStack.tab`, `GlassTabStack.depth` and `GlassTabStack.page` say where you are. The first
  page has depth 0.

`GlassTabStack.maybeOf` gives null outside a scaffold.

A tap on the selected tab goes back to its first page. Set `GlassTab.onReselected` to do something
else, such as scrolling to the top. The callback then replaces the popping.

### Open a page from outside

A link or a notification has no context on a tab. Give the scaffold a `GlassTabController` and write
to it:

```dart
void openTrip(String id) {
  controller
    ..selectedTab = 'trips'
    ..setPages('trips', [GlassPage<void>(child: TripPage(id))]);
}
```

`GlassTabController.push`, `GlassTabController.pop` and `GlassTabController.popToRoot` change one
tab's pages, and `GlassTabController.pagesOf` lists them. The scaffold writes to the controller too.
A tap on the bar or a back swipe reaches its listeners.

### Keep the pages in your own state

If your pages come from a store or a router, give a tab `pages` and `onDidRemovePage`. The scaffold
then holds no copy. It shows your list and tells you which page the user took off:

```dart
GlassTab(
  id: 'trips',
  icon: const Icon(CupertinoIcons.airplane),
  label: const Text('Trips'),
  builder: (context) => const TripList(),
  pages: [
    for (final id in openTrips)
      GlassPage<void>(key: ValueKey(id), child: TripPage(id)),
  ],
  onDidRemovePage: (page) =>
      setState(() => openTrips.remove((page.key! as ValueKey<String>).value)),
)
```

Give pages a key, as in a `Navigator`. A page without one is matched by its place in the list.
`GlassTabStack.push` is an error on such a tab: add the page to your list instead.

## Show a list beside its pages

*Recording: A wide window with a list of hikes at the left and a photo of the selected one at the right. A tap on another hike changes the photo.*

```dart
GlassTab(
  id: 'hikes',
  icon: const Icon(CupertinoIcons.map),
  selectedIcon: const Icon(CupertinoIcons.map_fill),
  label: const Text('Hikes'),
  builder: (context) => const HikeList(),
  detailPlaceholderBuilder: (context) => const HikePhoto(
    Photo.alpine,
    'Where to next?',
  ),
),
```

`Photo` is this site's set of pictures. Put an image of yours in its place.

Give a tab a `detailPlaceholderBuilder` and it is a list with a detail. Where there is room, its
first page stands in a column and the pages it opens stand beside it. The placeholder fills that
place until something is opened. It already stands on a page with an empty navigation bar, so return
only its content. In a narrow window the same pages cover the list, and they keep their state on the
way.

A button hides and shows the column. Set `GlassTab.showsListButton` to false to keep it always in
place. The user can also drag the edge between the two.
`GlassTabController.splitOf` holds the column's width and whether it shows.

The columns are those of a [`GlassSplitView`](widgets/split-view).

## Decide where the tabs go

`layout` takes a `GlassTabLayoutPolicy`. It looks at the size and the `GlassEnvironment`, never at
the platform, so a window of one size lays out the same on every desktop and in a browser. Two
policies are ready to use, `GlassTabLayoutPolicy.automatic` and `GlassTabLayoutPolicy.desktop`:

| Window | Automatic | Desktop |
| --- | --- | --- |
| Under 668 points wide | bar at the bottom | bar at the bottom |
| A phone held sideways | bar at the bottom | sidebar beside the content |
| 668 points and wider | wide bar at the bottom | sidebar beside the content |
| 1024 and wider, and not taller than wide | sidebar beside the content | sidebar beside the content |

The two also treat the sidebar differently:

- Under `GlassTabLayoutPolicy.automatic` it hides behind its button. The choice lasts as long as the
  scaffold does, and a [saved layout](#let-the-user-size-the-sidebar) leaves it out.
- Under `GlassTabLayoutPolicy.desktop` it folds into a rail of icons, and a saved layout keeps the
  choice.

`GlassTabLayoutPolicy.automatic` is the default and follows iOS and iPadOS, except in two places.
Where iPadOS moves the tabs to the top of the window, and where an iPhone Duo stands them at its
side, they stay at the bottom. Take `GlassTabLayoutPolicy.desktop` for an app that lives in windows.

`GlassTabLayoutPolicy.custom` takes a function that returns a `GlassTabLayout`:

```dart
GlassTabScaffold(
  layout: GlassTabLayoutPolicy.custom(
    (environment, size) => size.width < 900
        ? const GlassTabLayout.bottom()
        : const GlassTabLayout.sidebar(beside: true, hides: false),
    remembersSidebar: true,
  ),
  tabs: tabs,
)
```

`GlassTabLayout.bottom` is the bar. `GlassTabLayout.sidebar` is the sidebar, `beside` the content or
over it. Over the content it dims what it covers, and a tap there hides it. The rest are sizes and
what a hand may do:

- `placement`: `GlassTabPlacement`. Where the tabs go.
- `sidebarBeside`: `bool`. Whether the sidebar stands beside the content and shows by itself, where `placement` is `GlassTabPlacement.sidebar`.
- `sidebarHides`: `bool`. Whether the sidebar hides into its button.
- `sidebarFolds`: `bool`. Whether the sidebar folds into a rail of icons.
- `sidebarWidth`: `GlassWidthRange`. The sidebar's widths.
- `railWidth`: `double`. The width of the sidebar folded into a rail.
- `minimumContentWidth`: `double`. The width the sidebar leaves the content beside it at the least.
- `sidebarPanel`: `GlassTabSidebarPanel`. What the sidebar stands on.
- `sidebarMargin`: `double`. The room between a floating sidebar and the window's edges, and between it and the content beside it.
- `list`: `GlassSplitViewMode`. How a tab with a `GlassTab.detailPlaceholderBuilder` shows its root page, the list, beside the pages it opens: as one stack where its pages cover it, or as a split view's primary column.
- `listWidth`: `GlassWidthRange`. A list's widths beside its pages.

`GlassTabLayout.placement` is one of:

- `bottom`: A tab bar floating over the bottom of the content, each tab one stack or a list beside its pages, as on an iPhone.
- `sidebar`: A tab sidebar, which folds into a rail of icons and hides into its button alone, as its `GlassTabLayout` allows, as on an iPad.

A page that wants to know reads `GlassTabScaffold.maybeLayoutOf`. For a policy of your own that is
constant or compares by value, extend `GlassTabLayoutPolicy` and override
`GlassTabLayoutPolicy.resolve`.

### Keep rows clear of the sidebar

The sidebar lies over the page, so a photo or a background runs on under its glass. What has to stay
clear reads the width of the sidebar from the side padding of `MediaQuery`. A `GlassNavigationBar` and
a `GlassListSection` do that by themselves. The rows of a plain `ListView` don't: they start at the
edge of the window, under the sidebar. Wrap them in a `SliverSafeArea`:

```dart
GlassContentScroll(
  child: CustomScrollView(
    slivers: [
      SliverSafeArea(sliver: SliverList.list(children: rows)),
    ],
  ),
)
```

It also keeps them clear of the bars at the top and the bottom.

## Let the user size the sidebar

*Recording: A finger drags the edge of the sidebar to the left. Past its minimum the sidebar folds into a rail of icons; dragged back out, the titles return.*

```dart
layout: const GlassTabLayoutPolicy.desktop(
  sidebarWidth: GlassWidthRange(minimum: 220, preferred: 260, maximum: 340),
  railWidth: 76,
),
```

The sidebar's edge follows the hand between the minimum and the maximum of
`GlassTabLayout.sidebarWidth`. 50 points past the minimum it folds into a rail of icons. Where the
layout lets it hide, 50 points past the rail hide it behind its button. The same drag brings it back
at the width it had, and a double tap on the edge resets it. `resizable: false` turns off this drag
and the one of the list column. The buttons stay.

To open the app the way it was left, store what the controller says:

```dart
controller.layoutState = GlassTabLayoutState.fromJson(saved);
controller.addListener(() => store(controller.layoutState.toJson()));
```

`GlassTabLayoutState` holds only what the user chose: the width of the sidebar, whether it is a rail,
the list column of each tab and, under a policy that remembers the sidebar, whether it shows. What
they left alone still follows the layout.

The same choices are on the controller as `GlassTabController.sidebarShown`,
`GlassTabController.sidebarWidth` and `GlassTabController.sidebarRail`. Set them to move the sidebar
from code.

**State restoration** With a `restorationId` the scaffold restores the selected tab and, by each tab's `id`, what the tab's
first page restores. Pages you pushed don't come back: to restore those too, keep them in your own
state and pass them as [`pages`](#keep-the-pages-in-your-own-state). If you pass a controller,
restoring the selected tab is up to you as well.

## Stand the sidebar on something else

*Recording: A sidebar on a panel of glass that floats 12 points inside the window, photos beside it.*

```dart
layout: const GlassTabLayoutPolicy.desktop(
  sidebarPanel: GlassTabSidebarPanel.floating,
  sidebarMargin: 12,
),
```

`GlassTabSidebarPanel` says what the sidebar stands on:

- `glass`: Glass to the window's edges, one with the button it morphs from, as UIKit draws its sidebar.
- `flush`: Part of the window: an opaque fill (`GlassTabSidebarStyle.backgroundColor`) and a hairline on the content's side, no glass.
- `floating`: Glass `GlassTabLayout.sidebarMargin` from the window's edges, its corners concentric with the window's where they are known (`GlassEnvironment.windowCornerRadius`) and the button's elsewhere; the content stands beside it, the margin past it.

A sidebar over the content floats on every panel but `GlassTabSidebarPanel.glass`.

## Fill the sidebar

*Recording: A sidebar titled Expeditions whose rows are photos of a desert, a lake and a cove.*

```dart
sidebarHeader: const Padding(
  padding: EdgeInsets.fromLTRB(10, 0, 10, 12),
  child: Text(
    'Expeditions',
    maxLines: 1,
    softWrap: false,
    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
  ),
),
sidebarRowBuilder: (context, row) {
  final index = row.index;
  if (index == null) return GlassTabSidebarRow(details: row);
  return Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: PhotoRow(
      photo: _tabs[index].$3,
      selected: row.selected,
      open: row.open,
      title: row.destination.label,
    ),
  );
},
```

- `sidebarHeader` stands above the rows, `sidebarFooter` at the bottom.
- `GlassTab.atSidebarEnd` moves a tab's row down there too, above the footer: an account, an archive.
- `sidebarTopBackground` fills the band beside the sidebar's button. On a desktop, put the area that
  drags the window there.
- `search` and `action` become rows. The search field moves into the navigation bar of the page that
  `searchBuilder` builds, so give that page a `GlassNavigationBar`. Without one there is no field.
- `bottomAccessory` leaves the sidebar alone and floats over the bottom of the content, always on the
  stock glass: `accessoryBuilder` is for the bar.

`sidebarStyle` colors the stock rows. `GlassTabSidebar.styleFrom` makes a `GlassTabSidebarStyle` from
plain values:

```dart
GlassTabScaffold(
  sidebarStyle: GlassTabSidebar.styleFrom(
    indicatorColor: brand,
    selectedForegroundColor: const Color(0xFFFFFFFF),
    rowHeight: 52,
  ),
  tabs: tabs,
)
```

- `backgroundColor`: `Color?`. What the sidebar's panel is filled with: the opaque fill of a `GlassTabSidebarPanel.flush` panel, the scaffold's background by default, and a tint over a glass one, which the button's glass crosses into as it morphs into the sidebar, none by default.
- `separatorColor`: `Color?`. The hairline a `GlassTabSidebarPanel.flush` panel draws on the content's side; `GlassColors.separator` by default.
- `indicatorColor`: `Color?`. The pill of the selected row; the accent by default.
- `quietIndicatorColor`: `Color?`. The pill of the selected row while the selection is quiet (`GlassTabSidebar.quietSelection`); UIKit's gray by default.
- `foregroundColor`: `WidgetStateProperty<Color?>?`. The color of a row's title: the label of `GlassTheme.colorsOf` by default, and on an opaque pill of the selected row the color that reads on it.
- `iconColor`: `WidgetStateProperty<Color?>?`. The color of a row's glyph: the accent by default, and on an opaque pill of the selected row the color that reads on it.
- `overlayColor`: `WidgetStateProperty<Color?>?`. The wash over a row under a finger, a pointer or the focus, resolved with [`WidgetState.pressed`](https://api.flutter.dev/flutter/widgets/WidgetState.html#pressed), [`WidgetState.hovered`](https://api.flutter.dev/flutter/widgets/WidgetState.html#hovered) or [`WidgetState.focused`](https://api.flutter.dev/flutter/widgets/WidgetState.html#focused), as `ButtonStyle.overlayColor` is: UIKit's quiet gray by default, which reads on the page's ground; a row drawn on a fill of its own, such as an action on a capsule of the accent, gives one that reads there.
- `textStyle`: `WidgetStateProperty<TextStyle?>?`. The text style of a row's title: the theme's body style, 17 points, medium on the selected row, by default.
- `iconSize`: `double?`. The size of a row's glyph: 24 by default.
- `rowHeight`: `double?`. The height of a row at the default text size, which a `GlassTabSidebarRow` grows past with its text, and the width of its circle on the rail: 44 by default.
- `padding`: `EdgeInsetsDirectional?`. The room around the rows inside the sidebar: from its leading and trailing sides, from the top of its safe area, which leaves the sidebar's button its row, and from the bottom of it. 20, 63, 16 and 20 by default; the rail centers its rows instead of `padding`'s sides.

`sidebarRowBuilder` draws the rows your way. The sidebar still makes each row one button, with its
keys and its semantics. A `GlassTabSidebarRowBuilder` gets `GlassTabSidebarRowDetails`:

- `destination`: `GlassTabDestination`. The tab the row shows; on the action's row, the action's icon with its semantic label for a title.
- `index`: `int?`. The tab's position in `GlassTabSidebar.destinations`, or null on the action's row.
- `selected`: `bool`. Whether the row's tab is the selected one.
- `quietSelection`: `bool`. Whether the selection is quiet (`GlassTabSidebar.quietSelection`).
- `states`: `ValueListenable<Set<WidgetState>>`. The row's states as they change: pressed, hovered, focused, disabled.
- `open`: `double`. How far the sidebar stands open: 0 on the rail, where the row is a circle's width, 1 from `GlassTabSidebar.minimumWidth` up, and between them while a fold springs the sidebar's width.
- `openWidth`: `double`. The row's width at the narrowest sidebar with titles: content laid out at it and clipped by the row folds into the rail without reflowing, as the default row's title does.
- `style`: `GlassTabSidebarStyle`. The sidebar's style, its own over the theme's and the defaults, which a `GlassTabSidebarRow` draws the row in.

`open` goes from 0 on the rail to 1, so fade and shrink by it what the rail has no room for. The
stock row is `GlassTabSidebarRow`: return it for the rows you leave alone, or stack something over it.

### A sidebar without the scaffold

`GlassTabSidebar` is the sidebar by itself, for a shell of your own. It fills the box you give it,
and the width of the box decides how it draws: at `railWidth` it is a rail.

```dart
Row(
  children: [
    SizedBox(
      width: 260,
      child: GlassTabSidebar(
        destinations: destinations,
        selectedIndex: tab,
        onDestinationSelected: (index) => setState(() => tab = index),
        panel: GlassTabSidebarPanel.flush,
      ),
    ),
    Expanded(child: page),
  ],
)
```

Put a `GlassColumnDivider` on its edge if the user should drag it. With an `onToggle` it draws the
sidebar's button too, and hiding or folding the box is then up to you.

## Keyboard, pointer and screen reader

- **Toggle the sidebar.** Control-command-S on iOS and macOS sends a `GlassToggleSidebarIntent`. It
  hides or shows the selected tab's list column first, and the sidebar where there is none. Like the
  shortcuts below, it works while the focus is in the scaffold, where it is from the start.
- **Pick a tab by number.** `GlassSelectTabIntent` selects a tab by its id, `GlassSelectTabIntent.at`
  by its position. `GlassSelectTabIntent.numberShortcutsFor` binds command-1 to command-9, or
  control on other platforms. The scaffold doesn't bind these by itself:

```dart
GlassTabScaffold(
  shortcuts: {
    ...GlassToggleSidebarIntent.defaultShortcutsFor(defaultTargetPlatform),
    ...GlassSelectTabIntent.numberShortcutsFor(defaultTargetPlatform),
  },
  tabs: tabs,
)
```

- **Rows.** The sidebar's rows are one Tab stop. The up and down arrows, Home and End select.
- **The edge.** The sidebar's edge takes the focus, and the arrows step its width.
- **Focus.** Each tab remembers its own. If the focus is in a page when the tab changes, it moves to
  where it was in the new tab.
- **Text size.** The rows of the sidebar grow with the text size setting. The bar does not.

## Test it

`selectGlassTab` finds a tab in the bar and in the sidebar, and opens a hidden sidebar first. So one
test can cover both layouts. `GlassTestWindows` has the windows to run it in, and its `apply` gives
the test the size and the insets of one. Without it a test lays out in Flutter's 800 by 600:

```dart
for (final window in [GlassTestWindows.iPhone, GlassTestWindows.iPadFull]) {
  testWidgets('an album opens and closes on $window', (tester) async {
    window.apply(tester);
    await tester.pumpWidget(const GlassTestApp(home: Albums()));
    await tester.selectGlassTab('shared');

    await tester.tap(find.text('Winter'));
    await tester.settleMotion();
    expect(find.text('24 photos'), findsOneWidget);

    await tester.popGlassPage();
    expect(find.text('24 photos'), findsNothing);
  });
}
```

`toggleGlassSidebar` presses the sidebar's button.

## Reference

- `tabs`: `List<GlassTab>`. The tabs, two to five on a compact width.
- `controller`: `GlassTabController?`. The selected tab and the pages on each tab, or null for the scaffold's own.
- `restorationId`: `String?`. Restores the selected tab of the scaffold's own `controller` under this id, as a `CupertinoTabScaffold` restores its own, and the state each tab's root page keeps, by the tab's id, so a reorder of the tabs keeps it. Null restores nothing.
- `search`: `GlassTabBarSearch?`. The bar's search tab, or null for a bar without one; a scaffold has a search or an `action`, not both.
- `searchBuilder`: `WidgetBuilder?`. Builds the page of the search tab, shown while the search is open.
- `bottomAccessory`: `Widget?`. The content of the glass accessory above the bar (`GlassTabBar.bottomAccessory`), or null.
- `accessoryBuilder`: `GlassTabBarAccessoryBuilder?`. Customizes the chrome and surface of `bottomAccessory` above the bar, or null for the default glass capsule (`GlassTabBar.accessoryBuilder`).
- `action`: `GlassTabBarAction?`. The action of a glass circle beside the bar, and of a row of the sidebar (`GlassTabBarAction`), or null.
- `sidebarHeader`: `Widget?`. What stands above the rows of the tab sidebar, such as the app's name (`GlassTabSidebar.header`), or null.
- `sidebarTopBackground`: `Widget?`. What fills the band at the top of the tab sidebar, under its button, such as an app's area that drags its window (`GlassTabSidebar.topBackground`), or null.
- `sidebarFooter`: `Widget?`. What stands at the bottom of the tab sidebar, such as the account (`GlassTabSidebar.footer`), or null.
- `sidebarRowBuilder`: `GlassTabSidebarRowBuilder?`. Draws the rows of the tab sidebar an app's own way (`GlassTabSidebar.rowBuilder`), or null for `GlassTabSidebarRow`s.
- `sidebarStyle`: `GlassTabSidebarStyle?`. The look of the tab sidebar's rows (`GlassTabSidebar.style`), over the theme's `GlassTabSidebarStyle`.
- `minimizeBehavior`: `GlassTabBarMinimizeBehavior`, by default `GlassTabBarMinimizeBehavior.automatic`. When the bar minimizes as the content under it scrolls (`GlassTabBar.minimizeBehavior`).
- `style`: `GlassTabBarStyle?`. The bar's look, over the theme's and the bar's defaults.
- `semanticLabel`: `String?`. What accessibility reads for the bar as a whole.
- `statesController`: `WidgetStatesController?`. Where the bar writes its states, or null for its own (`GlassTabBar.statesController`).
- `focusNode`: `FocusNode?`. The bar's focus node, or null for its own (`GlassTabBar.focusNode`).
- `backgroundColor`: `Color?`. The background behind the tabs; `GlassColors.systemBackground` by default.
- `resizable`: `bool`, by default `true`. Whether a hand resizes the tab sidebar and a list tab's column by their edges: the sidebar folds into a rail of icons past its minimum and hides past the rail as the layout allows (`GlassTabController.sidebarWidth`, `GlassTabController.sidebarRail`), the column hides past its minimum where its button shows (`GlassTabController.splitOf`).
- `layout`: `GlassTabLayoutPolicy`, by default `const GlassTabLayoutPolicy.automatic()`. Decides where the tabs stand and how a list tab shows its list for the environment and the scaffold's size.
- `shortcuts`: `Map<ShortcutActivator, Intent>?`. The keys the scaffold binds while the focus is in it, or null for the platform's (`GlassToggleSidebarIntent.defaultShortcutsFor` `defaultTargetPlatform`): control-command-S to `GlassToggleSidebarIntent` on iOS and macOS, none elsewhere.

### GlassTab

- `id`: `String`. What tells the tab apart: its selection, its pages, its list, what restoration brings back and the saved layout go by it, as UIKit's `UITab.identifier`. The ids of a scaffold's tabs differ.
- `icon`: `Widget`. The tab's glyph, 24 points by default.
- `label`: `Widget`. The tab's title.
- `builder`: `WidgetBuilder`. Builds the tab's root page.
- `detailPlaceholderBuilder`: `WidgetBuilder?`. Builds what the detail column shows while nothing is pushed on the root, or null for a tab that is one stack at every width.
- `showsListButton`: `bool`, by default `true`. Whether the list column beside the pages has its button, the split view's sidebar button, which hides and shows it (`GlassSplitView.showsSidebarButton`).
- `onReselected`: `VoidCallback?`. Called when the user selects the tab already selected, from its bar or its sidebar row, as an app scrolls the tab's page to its top; null pops the tab's stack to its root page, as UIKit does.
- `pages`: `List<GlassPage<Object?>>?`. The pages above the tab's root, bottom first, which the app owns, or null for the pages the `GlassTabController` holds.
- `onDidRemovePage`: `ValueChanged<GlassPage<Object?>>?`. Called with each page of `pages` the user or the scaffold takes off, top first: a back swipe or the back button, `GlassTabStack.pop` and `GlassTabStack.popToRoot`, and a selection of the selected tab without `onReselected`. The app removes the page from its list. A change of the list by the app itself calls nothing, as with [`Navigator.onDidRemovePage`](https://api.flutter.dev/flutter/widgets/Navigator/onDidRemovePage.html).
- `selectedIcon`: `Widget?`. The glyph the tab shows inside the selection lens (UIKit `selectedImage`), or null for `icon`.
- `badge`: `Widget?`. A mark at the top trailing corner of the glyph, or over the end of a wide bar's title, usually a `GlassBadge`.
- `enabled`: `bool`, by default `true`. Whether the tab can be selected.
- `semanticLabel`: `String?`. What accessibility reads for the tab; null reads the text of its label: a [`Text`](https://api.flutter.dev/flutter/widgets/Text-class.html)'s, or an `Icon`'s semantic label.
- `atSidebarEnd`: `bool`, by default `false`. Whether a tab sidebar stands the tab's row at its end, below the others, as an account tab stands; a tab bar keeps the tabs' order.
- `prominent`: `bool`, by default `false`. Whether a tab bar draws the tab in a glass circle of its own at the trailing side instead of among the others, as UIKit's `prominentTabIdentifier` and SwiftUI's prominent tab role do: 62 points across, where a search tab's circle stands.

### GlassTabController

- `selectedTab`: `String?`. The id of the selected tab, or null for the scaffold's first enabled tab.
- `sidebarShown`: `bool?`. Whether the tab sidebar shows, as a sidebar or as `sidebarRail` has it, or null for what the layout shows by itself: the rail, the sidebar where it stands beside the content, its button alone where the sidebar would cover the content.
- `sidebarWidth`: `double?`. The width a hand gave the tab sidebar, or null for the layout's preferred width (`GlassTabLayout.sidebarWidth`).
- `sidebarRail`: `bool`. Whether the tab sidebar shows as a rail of its tabs' icons, `GlassTabLayout.railWidth` wide and beside the content in either layout, where `sidebarShown` shows it and the layout folds the sidebar (`GlassTabLayout.sidebarFolds`).
- `layoutState`: `GlassTabLayoutState`. What the user chose of the layout, to keep across launches: the sidebar's width and form, each list's width and whether it shows, and whether the sidebar shows where the scaffold's policy remembers it (`GlassTabLayoutPolicy.remembersSidebar`).

### GlassTabSidebar

- `destinations`: `List<GlassTabDestination>`. The tabs, each a row.
- `selectedIndex`: `int?`. The position of the selected tab in `destinations`, or null for none.
- `onDestinationSelected`: `ValueChanged<int>?`. Called with the position of the tab a row selects, the selected one too; null disables the rows.
- `quietSelection`: `bool`, by default `false`. Whether the selected row is a gray pill with its content in its own colors rather than a tint pill with content that reads on the tint.
- `style`: `GlassTabSidebarStyle?`. The look of the rows, over the theme's `GlassTabSidebarStyle` and the defaults; the sidebar lays its rows out by its row height and padding.
- `rowBuilder`: `GlassTabSidebarRowBuilder?`. Builds each row, the action's too, in place of a `GlassTabSidebarRow`; null for that row.
- `header`: `Widget?`. What stands above the rows, such as the app's name, or null.
- `footer`: `Widget?`. What stands at the bottom, such as the account, or null.
- `topBackground`: `Widget?`. What fills the band at the top, above the rows, under the window buttons and the sidebar's button, such as an app's area that drags its window, or null.
- `action`: `GlassTabBarAction?`. The action of a row of its own, or null.
- `onToggle`: `VoidCallback?`. Called when the sidebar's button at the top is pressed, which hides the sidebar or folds it into the rail; null leaves the button out.
- `toggleSemanticLabel`: `String?`. What accessibility reads for the sidebar's button; null reads Show Sidebar on the rail and Hide Sidebar elsewhere.
- `railWidth`: `double`, by default `GlassTabLayout.defaultRailWidth`. The width at which, and below which, the sidebar is a rail.
- `minimumWidth`: `double?`. The width from which the sidebar shows its titles, or null for the narrowest of `GlassTabLayout.defaultSidebarWidth`.
- `panel`: `GlassTabSidebarPanel?`, by default `GlassTabSidebarPanel.glass`. What the sidebar stands on, filling its box, or null for nothing: a floating panel's corners are concentric with the window's (`GlassEnvironment.windowCornerRadius`) at `GlassTabLayout.defaultSidebarMargin` from its edges, where they are known.
- `besideContent`: `bool`, by default `false`. Whether the sidebar stands beside the content, as a `GlassTabScaffold`'s does in a wide window, rather than over it: its button at the top then stands 10 points from its trailing side instead of 16.

- GlassSelectTabIntent: Selects a tab of the closest `GlassTabScaffold`, as a tap on its bar or its sidebar row does, but a selected tab stays as it is: the tab `tab`, or with `GlassSelectTabIntent.at` the tab at a position.
- GlassTab: A tab of a `GlassTabScaffold`: what its bar and sidebar show and the page it starts from.
- GlassTabController: The selected tab and the stack of pages on each tab of a `GlassTabScaffold`.
- GlassTabLayout: How a `GlassTabScaffold` lays its tabs out at one size, as a `GlassTabLayoutPolicy` resolves it.
- GlassTabLayoutPolicy: Decides how a `GlassTabScaffold` lays its tabs out for the environment and the size it is given.
- GlassTabLayoutState: What the user chose of a `GlassTabScaffold`'s layout, as `GlassTabController.layoutState` keeps it across launches.
- GlassTabPlacement: Where a `GlassTabScaffold` puts its tabs.
- GlassTabScaffold: An iOS 27 app of tabs: a tab bar over the selected tab's stack of pages, which lays itself out for the width it is given.
- GlassTabSidebar: The tab sidebar of a `GlassTabScaffold` as a block of its own, for an app that lays out its own shell: its button at the top, then a row per destination, the selected one a tint pill with its content in the color that reads on it (`GlassThemeData.primaryContrastingColor`).
- GlassTabSidebarPanel: What a `GlassTabScaffold`'s tab sidebar stands on.
- GlassTabSidebarRow: The row a `GlassTabSidebar` draws by default for `details`.
- GlassTabSidebarRowBuilder: Builds a row of a `GlassTabSidebar` from its `details`.
- GlassTabSidebarRowDetails: A row of a `GlassTabSidebar` as its `GlassTabSidebar.rowBuilder` draws it.
- GlassTabSidebarStyle: The look of a `GlassTabSidebar`'s panel and rows, like Flutter's `ButtonStyle`.
- GlassTabStack: The stack of a tab of a `GlassTabScaffold` as a page on it sees it.
