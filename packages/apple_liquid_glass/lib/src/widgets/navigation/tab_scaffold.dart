import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/motion/input.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/foundation/direction.dart';
import 'package:apple_liquid_glass/src/foundation/environment.dart';
import 'package:apple_liquid_glass/src/surfaces/ground.dart';
import 'package:apple_liquid_glass/src/widgets/controls/badge.dart';
import 'package:apple_liquid_glass/src/widgets/controls/button.dart';
import 'package:apple_liquid_glass/src/widgets/controls/search_field.dart';
import 'package:apple_liquid_glass/src/widgets/controls/search_glyphs.dart';
import 'package:apple_liquid_glass/src/widgets/controls/state_colors.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_navigators.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_room.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome_page_scaffold.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/column_divider.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/floating_tab_bar.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/navigation_bar.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/navigation_bar_supplements.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/page_route.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/pane.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/sidebar_glyph.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/split_view.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/tab_bar.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/tab_layout.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

part 'package:apple_liquid_glass/src/widgets/navigation/tab_scaffold.style.g.dart';
part 'package:apple_liquid_glass/src/widgets/navigation/tab_scaffold_keys.dart';
part 'package:apple_liquid_glass/src/widgets/navigation/tab_scaffold_regular.dart';
part 'package:apple_liquid_glass/src/widgets/navigation/tab_scaffold_side.dart';
part 'package:apple_liquid_glass/src/widgets/navigation/tab_scaffold_stack.dart';
part 'package:apple_liquid_glass/src/widgets/navigation/tab_sidebar.dart';
part 'package:apple_liquid_glass/src/widgets/navigation/tab_sidebar_row.dart';

/// An iOS 27 app of tabs: a tab bar over the selected tab's stack of
/// pages, which lays itself out for the width it is given.
///
/// UIKit: `UITabBarController` whose tabs are navigation controllers, with
/// a split view controller for a tab that is a list and its detail.
/// SwiftUI: `TabView` of `NavigationStack`s and `NavigationSplitView`s.
/// Flutter: `CupertinoTabScaffold` with a `CupertinoTabView` per tab.
///
/// ```dart
/// GlassTabScaffold(
///   tabs: [
///     GlassTab(
///       id: 'home',
///       icon: const Icon(CupertinoIcons.house),
///       label: const Text('Home'),
///       builder: (context) => const HomePage(),
///     ),
///     GlassTab(
///       id: 'inbox',
///       icon: const Icon(CupertinoIcons.tray),
///       label: const Text('Inbox'),
///       builder: (context) => const InboxList(),
///       detailPlaceholderBuilder: (context) => const NoMessageSelected(),
///     ),
///   ],
/// )
/// ```
///
/// Each tab is a stack: [GlassTab.builder] builds its root page, and a page
/// opens the next with `GlassTabStack.of(context).push(GlassPage(...))`.
/// Pages are [GlassPage]s, so they slide in or zoom out of a source, share
/// their navigation bar and go back with a swipe from the leading edge. The
/// stacks live in a [GlassTabController], or in the app's own list where a
/// tab is given [GlassTab.pages], above any layout: a page keeps its state
/// when the width changes and the scaffold shows it differently.
///
/// The [layout] policy decides how the tabs stand for the environment and
/// the size ([GlassTabLayoutPolicy.automatic], UIKit's, by default). With
/// the tabs at the bottom ([GlassTabPlacement.bottom]), as on a phone and
/// in a window compact across, they are a tab bar floating over the bottom,
/// as a [GlassFloatingTabBar] floats it: 21 points from the screen's sides
/// and bottom, or the wide bar 20 above the bottom where the window is
/// regular across or short ([GlassTabBar.metricsOf]), with the media query
/// padding of the pages grown to clear it.
/// Where the layout stands a list beside its pages ([GlassTabLayout.list]),
/// a tab with a [GlassTab.detailPlaceholderBuilder] shows its root page as a
/// column beside the page pushed on it, as a [GlassSplitView] lays out its
/// columns; a page pushed from the root takes the place of the one beside
/// it, and a page pushed from that page goes on top of it in the detail
/// column. Elsewhere every tab is one stack of pages. The root's column has
/// a navigator of its own, so a route pushed with `Navigator.of(context)`
/// from it stays in the column, and the split view's sidebar button hides
/// and shows it ([GlassTab.showsListButton]). With [resizable] a hand drags
/// the column's edge within the layout's [GlassTabLayout.listWidth], and
/// past its minimum hides it where the button shows. The column's width
/// and whether it shows stay across a change of layout and a change of tab
/// ([GlassTabController.splitOf]).
///
/// [GlassTab.builder] builds a tab the first time it is selected; a tab
/// left keeps its state, offstage, with its tickers muted, and remembers
/// what had the focus in it, the focus going to the tab shown as
/// `CupertinoTabScaffold` moves it. Selecting the selected tab again calls its
/// [GlassTab.onReselected], or without one takes its pages off, down to the
/// root, as UIKit's tab bar controller does. A scaffold pushed as a
/// page gives the first page of each tab a back button to the page under
/// it. While the search of
/// [search] is open, [searchBuilder]'s page shows instead of the
/// selected tab, kept the same way once built. Every page below reads the
/// search with [GlassSearchController.of], as SwiftUI's `isSearching` and
/// `dismissSearch`.
///
/// The scaffold draws no glass of its own: it fills the background with
/// [backgroundColor] on every renderer. The bar draws as [GlassTabBar]
/// says, as glass on the liquid and fake renderers and flat on the flat
/// renderer and with no `GlassScope` above.
///
/// With the tabs in a sidebar ([GlassTabPlacement.sidebar]), as on an iPad,
/// they are a tab sidebar, 280 points wide by default
/// ([GlassTabLayout.sidebarWidth]), or its button alone where the sidebar
/// hides: the button shows the sidebar, the sidebar's hides it. Where the
/// layout stands the sidebar beside the content
/// ([GlassTabLayout.sidebarBeside]) it shows by itself, and the content
/// gets its width as its leading safe area, a list tab's column running
/// under it, the sidebar's width wider; elsewhere it covers the content,
/// dimmed, until a tap on the content or its button hides it. The button
/// alone stands where the first item of the content's navigation bar would
/// stand, the content's bars starting past it as they start past the window
/// buttons, and keeps the content's safe area; a page that hides the tab
/// bar leaves the button in place. [GlassTabController.sidebarShown] keeps
/// what the buttons chose.
///
/// The sidebar stands on the layout's [GlassTabLayout.sidebarPanel]:
/// UIKit's glass to the window's edges by default; part of the window, an
/// opaque fill with a hairline on the content's side that the button's
/// glass fades into as it grows ([GlassTabSidebarPanel.flush]); or glass
/// [GlassTabLayout.sidebarMargin] from the window's edges, the content
/// beside it past the margin ([GlassTabSidebarPanel.floating]). A sidebar
/// over the content floats on every panel but UIKit's.
/// [GlassTabSidebarStyle.backgroundColor] fills a flush panel and tints a
/// glass one apart from the button.
///
/// With [resizable], a hand drags the sidebar's edge within the layout's
/// [GlassTabLayout.sidebarWidth], the content keeping its
/// [GlassTabLayout.minimumContentWidth] beside it and following the edge.
/// 50 points past the minimum the sidebar folds into a rail of its tabs'
/// icons [GlassTabLayout.railWidth] wide, which stands beside the content
/// in either layout, and 50 points past the rail the rail hides, the bar at
/// the top, or the button alone, coming back; the same drag brings them
/// back, the sidebar at the
/// width it had. A layout that does not fold the sidebar or hide it
/// ([GlassTabLayout.sidebarFolds], [GlassTabLayout.sidebarHides]) leaves
/// that form out, and the sidebar's button then folds it into the rail and
/// back. The arrow keys on the edge step it the same way, and a double tap
/// on it brings back the sidebar at its preferred width.
/// [GlassTabController.sidebarWidth] and [GlassTabController.sidebarRail]
/// keep what the hand chose; the bar's button shows the form chosen last,
/// and [GlassTabController.layoutState] keeps it all across launches. The
/// sidebar stops short of a hinge, or a fold half open, that splits the
/// window from top to bottom.
///
/// The search tab is a tab of the bar and a row of the
/// sidebar, and its page's navigation bar holds the field; the bottom
/// accessory floats in its own glass at the bottom of
/// the content; the action is a circle beside the bar and a row of the
/// sidebar after the tabs, or before them with
/// [GlassTabBarAction.atSidebarStart], its [GlassTabBarAction.semanticLabel]
/// for a title; beside the sidebar's button alone the bar and the action's
/// circle are gone, the search tab and the action reached through the
/// sidebar. [sidebarHeader] stands above the sidebar's rows and
/// [sidebarFooter] at its bottom, under the tabs with
/// [GlassTab.atSidebarEnd], [sidebarTopBackground] fills the band above
/// them, [sidebarStyle] sets the rows' look and [sidebarRowBuilder] draws
/// them an app's own way. The sidebar is a [GlassTabSidebar] and its edge
/// a [GlassColumnDivider], which a shell of an app's own can use.
///
/// While the focus is in the scaffold, [GlassToggleSidebarIntent],
/// control-command-S by default ([shortcuts]), shows and hides the list
/// column of the selected tab where its button shows, else the tab sidebar
/// where the layout lets it hide or fold, as its buttons do; a
/// [GlassSelectTabIntent] selects a tab.
///
/// Fidelity. Measured on iOS 27: the bar's 21 point inset (tab bar passport,
/// "Geometry and look"). Measured on the iOS 27.2 simulator: the sidebar on the
/// 11 inch iPad Pro, which a 1210 point wide landscape puts beside the content;
/// the automatic policy stands it beside from 1024 points wide in landscape
/// (tab sidebar passport, "Landscape"; iPad window passport, "Tab sidebar in a
/// window"). Fitted to iOS 27.2 simulator frames: the glass's morph between the
/// button and the sidebar, on the springs UIKit's bar at the top morphs on (tab
/// sidebar passport, "A split view in each tab"). NEAR: the content's safe area
/// takes the sidebar's width at once, where UIKit moves the content beside it
/// with the sidebar; the search page's bar stacks its field under the titles,
/// where UIKit puts a search button at the bar's end. Not ported: UIKit's bar
/// of the tabs at the top, left out as it takes the content's first row; where
/// UIKit puts one (834 and 1032 point wide portraits) this scaffold keeps the
/// bottom bar, laid out wide. An iPhone Duo keeps the bottom bar too, where
/// UIKit stands its bars along the trailing edge (fold passport). The sidebar
/// has no Edit mode, groups, swipes or menus. Not measured: the dimming, how
/// the button's and the sidebar's content fade as the glass morphs, the press
/// of a row, whether UIKit's tab sidebar resizes, and what UIKit draws where
/// its sidebar's glass meets the window's edges. The sidebar's edge, its rail
/// and their numbers, the flush and floating panels, their margin and the
/// sidebar's button alone are this package's own.
///
/// See also:
///
///  * [GlassTabBar], the bar at the bottom.
///  * [GlassFloatingTabBar], a floating bar over pages an app keeps.
///  * [GlassTabSidebar], the sidebar as a block of its own.
///  * [GlassSplitView], two columns without tabs.
class const GlassTabScaffold({
  /// The tabs, two to five on a compact width.
  required final List<GlassTab> tabs,

  /// The selected tab and the pages on each tab, or null for the
  /// scaffold's own.
  final GlassTabController? controller,

  /// Restores the selected tab of the scaffold's own [controller] under this
  /// id, as a `CupertinoTabScaffold` restores its own, and the state each
  /// tab's root page keeps, by the tab's id, so a reorder of the tabs keeps
  /// it. Null restores nothing.
  ///
  /// The pages pushed on a tab do not come back by themselves: an app that
  /// restores them keeps their list and gives it as [GlassTab.pages].
  ///
  /// A scaffold given a controller is restored by its owner, from the
  /// controller's `selectedTab` and `layoutState`.
  final String? restorationId,

  /// The bar's search tab, or null for a bar without one; a scaffold has a
  /// search or an [action], not both.
  ///
  /// Its field is the search field of the bar's search tab and of the page's
  /// search: the scaffold shows it in one place at a time, in the bar's
  /// search tab where the bar stands at the bottom, else above the search
  /// page.
  final GlassTabBarSearch? search,

  /// Builds the page of the search tab, shown while the search is open.
  ///
  /// The bar at the bottom holds the search field; under the bar at the top the
  /// page's [GlassNavigationBar] stacks one on [search]'s controller when it
  /// has none of its own.
  final WidgetBuilder? searchBuilder,

  /// The content of the glass accessory above the bar
  /// ([GlassTabBar.bottomAccessory]), or null.
  final Widget? bottomAccessory,

  /// Customizes the chrome and surface of [bottomAccessory] above the bar,
  /// or null for the default glass capsule ([GlassTabBar.accessoryBuilder]).
  final GlassTabBarAccessoryBuilder? accessoryBuilder,

  /// The action of a glass circle beside the bar, and of a row of the
  /// sidebar ([GlassTabBarAction]), or null.
  final GlassTabBarAction? action,

  /// What stands above the rows of the tab sidebar, such as the app's
  /// name ([GlassTabSidebar.header]), or null.
  final Widget? sidebarHeader,

  /// What fills the band at the top of the tab sidebar, under its button,
  /// such as an app's area that drags its window
  /// ([GlassTabSidebar.topBackground]), or null.
  final Widget? sidebarTopBackground,

  /// What stands at the bottom of the tab sidebar, such as the account
  /// ([GlassTabSidebar.footer]), or null.
  final Widget? sidebarFooter,

  /// Draws the rows of the tab sidebar an app's own way
  /// ([GlassTabSidebar.rowBuilder]), or null for [GlassTabSidebarRow]s.
  final GlassTabSidebarRowBuilder? sidebarRowBuilder,

  /// The look of the tab sidebar's rows ([GlassTabSidebar.style]), over the
  /// theme's [GlassTabSidebarStyle].
  final GlassTabSidebarStyle? sidebarStyle,

  /// When the bar minimizes as the content under it scrolls
  /// ([GlassTabBar.minimizeBehavior]).
  final GlassTabBarMinimizeBehavior minimizeBehavior =
      GlassTabBarMinimizeBehavior.automatic,

  /// The bar's look, over the theme's and the bar's defaults.
  final GlassTabBarStyle? style,

  /// What accessibility reads for the bar as a whole.
  final String? semanticLabel,

  /// Where the bar writes its states, or null for its own
  /// ([GlassTabBar.statesController]).
  final WidgetStatesController? statesController,

  /// The bar's focus node, or null for its own ([GlassTabBar.focusNode]).
  ///
  /// The scaffold takes no autofocus for its bar: the page of the tab shown
  /// takes the focus as its route comes in. An app gives the bar the focus
  /// through this node.
  final FocusNode? focusNode,

  /// The background behind the tabs; [GlassColors.systemBackground] by
  /// default.
  final Color? backgroundColor,

  /// Whether a hand resizes the tab sidebar and a list tab's column by
  /// their edges: the sidebar folds into a rail of icons past its minimum
  /// and hides past the rail as the layout allows
  /// ([GlassTabController.sidebarWidth], [GlassTabController.sidebarRail]),
  /// the column hides past its minimum where its button shows
  /// ([GlassTabController.splitOf]).
  final bool resizable = true,

  /// Decides where the tabs stand and how a list tab shows its list for
  /// the environment and the scaffold's size.
  final GlassTabLayoutPolicy layout = const GlassTabLayoutPolicy.automatic(),

  /// The keys the scaffold binds while the focus is in it, or null for the
  /// platform's ([GlassToggleSidebarIntent.defaultShortcutsFor]
  /// `defaultTargetPlatform`): control-command-S to
  /// [GlassToggleSidebarIntent] on iOS and macOS, none elsewhere.
  ///
  /// A desktop app adds [GlassSelectTabIntent.numberShortcutsFor]; an empty map
  /// binds none.
  final Map<ShortcutActivator, Intent>? shortcuts,
  super.key,
}) extends StatefulWidget {
  /// Creates an app of [tabs].
  this
    : assert(
        search == null || action == null,
        'A tab scaffold has a search or an action, not both.',
      );

  /// The layout the nearest [GlassTabScaffold] chose for its size, as its
  /// [layout] resolved it, or null outside a scaffold: where the tabs stand
  /// and how a list tab shows its list, for a page that lays itself out
  /// by the same answer.
  static GlassTabLayout? maybeLayoutOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_LayoutScope>()?.layout;

  @override
  State<GlassTabScaffold> createState() => _GlassTabScaffoldState();
}

class const _LayoutScope({
  required final GlassTabLayout layout,
  required super.child,
}) extends InheritedWidget {
  @override
  bool updateShouldNotify(_LayoutScope oldWidget) => layout != oldWidget.layout;
}

// What the scaffold's own chrome on a regular width (its glass and the
// sidebar button) draws with when the app sets nothing: the tab bar's
// unselected glyph color and no tint.
const _barDefaults = GlassTabBarStyle(
  foregroundColor: WidgetStatePropertyAll(TabBarLook.unselected),
);

class _GlassTabScaffoldState()
    extends State<GlassTabScaffold>
    with RestorationMixin<GlassTabScaffold> {
  GlassTabController? _own;
  final _restoredTab = RestorableStringN(null);
  bool _restoresTab = false;

  @override
  String? get restorationId => widget.restorationId;

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    if (widget.controller != null) return;
    registerForRestoration(_restoredTab, 'selectedTab');
    _restoresTab = true;
    if (_restoredTab.value case final tab?
        when tab != _controller.selectedTab) {
      _controller.selectedTab = tab;
    }
  }

  // What a tab holds goes by its id.
  late List<String> _ids;
  final _built = <String>{};
  final _focus = <String, _TabFocus>{};
  final _roots = <String, GlobalKey>{};
  final _stacks = <String, GlobalKey<NavigatorState>>{};
  // How deep the page of each route stood while the route was on its stack,
  // for a route on its way out, which keeps its stack until it is gone,
  // whatever page a new route shows.
  final _placed = Expando<int>();
  // The keyed pages a navigator shows for a keyless page the controller
  // holds, one for each time the page stands in its stack, so that each page
  // pushed is a route of its own, as each push is.
  final _identified = Expando<List<GlassPage<Object?>>>();
  final _content = GlobalKey(debugLabel: 'GlassTabScaffold tabs');
  bool? _beside;
  final _searchFocus = _TabFocus('GlassTabScaffold search');
  bool _searchBuilt = false;
  bool _searching = false;
  (int, bool)? _shown;
  VoidCallback? _toggle;
  late final _toggleAction = CallbackAction<GlassToggleSidebarIntent>(
    onInvoke: (_) {
      _toggle?.call();
      return null;
    },
  );
  late final _selectAction = _SelectTab(this);

  GlassTabController get _controller =>
      widget.controller ??
      (_own ??= GlassTabController(initialTab: widget.tabs.firstOrNull?.id));

  @override
  void initState() {
    super.initState();
    _ids = _identitiesOf(widget.tabs);
    _controller
      ..addListener(_changed)
      .._remembersSidebar = widget.layout.remembersSidebar
      .._appOwned = _appOwnedOf(widget.tabs);
    widget.search?.controller.addListener(_searchChanged);
    _searching = widget.search?.controller.isOpen ?? false;
  }

  @override
  void didUpdateWidget(GlassTabScaffold oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldController = oldWidget.controller ?? _own;
    if (!identical(oldController, _controller)) {
      oldController?.removeListener(_changed);
      _controller.addListener(_changed);
    }
    if (widget.controller != null && _own != null) {
      _own!.dispose();
      _own = null;
    }
    final old = oldWidget.search?.controller;
    final search = widget.search?.controller;
    if (!identical(old, search)) {
      old?.removeListener(_searchChanged);
      search?.addListener(_searchChanged);
      _searching = search?.isOpen ?? false;
    }
    _controller
      .._remembersSidebar = widget.layout.remembersSidebar
      .._appOwned = _appOwnedOf(widget.tabs);
    final ids = _identitiesOf(widget.tabs);
    if (!listEquals(ids, _ids)) _retab(ids);
  }

  // Lets go of what the tabs that went held, here and in the controller.
  void _retab(List<String> ids) {
    final live = ids.toSet();
    _controller._drop(_ids.where((id) => !live.contains(id)));
    _ids = ids;
    void forget<T>(Map<String, T> held) =>
        held.removeWhere((id, _) => !live.contains(id));
    _built.removeWhere((id) => !live.contains(id));
    forget(_roots);
    forget(_stacks);
    final gone = [
      for (final id in _focus.keys.where((id) => !live.contains(id)).toList())
        _focus.remove(id)!,
    ];
    if (gone.isNotEmpty) {
      // After the frame: the scopes of the tabs that went are held by their
      // focus scopes until these unmount in it.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        for (final node in gone) {
          node.dispose();
        }
      });
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _own?.dispose();
    _restoredTab.dispose();
    widget.search?.controller.removeListener(_searchChanged);
    _searchFocus.dispose();
    for (final node in _focus.values) {
      node.dispose();
    }
    super.dispose();
  }

  void _changed() {
    if (widget.controller == null && _restoresTab) {
      _restoredTab.value = _controller.selectedTab;
    }
    setState(() {});
  }

  void _leave() => Navigator.maybeOf(context)?.maybePop();

  void _searchChanged() {
    final open = widget.search?.controller.isOpen ?? false;
    if (open != _searching) setState(() => _searching = open);
  }

  // Selects the tab at [index] as a tap on it does, or reselects it where it
  // is the controller's, or shown for a controller that selects none.
  void _select(int index) {
    final tab = widget.tabs[index];
    final controller = _controller;
    final selected = controller.selectedTab ?? widget.tabs[_selectedIndex()].id;
    if (tab.id != selected) {
      controller.selectedTab = tab.id;
    } else if (tab.onReselected case final reselect?) {
      reselect();
    } else {
      _popTo(tab.id, 0);
    }
  }

  GlassTab? _tabOf(String id) {
    for (final tab in widget.tabs) {
      if (tab.id == id) return tab;
    }
    return null;
  }

  // The pages above the root of the tab [id]: its app's, or the
  // controller's.
  List<GlassPage<Object?>> _pagesOf(String id) =>
      _tabOf(id)?.pages ?? _controller.pagesOf(id);

  void _pushAbove(String id, int depth, GlassPage<Object?> page) {
    assert(
      _tabOf(id)?.pages == null,
      "GlassTabStack.push on the tab '$id', whose app owns its pages: add "
      'the page to the GlassTab.pages of that tab instead.',
    );
    _controller._pushAbove(id, depth, page);
  }

  // Keeps the pages of the tab [id] up to [depth], the root being 0: the
  // controller drops the rest, or the app hears of each, top first.
  void _popTo(String id, int depth) {
    final tab = _tabOf(id);
    if (tab?.pages case final pages?) {
      for (var i = pages.length - 1; i >= depth; i--) {
        tab!.onDidRemovePage!(pages[i]);
      }
      return;
    }
    final pages = _controller.pagesOf(id);
    if (pages.length > depth) {
      _controller.setPages(id, pages.sublist(0, depth));
    }
  }

  // The pages the navigators of [tab] show above its root: its app's as
  // they are, or the controller's, each keyless one under a key of its own.
  List<GlassPage<Object?>> _navigatorPages(GlassTab tab) {
    if (tab.pages case final pages?) {
      assert(
        pages.toSet().length == pages.length,
        "The pages of the tab '${tab.id}' hold one page twice: give each "
        'place in the stack a page of its own.',
      );
      return pages;
    }
    final repeats = Map<GlassPage<Object?>, int>.identity();
    GlassPage<Object?> identified(GlassPage<Object?> page) {
      final repeat = repeats[page] = (repeats[page] ?? -1) + 1;
      final made = _identified[page] ??= [];
      while (made.length <= repeat) {
        made.add(page.keyed(_PageIdentity(page, made.length)));
      }
      return made[repeat];
    }

    return [
      for (final page in _controller.pagesOf(tab.id))
        if (page.key == null) identified(page) else page,
    ];
  }

  // Gives [tab]'s stack to the child of a page it shows, or showed while its
  // route is on its way out; other pages pass as they are.
  Widget _wrapPage(
    BuildContext context,
    GlassTab tab,
    List<GlassPage<Object?>> shown,
    GlassPage<Object?> page,
    Widget child,
  ) {
    final route = ModalRoute.of(context);
    if (route == null) return child;
    final at = route.isActive ? shown.indexOf(page) : -1;
    final depth = at < 0 ? _placed[route] : _placed[route] = at + 1;
    if (depth == null) return child;
    return _GlassTabStackScope(
      stack: GlassTabStack._(this, tab.id, depth),
      child: child,
    );
  }

  // Shows the tab [id], closing the search over it, without the reselect of
  // a tap on the tab selected.
  void _show(String id) {
    final search = widget.search?.controller;
    if (search?.isOpen ?? false) search!.closeView();
    _controller.selectedTab = id;
  }

  // The tab [intent] names, or null where the scaffold has none.
  GlassTab? _tabFor(GlassSelectTabIntent intent) {
    final tabs = widget.tabs;
    if (intent.position case final at?) {
      return at >= 0 && at < tabs.length ? tabs[at] : null;
    }
    for (final tab in tabs) {
      if (tab.id == intent.tab) return tab;
    }
    return null;
  }

  // The position of the tab shown: the controller's, else the first that
  // can be selected; -1 without tabs.
  int _selectedIndex() {
    final tabs = widget.tabs;
    final selected = _controller.selectedTab;
    final at = tabs.indexWhere((tab) => tab.id == selected);
    if (at >= 0 || tabs.isEmpty) return at;
    return math.max(tabs.indexWhere((tab) => tab.enabled), 0);
  }

  // Moves the focus left in a tab or the search no longer shown to the tab
  // shown, as CupertinoTabScaffold does, so the keys reach the tab on
  // screen. The search keeps the focus its field takes.
  void _focusShown() {
    final shown = _shown;
    final focus = FocusManager.instance.primaryFocus;
    if (!mounted || shown == null || shown.$2 || focus == null) return;
    if (shown.$1 < 0) return;
    final tab = _focusOf(_ids[shown.$1]);
    for (final node in [..._focus.values, _searchFocus]) {
      if (identical(node, tab)) continue;
      if (identical(focus, node) || focus.ancestors.contains(node)) {
        tab.take();
        return;
      }
    }
  }

  _TabFocus _focusOf(String id) =>
      _focus[id] ??= _TabFocus('GlassTabScaffold tab $id');

  T _keyOf<T extends GlobalKey>(
    Map<String, T> keys,
    String id,
    T Function() make,
  ) => keys[id] ??= make();

  // Whether the list of the tab at [index] shows beside its pages in
  // [layout] until a hand or code shows or hides it: always without its
  // button.
  bool _listByDefault(int index, GlassTabLayout layout) => glassSplitShown(
    layout.list,
    showsPrimary: null,
    showsSidebarButton: widget.tabs[index].showsListButton,
  ).$2;

  // Whether the tab at [index] stands its list beside its pages in
  // [layout] rather than in one stack.
  bool _split(int index, GlassTabLayout layout) =>
      layout.list != GlassSplitViewMode.stacked &&
      widget.tabs[index].detailPlaceholderBuilder != null;

  // What the sidebar button of the list column of the tab at [index] does
  // in [layout], or null where the tab shows no column with a button.
  VoidCallback? _listToggle(int index, GlassTabLayout layout) {
    if (!_split(index, layout) || !widget.tabs[index].showsListButton) {
      return null;
    }
    final split = _controller.splitOf(_ids[index]);
    return () => split.isShowing(GlassSplitViewColumn.primary)
        ? split.hide(GlassSplitViewColumn.primary)
        : split.show(GlassSplitViewColumn.primary);
  }

  // [child] with the intents the scaffold handles: [toggle] for
  // [GlassToggleSidebarIntent] where something can toggle, and the tabs.
  Widget _keys({required VoidCallback? toggle, required Widget child}) {
    _toggle = toggle;
    return InputCommands(
      shortcuts:
          widget.shortcuts ??
          GlassToggleSidebarIntent.defaultShortcutsFor(defaultTargetPlatform),
      actions: {
        if (toggle != null) GlassToggleSidebarIntent: _toggleAction,
        GlassSelectTabIntent: _selectAction,
      },
      child: child,
    );
  }

  Widget _tab(
    int index, {
    required GlassTabLayout layout,
    required double inset,
    required bool live,
  }) {
    final tab = widget.tabs[index];
    final id = _ids[index];
    final controller = _controller;
    final entries = _navigatorPages(tab);
    final root = GlassMovableSubtree(
      key: _keyOf(_roots, id, () => GlobalKey(debugLabel: 'tab $id')),
      child: _GlassTabStackScope(
        stack: GlassTabStack._(this, id, 0),
        child: Builder(builder: tab.builder),
      ),
    );
    void removed(Page<Object?> page) {
      if (tab.onDidRemovePage case final heard?) {
        heard(page as GlassPage<Object?>);
      } else if (entries.indexOf(page as GlassPage<Object?>) case final at
          when at >= 0) {
        _popTo(id, at);
      }
    }

    Widget wrapped(Widget child) => GlassPageWrap(
      wrap: (context, page, child) =>
          _wrapPage(context, tab, entries, page, child),
      child: child,
    );

    final placeholder = tab.detailPlaceholderBuilder;
    if (placeholder == null) {
      final stack = _keyOf(
        _stacks,
        id,
        () => GlobalKey<NavigatorState>(debugLabel: 'tab $id stack'),
      );
      final child = GlassNestedPop(
        navigator: stack,
        child: wrapped(
          Navigator(
            key: stack,
            restorationScopeId: 'tab:$id',
            pages: [
              GlassPage<void>(
                key: _rootKey,
                restorationId: 'root',
                child: root,
              ),
              ...entries,
            ],
            onDidRemovePage: removed,
          ),
        ),
      );
      return _TabInset(
        settled: inset,
        live: live,
        child: _Beside(inset: inset, child: child),
      );
    }
    return _TabInset(
      settled: inset,
      live: live,
      child: wrapped(
        GlassSplitView(
          controller: controller.splitOf(id),
          mode: layout.list,
          primaryWidth: layout.listWidth,
          leadingInset: inset,
          resizable: widget.resizable,
          shortcuts: const {},
          showsSidebarButton: tab.showsListButton,
          restorationScopeId: 'tab:$id',
          primary: root,
          secondary: GlassPageScaffold(
            navigationBar: const GlassNavigationBar(),
            child: Builder(builder: placeholder),
          ),
          secondaryPages: entries,
          onDidRemoveSecondaryPage: removed,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.tabs.length;
    final selected = _selectedIndex();
    final searchBuilder = widget.searchBuilder;
    final searching = _searching && searchBuilder != null;
    if (selected >= 0 && !searching) _built.add(_ids[selected]);
    if (searching) _searchBuilt = true;
    final shown = (selected, searching);
    if (shown != _shown) {
      final first = _shown == null;
      _shown = shown;
      if (!first) {
        // After the frame: a tab built in this frame attaches its focus
        // scope in it, and where the focus lies draws nothing.
        WidgetsBinding.instance.addPostFrameCallback((_) => _focusShown());
      }
    }
    final background = GlassDynamicColor.resolve(
      widget.backgroundColor ?? GlassColors.systemBackground,
      context,
    );
    assert(
      widget.search?.field is! GlassSearchField ||
          identical(
            (widget.search!.field! as GlassSearchField).controller,
            widget.search!.controller,
          ),
      "A tab scaffold's GlassSearchField takes its search's controller.",
    );
    final bar = GlassTabBar(
      destinations: widget.tabs,
      selectedIndex: selected < 0 ? 0 : selected,
      onDestinationSelected: _select,
      style: widget.style,
      statesController: widget.statesController,
      focusNode: widget.focusNode,
      semanticLabel: widget.semanticLabel,
      minimizeBehavior: widget.minimizeBehavior,
      bottomAccessory: widget.bottomAccessory,
      accessoryBuilder: widget.accessoryBuilder,
      trailing: widget.search ?? widget.action,
    );
    final outer = GlassBarSupplement.maybeOf(context);
    final pushed = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
    Widget tabs({
      required GlassTabLayout layout,
      required double inset,
      required bool pageSearch,
    }) => GlassBarSupplement(
      leading: outer?.leading,
      trailing: outer?.trailing,
      beforeBack: outer?.beforeBack,
      back: pushed ? _leave : outer?.back,
      child: KeyedSubtree(
        key: _content,
        child: UnmanagedRestorationScope(
          bucket: bucket,
          child: Stack(
            fit: StackFit.expand,
            children: [
              for (var i = 0; i < count; i++)
                if (_built.contains(_ids[i]))
                  Offstage(
                    key: _TabKey(_ids[i]),
                    offstage: searching || i != selected,
                    child: TickerMode(
                      enabled: !searching && i == selected,
                      child: GlassTabShown(
                        shown: !searching && i == selected,
                        child: FocusScope(
                          node: _focusOf(_ids[i]),
                          child: _tab(
                            i,
                            layout: layout,
                            inset: inset,
                            live: !searching && i == selected,
                          ),
                        ),
                      ),
                    ),
                  ),
              if (_searchBuilt && searchBuilder != null)
                Offstage(
                  key: const ValueKey('search'),
                  offstage: !searching,
                  child: TickerMode(
                    enabled: searching,
                    child: GlassTabShown(
                      shown: searching,
                      child: FocusScope(
                        node: _searchFocus,
                        child: _TabInset(
                          settled: inset,
                          live: searching,
                          child: _Beside(
                            inset: inset,
                            child: GlassSearchSupplement(
                              field: switch (widget.search) {
                                final search? when pageSearch =>
                                  search.field ??
                                      GlassSearchField(
                                        controller: search.controller,
                                      ),
                                _ => null,
                              },
                              child: Builder(builder: searchBuilder),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    final scaffold = GlassGround(
      color: background,
      child: RepaintBoundary(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final size = constraints.biggest;
            final layout = widget.layout.resolve(
              GlassEnvironment.of(context),
              size,
            );
            final list = searching || selected < 0
                ? null
                : _listToggle(selected, layout);
            return _LayoutScope(
              layout: layout,
              child: layout.placement == GlassTabPlacement.bottom
                  ? _keys(
                      toggle: list,
                      child: GlassFloatingTabBar(
                        tabBar: bar,
                        backgroundColor: background,
                        child: tabs(
                          layout: layout,
                          inset: 0,
                          pageSearch: false,
                        ),
                      ),
                    )
                  : _regular(
                      size: size,
                      layout: layout,
                      selected: selected,
                      searching: searching,
                      background: background,
                      listToggle: list,
                      tabs: tabs,
                    ),
            );
          },
        ),
      ),
    );
    return GlassSearchScope(
      controller: widget.search?.controller,
      child: scaffold,
    );
  }

  Widget _regular({
    required Size size,
    required GlassTabLayout layout,
    required int selected,
    required bool searching,
    required Color background,
    required VoidCallback? listToggle,
    required Widget Function({
      required GlassTabLayout layout,
      required double inset,
      required bool pageSearch,
    })
    tabs,
  }) {
    final controller = _controller;
    final beside = layout.sidebarBeside;
    if (_beside != null &&
        _beside != beside &&
        !widget.layout.remembersSidebar) {
      controller._forgetSidebar();
    }
    _beside = beside;
    final rail = layout.sidebarFolds && controller.sidebarRail;
    final shown =
        !layout.sidebarHides || (controller.sidebarShown ?? (beside || rail));
    final panel = layout.sidebarPanel;
    final margin =
        panel == GlassTabSidebarPanel.floating ||
            (panel == GlassTabSidebarPanel.flush && !beside)
        ? layout.sidebarMargin
        : 0.0;
    final range = layout.sidebarWidth;
    final band = GlassInsets.verticalBandOf(context);
    final widest = math.max(
      range.minimum,
      math.min(
        range.maximum,
        size.width - layout.minimumContentWidth - 2 * margin,
      ),
    );
    final maxWidth = band == null
        ? widest
        : math.min(
            widest,
            (Directionality.of(context) == TextDirection.ltr
                    ? band.left
                    : size.width - band.right) -
                2 * margin,
          );
    final minWidth = math.min(range.minimum, maxWidth);
    final width = (controller.sidebarWidth ?? range.preferredIn(size.width))
        .clamp(
          minWidth,
          maxWidth,
        );
    final content = tabs(
      layout: layout,
      inset: !shown
          ? 0
          : rail
          ? layout.railWidth + 2 * margin
          : beside
          ? width + 2 * margin
          : 0,
      pageSearch: true,
    );
    final search = widget.search?.controller;
    final count = widget.tabs.length;
    final quiet =
        !searching &&
        selected >= 0 &&
        _split(selected, layout) &&
        (controller.splitOf(_ids[selected]).showsPrimary ??
            _listByDefault(selected, layout));
    final strings = GlassLocalizations.of(context);
    final sideToggle = layout.sidebarHides
        ? (
            onPressed: () => controller.sidebarShown = false,
            semanticLabel: strings.hideSidebarLabel,
          )
        : layout.sidebarFolds
        ? (
            onPressed: () => controller._showSidebar(rail: !rail),
            semanticLabel: rail
                ? strings.showSidebarLabel
                : strings.hideSidebarLabel,
          )
        : null;
    return _keys(
      toggle:
          listToggle ??
          (shown
              ? sideToggle?.onPressed
              : () => controller.sidebarShown = true),
      child: _RegularChrome(
        size: size,
        items: [
          ...widget.tabs,
          if (search != null)
            GlassTabDestination(
              icon: const GlassSearchIcon(),
              label: Text(GlassLocalizations.of(context).searchLabel),
            ),
        ],
        selected: searching ? count : (selected < 0 ? null : selected),
        onSelected: (index) {
          if (index == count) {
            search?.openView();
          } else if (search?.isOpen ?? false) {
            _show(widget.tabs[index].id);
          } else {
            _select(index);
          }
        },
        beside: beside,
        sidebarShown: shown,
        onSidebar: (value) => controller.sidebarShown = value,
        rail: rail,
        onRail: (value) => controller._showSidebar(rail: value),
        toggle: sideToggle,
        sidebarWidth: width,
        minSidebarWidth: minWidth,
        maxSidebarWidth: maxWidth,
        railWidth: layout.railWidth,
        hides: layout.sidebarHides,
        folds: layout.sidebarFolds,
        onSidebarWidth: (value) => controller.sidebarWidth = value,
        onSidebarReset: controller._resetSidebar,
        resizable: widget.resizable,
        margin: margin,
        opaque: panel == GlassTabSidebarPanel.flush && beside,
        quiet: quiet,
        look: GlassTheme.resolveStyle(context, widget.style, _barDefaults),
        semanticLabel: widget.semanticLabel,
        accessory: widget.bottomAccessory,
        action: widget.action,
        header: widget.sidebarHeader,
        footer: widget.sidebarFooter,
        topBackground: widget.sidebarTopBackground,
        rowBuilder: widget.sidebarRowBuilder,
        sidebarStyle: widget.sidebarStyle,
        background: background,
        child: content,
      ),
    );
  }
}

// The key of a tab's place among the tabs, which no key of the app's tabs
// equals.
class const _TabKey(super.value) extends ValueKey<String>;

List<String> _identitiesOf(List<GlassTab> tabs) {
  final ids = [for (final tab in tabs) tab.id];
  assert(
    ids.toSet().length == ids.length,
    'the ids of the tabs of a GlassTabScaffold differ',
  );
  return ids;
}

Set<String> _appOwnedOf(List<GlassTab> tabs) => {
  for (final tab in tabs)
    if (tab.pages != null) tab.id,
};

// The key of a tab's root page in its navigator.
const _rootKey = ValueKey<Object>(#glassTabRoot);

// The key of a keyless page the controller holds, the [repeat]th time it
// stands in its stack (a const page pushed twice is one object), which makes
// it a route of its own.
@immutable
class const _PageIdentity(
  final GlassPage<Object?> page,
  final int repeat,
) extends LocalKey {
  @override
  bool operator ==(Object other) =>
      other is _PageIdentity &&
      identical(other.page, page) &&
      other.repeat == repeat;

  @override
  int get hashCode => Object.hash(identityHashCode(page), repeat);
}
