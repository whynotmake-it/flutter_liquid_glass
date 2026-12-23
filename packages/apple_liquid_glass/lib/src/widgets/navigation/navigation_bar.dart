import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/raw.dart';
import 'package:apple_liquid_glass/src/motion_laws/search_motion.dart';
import 'package:apple_liquid_glass/src/widgets/controls/search_field.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_entry.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_navigators.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_room.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome_content_scroll.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome_page_scaffold.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/navigation_bar_search.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/navigation_bar_style.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/navigation_bar_supplements.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_anchor.dart';
import 'package:apple_liquid_glass/src/widgets/presentations/menu_entries.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart' show MouseTrackerAnnotation;
import 'package:flutter/widgets.dart';

export 'package:apple_liquid_glass/motion/widgets.dart' show MotionNamespace;

part 'package:apple_liquid_glass/src/widgets/navigation/navigation_bar_title.dart';

/// An iOS 27 navigation bar: a title and glass capsules of buttons at the
/// top of a page, with an optional large title.
///
/// UIKit: `UINavigationBar` with a `UINavigationItem`. SwiftUI: the bar of
/// a `NavigationStack`. Flutter: `CupertinoNavigationBar`,
/// `CupertinoSliverNavigationBar`.
///
/// Pass a [title] or a [largeTitle], and bar items such as `GlassBarButton`
/// in [leading] and [trailing]; items side by side share a capsule. A page
/// pushed as a `GlassPageRoute` gets a back button by itself. Put the bar
/// in a [GlassPageScaffold] as its `navigationBar`, and wrap the page's
/// scroll view in a [GlassContentScroll] so the large title and the scroll
/// edge effect follow it. [searchField] stacks a [GlassSearchField] under
/// the titles.
///
/// ```dart
/// GlassPageScaffold(
///   navigationBar: GlassNavigationBar(
///     largeTitle: const Text('Inbox'),
///     trailing: [
///       GlassBarButton(
///         icon: const Icon(CupertinoIcons.square_pencil),
///         onPressed: () => debugPrint('compose'),
///       ),
///     ],
///   ),
///   child: GlassContentScroll(
///     child: ListView(children: const [Text('No mail')]),
///   ),
/// )
/// ```
///
/// The capsules are `GlassSurface`s in one `GlassGroup`. The liquid
/// renderer draws them as liquid glass in one shared layer, so capsules
/// that come close flow together; the fake renderer does the same with
/// blurred and lit glass; the flat renderer, which also draws when no
/// `GlassScope` is above, draws each as a translucent fill with a hairline
/// rim and a soft shadow. The bar puts no glass behind its titles: the
/// page's scroll edge effect separates the content there.
///
/// The bar is a row 54 points tall under the status bar: [leading] and
/// [trailing] capsules 16 points in from the sides, centered 22 points
/// below the status bar, and [title] centered on the bar when it fits
/// between them, else from the leading side, truncated. The window sets
/// the row ([heightOf], [sideInsetOf]): 20 points in from the sides in a
/// window wider than 402 points; on an iPad, regular across, the same row
/// with its capsules 10 points in, in each column of a split view; on
/// iPhone Duo a row 58 points tall of 48 point capsules 20 points in, its
/// sheets and split columns included. With a
/// [largeTitle] the bar is 52 points taller: the large title sits under
/// the row and scrolls away with the content of the page's
/// [GlassContentScroll], after which the inline title rises in, 0.45 s in
/// and 0.7 s out, from 15 points below and blurred; a jump of the content
/// switches it at once. A finger's release that leaves the large title
/// partly away springs to the nearer end.
///
/// Where the bar's items leave the title no room, it truncates, down to
/// 75 points for a title wider than that, and then goes, as iOS 27's bar
/// decides. When [trailing] has no room beside [leading] even then, the
/// trailing items go into an overflow menu: an ellipsis button at the
/// trailing end, in the last capsule beside icons or alone beside labels,
/// keeps its place first, and the items come back by their
/// `visibilityPriority`, then from the leading side, until one would not
/// fit; it and the rest are the menu's rows, in that order, each its title
/// and icon, a submenu for an item with a menu. Where [leading] has no
/// room beside the ellipsis button alone, all its items go into the same
/// menu, before the trailing ones, which go with them: room one side frees
/// is not handed to the other. The back button stays. A title with a
/// [titleMenu] keeps its room until the trailing side is the ellipsis
/// button alone, then gives it up before the leading items go; once it
/// has none left, the ellipsis shows and its menu heads the overflow menu
/// as a section of its own.
///
/// The pages of one navigator pushed as `GlassPageRoute`s share one bar,
/// as UIKit's navigation controller does: on a push, a pop and an edge
/// swipe its glass stays in place and the capsules change into the next
/// page's, each side into itself, groups growing out of a capsule of
/// their side or appearing in place with a swell, items travelling,
/// timed from the push or pop call; during a swipe the capsules the page
/// below also has lean halfway toward their places there at most. The
/// titles belong to the page and move with it. A page with a glass page
/// below gets a back button, named after that page's title, as the first
/// leading capsule; [leading] replaces it, or follows it with
/// [leadingSupplementsBackButton], and [automaticallyImplyLeading] false
/// removes it. Elsewhere, the bar draws its capsules for its page
/// alone.
///
/// The bar draws in its page's traits: light or dark, contrast and the rest
/// as a `GlassTraitsOverride` or a `MediaQuery` around the page sets them. The
/// shared bar takes those of the page a push or a pop heads to as it starts.
/// [GlassNavigationBarStyle.brightness] gives the bar an appearance of its
/// own.
///
/// Fidelity. Measured on iOS 27: the row's layout, which matches within 1 point
/// (bars passport, "Metrics"). Fitted to iPhone 16 Pro frames: the inline
/// title's timing and the capsules' change on a push and a pop (bars passport,
/// "Inline title, large title, edge effect" and "Per-segment transitions").
/// Measured on the iOS 27.2 simulator: the overflow, the title's 75 points and
/// the iPad's and the Duo's rows (bars passport, "Inline title room" and
/// "Overflow, styles, title menu, back modes"; fold passport, "Tabs of
/// navigation controllers"). The overflow counts each glyph's own width, as
/// UIKit does, so seven 22 point icons fit where seven SF Symbols of 25.67
/// points do not. NEAR, not confirmed on the iOS 27.2 simulator: the leading
/// side's overflow; a title menu's section in the overflow menu; a lone
/// trailing item going into the menu once the ellipsis shows; a title with a
/// menu counting its circle in its width, heading the menu once its room runs
/// out short of going whole, keeping its room under a large title at rest, and
/// cut at a room narrower than its circle. NEAR, not measured on the iPad or
/// the Duo: an iPad's large title and stacked search field, kept 16 points in;
/// an iPad's sheets and popovers, kept on the compact bar; the Duo's inline
/// title line, kept on its capsules' centers, its icons' spacing by their
/// glyphs, and its search tab's bar shrinking to 54 while active. Not ported:
/// UIKit's center item groups.
///
/// See also:
///
///  * [GlassPageScaffold], the page that holds it.
///  * `GlassToolbar`, the bar at the bottom.
///  * [GlassNavigationBarStyle], its look.
///  * `GlassPageRoute`, whose pages share one bar.
class const GlassNavigationBar({
  /// The capsules at the leading edge; when not empty they replace the
  /// back button (UIKit `leftBarButtonItems`).
  final List<GlassBarEntry> leading = const [],

  /// The inline title; [largeTitle] when null.
  final Widget? title,

  /// The line under the inline title, or null for none (UIKit
  /// `UINavigationItem.subtitle`): the title turns 15 points semibold over the
  /// subtitle in 12 points regular secondary label, the two lines touching and
  /// centered as one block where the title alone stands.
  ///
  /// It goes with the inline title, so under a [largeTitle] it shows once the
  /// large title has scrolled away; [largeSubtitle] is the line under the large
  /// title. Not ported: where the block does not fit centered it stands at the
  /// leading side with its lines centered on each other, where UIKit aligns
  /// them leading.
  ///
  /// Measured on the iOS 27.2 simulator (bars passport, "Static layout and the
  /// 27.x API").
  final Widget? subtitle,

  /// The menu the inline title opens, or null for none (UIKit
  /// `titleMenuProvider`, SwiftUI `toolbarTitleMenu`).
  ///
  /// A 20 point circle of secondarySystemFill, its ink 17.67 across, with a
  /// chevron down of 8.67 by 5 in the secondary label color stands 6 points
  /// after the title, the two centered as one block, and a tap on either opens
  /// a [GlassMenuAnchor] menu of these entries. Under a [largeTitle] it opens
  /// from the inline title once the large title has scrolled away. Once the bar
  /// leaves the title no room, the entries head the bar's overflow menu. Not
  /// ported: a menu from the large title at rest.
  ///
  /// Measured on the iOS 27.2 simulator (bars passport, "Title menu glyph,
  /// selected item, badge, bare item").
  final List<GlassMenuEntry>? titleMenu,

  /// A capsule in the row in place of the inline title, or null for none:
  /// a [GlassBarItem.custom] for content of the app's own, such as a
  /// portrait beside a name or a field, or a button with a label, a tap and a
  /// menu, whose press lifts the capsule.
  ///
  /// The capsule fills the room between the leading and the trailing
  /// capsules, [GlassBarMetrics.groupGap] from each, and fuses with them on
  /// liquid glass; its content is laid out as wide as the capsule stands once
  /// a change settles. As the bar narrows, the trailing buttons and then the
  /// leading ones go into the overflow menu before the capsule narrows below
  /// [GlassBarMetrics.titleItemMinWidth]. Its identity is the item's: under
  /// one key it morphs into the next page's title item, and into an island
  /// of that key in [maybeNamespaceOf]. [title] still names the page for the
  /// back button of a page above; [titleMenu] and [largeTitleInBar] do not go
  /// with it.
  ///
  /// Fidelity. This package's: UIKit's `titleView` sizes itself and draws no
  /// glass. The room it fills and the order it gives room up in are not
  /// captured.
  final GlassBarItem? titleItem,

  /// The large title under the row, or null for an inline title only.
  final Widget? largeTitle,

  /// Whether the [largeTitle] stands in the row itself, as UIKit's
  /// `largeTitleDisplayMode = .inline` draws it: 34 points bold from the
  /// leading side, past the leading items, its top 11.67 below the row's, with
  /// no large title area under the row and nothing that scrolls away; at the
  /// accessibility text sizes it grows to 38 points at most.
  ///
  /// [largeSubtitle] and [titleMenu] do not show with it. Where it stands past
  /// a back button or leading items is this package's choice, not measured.
  ///
  /// Measured on the iOS 27.2 simulator, on a root page (bars passport,
  /// "Overflow, styles, title menu, back modes").
  final bool largeTitleInBar = false,

  /// The line under the [largeTitle], or null for none (UIKit
  /// `UINavigationItem.largeSubtitle`): 11 points medium in the secondary label
  /// color, its top 38.33 below the large title's, which keeps its 34 points;
  /// the bar grows by 19.33 points more.
  ///
  /// Measured on the iOS 27.2 simulator (bars passport, "Static layout and the
  /// 27.x API").
  final Widget? largeSubtitle,

  /// The capsules at the trailing edge (UIKit `rightBarButtonItems`).
  final List<GlassBarEntry> trailing = const [],

  /// Whether the page gets a back button when [leading] is empty and a
  /// glass page lies below (UIKit `hidesBackButton` false).
  final bool automaticallyImplyLeading = true,

  /// Whether [leading] stands after the back button, in capsules of its
  /// own, rather than in its place (UIKit
  /// `leftItemsSupplementBackButton`, false by default).
  final bool leadingSupplementsBackButton = false,

  /// The back button's name for the page below, shown beside its chevron
  /// in the [GlassBackButtonDisplayMode.title] mode; without it the chevron
  /// shows alone and assistive technology reads the page below's title.
  final String? previousPageTitle,

  /// How the back button names the page below.
  final GlassBackButtonDisplayMode backButtonDisplayMode =
      GlassBackButtonDisplayMode.title,

  /// A [GlassSearchField] stacked under the titles, or null for none.
  ///
  /// UIKit: `UINavigationItem.searchController` with the stacked placement.
  /// SwiftUI: `searchable` in a `NavigationStack`. Flutter:
  /// `CupertinoSliverNavigationBar.search`.
  ///
  /// At rest the field is 44 points tall on a plain fill, 16 points from the
  /// sides and 10 above the content. Scrolling the content first folds the
  /// field away, its height shrinking with the scroll, its text gone by a fifth
  /// of the way and its fill fading out between 80 and 95 percent of it, then
  /// the large title goes. Focusing the field presents the search on one spring
  /// (damping 0.8, response 0.34): the page, the large title and the field rise
  /// until the field sits under the status bar, the field narrows for a close
  /// button that slides in 40 points from the side, and its plain fill turns to
  /// glass on a critically damped spring of response 0.32. The large title, the
  /// inline title and the bar's capsules fade in time while this happens, the
  /// capsules and the inline title where they stand; nothing is cut. The close
  /// button clears the field and ends the search; the page comes back down.
  /// A [GlassSearchField] whose controller is a [GlassSearchController] opens
  /// and closes the search as the controller asks, and the controller hears
  /// the search open and end, as a toolbar's search item does. The field a
  /// tab scaffold gives its search page beside the sidebar rests as the page
  /// opens and activates on a tap, as UIKit's sidebar search tab does: its
  /// controller says that the page shows, and closing it only ends the
  /// search.
  /// NEAR: a field folded away by a scroll presents from where it rests, and
  /// the rise is not shortened.
  ///
  /// Measured on the iOS 27.0 simulator: the field at rest and presented
  /// (search passport, "Stacked field"). Fitted to iPhone 16 Pro frames: the
  /// springs of the presentation (search passport, "Stacked lift with bar
  /// buttons"). NEAR, ours: the fold of the field under a scroll, not measured.
  final Widget? searchField,

  /// The look, over the theme's.
  final GlassNavigationBarStyle? style,

  /// Builds each button's content in place of the glyph or label the bar
  /// draws; the bar keeps the capsule, the input, the menu and what screen
  /// readers hear. Null draws the bar's own.
  ///
  /// Neither the back button nor a custom item goes through it.
  final GlassBarItemBuilder? itemBuilder,
  super.key,
}) extends StatefulWidget implements GlassScaffoldBar {
  /// Creates a navigation bar.
  this
    : assert(
        titleItem == null || (titleMenu == null && !largeTitleInBar),
        'A title item stands in place of the title menu and of a large title '
        'in the row.',
      );

  /// A style from plain values. [foregroundColor] colors the titles and the
  /// items with an action, as an app bar's does; the other item values go
  /// to [GlassBarItem.styleFrom].
  static GlassNavigationBarStyle styleFrom({
    Brightness? brightness,
    Color? backgroundColor,
    Color? foregroundColor,
    Color? disabledForegroundColor,
    Color? prominentColor,
    Color? prominentForegroundColor,
    TextStyle? titleTextStyle,
    TextStyle? largeTitleTextStyle,
    TextStyle? itemTextStyle,
    Glass? glass,
    GlassBarMetrics? metrics,
  }) => GlassNavigationBarStyle(
    brightness: brightness,
    backgroundColor: backgroundColor,
    foregroundColor: foregroundColor,
    titleTextStyle: titleTextStyle,
    largeTitleTextStyle: largeTitleTextStyle,
    itemStyle: GlassBarItem.styleFrom(
      foregroundColor: foregroundColor,
      disabledForegroundColor: disabledForegroundColor,
      prominentColor: prominentColor,
      prominentForegroundColor: prominentForegroundColor,
      textStyle: itemTextStyle,
    ),
    glass: glass,
    metrics: metrics,
  );

  /// The namespace in which the bars of the page [context] lies in give
  /// each item that stands alone in its capsule the identity of its key (a
  /// `ValueKey`'s value), or null outside a glass page route: a
  /// `GlassIsland` of the page under that id flies into the capsule when
  /// the item comes in the build the island leaves, and out of it the
  /// other way, its glass drawn by the bar while it flies to the bar.
  ///
  /// ```dart
  /// GlassIsland(
  ///   id: #compose,
  ///   namespace: GlassNavigationBar.maybeNamespaceOf(context),
  ///   child: card,
  /// )
  /// ```
  ///
  /// Once the card leaves, in the navigation bar:
  ///
  /// ```dart
  /// GlassBarItem(key: const ValueKey(#compose), icon: compose)
  /// ```
  ///
  /// Capsules move between the bar's own pages by the bar's law and never
  /// fly as identities; an item that shares its capsule with others takes
  /// no part.
  static MotionNamespace? maybeNamespaceOf(BuildContext context) =>
      GlassPageBarLink.maybeOf(context)?.host.namespace;

  /// The height of the row under the status bar in the window of [context]:
  /// 54 on an iPhone and an iPad, and 58 on iPhone Duo, whose bar has 48
  /// point capsules.
  ///
  /// Measured (bars passport, "Metrics"; fold passport, "Tabs of navigation
  /// controllers").
  static double heightOf(BuildContext context) =>
      BarRoom.navigationSizeOf(context).height;

  /// The geometry of the capsules and buttons of a navigation bar at
  /// [context]: the theme's [GlassNavigationBarStyle.metrics], else the
  /// window's, [GlassBarMetrics.navigation] and on iPhone Duo
  /// [GlassBarMetrics.tallNavigation].
  static GlassBarMetrics metricsOf(
    BuildContext context, {
    GlassNavigationBarStyle? style,
  }) =>
      style?.metrics ??
      GlassTheme.styleOf<GlassNavigationBarStyle>(context)?.metrics ??
      BarRoom.navigationSizeOf(context).metrics;

  /// The space between the sides of the box of [context] and a bar's outer
  /// items: 16 on a 402 point iPhone, 20 in a box wider than that without a
  /// safe area at both its sides, such as the 440 point iPhone Pro Max, and on
  /// iPhone Duo; 10 in an iPad's window regular across, in each of its columns.
  ///
  /// Measured (bars passport, "Metrics" and "In an iPad window").
  static double sideInsetOf(BuildContext context) =>
      BarRoom.navigationInsetOf(context);

  /// How far in from the sides of the box of [context] a navigation bar's outer
  /// items stand on its row: [sideInsetOf] from the box's sides, past a side's
  /// safe area but 24 points of it, past a tab sidebar over the box, past the
  /// window buttons whose line runs through the row, and clear of what the
  /// hardware covers beside it.
  ///
  /// An app's own control on the row stands inside it to line up with the bar's
  /// items, after the window buttons on the same gap.
  static EdgeInsets itemPaddingOf(BuildContext context) {
    final sides = BarRoom.navigationRowOf(context).sides;
    return EdgeInsets.only(left: sides.left, right: sides.right);
  }

  /// The height a large title adds under the row.
  ///
  /// Measured (bars passport, "Static layout and the 27.x API").
  static const double _largeTitleHeight = 52;

  /// The height a [largeSubtitle] adds under a large title.
  ///
  /// Measured on the iOS 27.2 simulator (bars passport, "Static layout and the
  /// 27.x API").
  static const double _largeSubtitleHeight = 71.33 - _largeTitleHeight;

  double get _large => largeTitle == null || largeTitleInBar
      ? 0
      : _largeTitleHeight + (largeSubtitle == null ? 0 : _largeSubtitleHeight);

  // The field the bar stacks at [context]: its own, else the one a
  // container gives its pages.
  Widget? _fieldOf(BuildContext context) =>
      searchField ?? GlassSearchSupplement.fieldOf(context);

  double _scrolledUnderAfter(Widget? field) =>
      _large + (field == null ? 0 : StackedSearchMetrics.addedHeight);

  /// The bar's height with an iPhone's or an iPad's row and its own
  /// [searchField]; a [GlassPageScaffold] asks [extentOf], which reads
  /// the window's row and a field the page's container gives.
  @override
  Size get preferredSize =>
      Size.fromHeight(navigationRowHeight + _scrolledUnderAfter(searchField));

  /// The window's row ([heightOf]) and what the content scrolls under first
  /// ([scrolledUnderAfterOf]).
  @override
  double extentOf(BuildContext context) =>
      heightOf(context) + scrolledUnderAfterOf(context);

  @override
  GlassBarEdge get edge => GlassBarEdge.navigation;

  /// The large title and the search field the bar scrolls away first: its
  /// [searchField], or the one a container gives the pages under it, such as
  /// a tab scaffold's search page beside its tab sidebar.
  @override
  double scrolledUnderAfterOf(BuildContext context) =>
      _scrolledUnderAfter(_fieldOf(context));

  @override
  State<GlassNavigationBar> createState() => _GlassNavigationBarState();
}

class _GlassNavigationBarState() extends State<GlassNavigationBar> {
  late final MotionClock _clock;
  late final _title = PartPresence.inlineTitle(
    shown: widget.largeTitle == null,
    clock: _clock,
  );

  late final _titleLook = MotionSelection(
    () => PartPresence.inlineTitlePose(
      _title.progressListenable.value,
      _title.traits,
    ),
    clock: _clock,
  );
  ValueListenable<MotionScroll?>? _active;
  MotionScroll? _scroll;
  MotionSelection<ScrollMetrics?>? _metrics;
  MotionSelection<double>? _scrolledBy;
  late final _offset = MotionSignal<double>(0, clock: _clock);
  MotionSelection<double>? _away;
  double? _awayDelay;
  // The field the last build stacked.
  Widget? _field;
  bool _laidOut = false;
  late final _bar = GlassBarClient(this);
  late final _fade = MotionValue<double>(
    1,
    converter: MotionConverter.opacity,
    clock: _clock,
  );
  // The toolbar's search has the bar out of the way: the row, the large
  // title and the page rise by the bar's height, the large title gone by
  // half the way and the items fading with the rise; a cancel stands the
  // bar back at once and fades the items and the inline title in.
  ValueNotifier<double>? _searching;
  ValueNotifier<double>? _pageLift;
  final _rowRise = ValueNotifier<double>(0);

  // The height of the row in the bar's window ([GlassNavigationBar.heightOf]).
  double _rowHeight = navigationRowHeight;
  late final _searchedBy = MotionSignal<double>(0, clock: _clock);
  bool _risen = false;
  late final _itemsFade = MotionValue<double>(
    1,
    converter: MotionConverter.opacity,
    clock: _clock,
  );
  late final _itemsShown = MotionSelection<double>(
    () => _fade.value * _itemsFade.value,
    clock: _clock,
  );
  late final _largeShown = MotionSelection<double>(
    () => _fade.value * (1 - 2 * _searchedBy.value).clamp(0.0, 1.0),
    clock: _clock,
  );

  @override
  void initState() {
    super.initState();
    _clock = MotionClockScope.of(context);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _bar.resolve(context);
    _rowHeight = GlassNavigationBar.heightOf(context);
    _pageLift = PageLift.maybeOf(context);
    final searching = PageLift.searchingOf(context);
    if (!identical(searching, _searching)) {
      _searching?.removeListener(_searched);
      _searching = searching?..addListener(_searched);
    }
    if (_risen) _rise();
    final active = GlassContentScroll.maybeFollowedOf(context);
    if (identical(active, _active)) return;
    _active?.removeListener(_follow);
    _active = active;
    active?.addListener(_follow);
    _follow();
  }

  @override
  void didUpdateWidget(GlassNavigationBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.largeTitle == null) != (widget.largeTitle == null)) {
      _laidOut = false;
      _scrolled();
    }
    if (_risen) _rise();
  }

  // The bar's row and the page stand as high as the toolbar's search has
  // them.
  void _rise() {
    final f = _searching?.value ?? 0;
    final travel = _rowHeight + widget._large;
    _rowRise.value = -travel * f;
    _pageLift?.value = -travel * f;
  }

  void _searched() {
    _rise();
    final f = _searching?.value ?? 0;
    final t = _clock.now;
    _searchedBy.write(t, f);
    if (f > 0) {
      _itemsFade.snap(t, 1 - f.clamp(0.0, 1.0));
    } else if (_risen) {
      _itemsFade.snap(t, 0);
      _itemsFade.retarget(
        t,
        1,
        spring: SearchMotionInternal.toolbarFadeInSpring,
        delay: SearchMotionInternal.toolbarFadeInDelay,
      );
    }
    _risen = f > 0;
  }

  @override
  void dispose() {
    _searching?.removeListener(_searched);
    if (_bar.link case final link?) {
      link.host.dropFade(link, _itemsShown);
      link.host.risenBy(link, null);
    }
    _rowRise.dispose();
    _bar.dispose(fade: _itemsShown);
    _active?.removeListener(_follow);
    _metrics?.removeRenderListener(_scrolled);
    _scrolledBy?.removeRenderListener(_moved);
    super.dispose();
  }

  static double _offsetIn(ScrollMetrics? metrics) {
    if (metrics == null || !metrics.hasContentDimensions) return 0;
    return metrics.pixels - metrics.minScrollExtent;
  }

  // The scroll view the bar follows changes during a build, so the bar
  // follows it without building: its offset feeds the bar's own.
  void _follow() {
    final next = _active?.value;
    if (identical(next, _scroll)) return;
    _metrics?.removeRenderListener(_scrolled);
    _scrolledBy?.removeRenderListener(_moved);
    _scroll = next;
    final metrics = _metrics = next?.select((s) => s.metrics);
    metrics?.addRenderListener(_scrolled);
    final scrolledBy = _scrolledBy = next?.select((s) => _offsetIn(s.metrics));
    scrolledBy?.addRenderListener(_moved);
    _moved();
    _laidOut = false;
    _scrolled();
  }

  void _moved() => _offset.write(_clock.now, _scrolledBy?.value ?? 0);

  // The large title moves with the content once a stacked search field
  // has folded away.
  MotionSelection<double> _awayAfter(double delay) {
    final away = _away;
    if (away != null && delay == _awayDelay) return away;
    _awayDelay = delay;
    return _away = MotionSelection(() {
      final o = _offset.value;
      return o < 0 ? -o : -math.max<double>(0, o - delay);
    }, clock: _clock);
  }

  void _scrolled() {
    final metrics = _scroll?.metrics;
    final laidOut = metrics != null && metrics.hasContentDimensions;
    final shown =
        widget.largeTitle == null ||
        (laidOut &&
            metrics.pixels - metrics.minScrollExtent >=
                widget._scrolledUnderAfter(_field) - 0.5);
    final appears = !_laidOut;
    _laidOut = laidOut;
    final scroll = _scroll;
    if (scroll == null) {
      _title.turn(_clock.now, shown: shown, animated: false);
      return;
    }
    // A jump of the content switches the title at once, as UIKit does.
    scroll.turn(_title, _clock.now, shown: shown, appears: appears);
  }

  Widget _largeSubtitle(Widget line, BuildContext context) {
    const role = GlassTextRole.caption2;
    final scale = GlassTextScale.of(context, role: role);
    return scale.apply(
      DefaultTextStyle(
        style: scale.resolve(
          GlassTheme.textStyleOf(context, role)
              .merge(_Metrics.largeSubtitle)
              .copyWith(color: GlassTheme.colorsOf(context).secondaryLabel),
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        child: line,
      ),
    );
  }

  Widget _inBarTitle(
    Widget title,
    GlassNavigationBarStyle look,
    Color color,
    BuildContext context,
  ) {
    final scale = GlassTextScale.of(
      context,
      max: _Metrics.inBarTitleMax / _Metrics.largeTitle.fontSize!,
    );
    return scale.apply(
      DefaultTextStyle(
        style: scale.resolve(
          _Metrics.largeTitle
              .merge(look.largeTitleTextStyle)
              .copyWith(color: color),
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        child: Semantics(header: true, child: title),
      ),
    );
  }

  Widget _titleBlock(
    Widget title,
    GlassNavigationBarStyle look,
    Color color,
    BuildContext context,
  ) {
    final subtitle = widget.subtitle;
    final block = subtitle == null
        ? _line(
            context,
            title,
            GlassTextRole.headline,
            _Metrics.title.merge(look.titleTextStyle).copyWith(color: color),
          )
        : _subtitled(title, subtitle, look, color, context);
    final menu = widget.titleMenu;
    if (menu == null) return block;
    return GlassMenuAnchor(
      menuChildren: menu,
      builder: (context, controller, _) => RawGlassButton(
        onPressed: controller.open,
        builder: (context, details) => details.label,
        child: _CutTitleMenu(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: block),
              const SizedBox(width: _TitleMenuGlyph.gap),
              const _TitleMenuGlyph(),
            ],
          ),
        ),
      ),
    );
  }

  // A line of the title in [role], which replaces the ambient text style as
  // the bar's other texts do.
  static Widget _line(
    BuildContext context,
    Widget child,
    GlassTextRole role,
    TextStyle style,
  ) {
    final scale = GlassTextScale.of(
      context,
      max: glassBarMaxTextScale,
      role: role,
    );
    return scale.apply(
      DefaultTextStyle(
        style: scale.resolve(
          GlassTheme.textStyleOf(context, role).merge(style),
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        child: child,
      ),
    );
  }

  Widget _subtitled(
    Widget title,
    Widget subtitle,
    GlassNavigationBarStyle look,
    Color color,
    BuildContext context,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _line(
          context,
          title,
          GlassTextRole.subheadline,
          _Metrics.subtitledTitle
              .merge(look.titleTextStyle)
              .copyWith(color: color),
        ),
        _line(
          context,
          subtitle,
          GlassTextRole.caption1,
          _Metrics.subtitle.copyWith(
            color: GlassTheme.colorsOf(context).secondaryLabel,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => GlassTraitsOverride(
    data: GlassTraitsOverrideData(
      brightness: GlassTheme.givenStyle(context, widget.style)?.brightness,
    ),
    child: Builder(builder: _build),
  );

  Widget _build(BuildContext context) {
    final field = _field = widget._fieldOf(context);
    final size = BarRoom.navigationSizeOf(context);
    final look = GlassTheme.resolveStyle(
      context,
      widget.style,
      GlassNavigationBarStyle(
        foregroundColor: GlassTheme.colorsOf(context).label,
        metrics: size.metrics,
      ),
    );
    final metrics = look.metrics!;
    final color = GlassDynamicColor.resolve(look.foregroundColor!, context);
    final inBar = widget.largeTitleInBar ? widget.largeTitle : null;
    final title = widget.title ?? widget.largeTitle;
    final largeTitle = inBar == null ? widget.largeTitle : null;
    final largeScale = GlassTextScale.of(context, max: 1);
    final background = look.backgroundColor;
    final link = _bar.target;
    final around = GlassBarSupplement.maybeOf(context);
    final supplement = (_bar.link?.hasPageBelow ?? false) ? null : around;
    assert(
      ![...widget.leading, ...widget.trailing].any(
        (entry) => entry is GlassBarSearchItem,
      ),
      "A navigation bar takes no search item: its search is searchField.",
    );
    if (GlassTabShown.of(context)) {
      link.host.declare(
        link,
        GlassBarDeclaration(
          beforeBack: around?.beforeBack,
          leadingSupplement: supplement?.leading,
          leading: widget.leading,
          trailing: [
            ...widget.trailing,
            if (supplement?.trailing case final item?) ...[
              if (widget.trailing.isNotEmpty) const GlassBarSpacer(),
              item,
            ],
          ],
          automaticallyImplyLeading: widget.automaticallyImplyLeading,
          leadingSupplementsBack: widget.leadingSupplementsBackButton,
          previousPageTitle: widget.previousPageTitle,
          backButtonDisplayMode: widget.backButtonDisplayMode,
          back: supplement?.back,
          title: switch (title) {
            Text(:final data?) => data,
            _ => null,
          },
          titled: title != null,
          titleItem: widget.titleItem,
          titleMenu: inBar == null ? widget.titleMenu : null,
          regularWidth:
              GlassEnvironment.of(context).horizontalSizeClass ==
              GlassSizeClass.regular,
          look: glassBarLookAt(
            context,
            look.itemStyle,
            metrics,
            glass: look.glass,
            itemBuilder: widget.itemBuilder,
          ),
        ),
        by: this,
      );
      link.host.fadedBy(link, _itemsShown);
      link.host.risenBy(link, _rowRise);
    } else {
      _bar.withdraw(fade: _itemsShown);
    }
    final standalone = _bar.standalone;
    final (top: rowTop, :sides) = BarRoom.navigationRowOf(context);
    final inset = BarRoom.navigationInsetOf(context);
    final margin = BarRoom.navigationMarginOf(context);
    final below = BarRoom.sidesOf(context, inset: margin);
    final capsuleCenter = metrics.capsuleHeight / 2;
    final row = SizedBox(
      height: _rowHeight,
      child: Stack(
        clipBehavior: Clip.none,
        fit: StackFit.expand,
        children: [
          if (standalone != null)
            // Without the top padding the Duo's status cluster no longer
            // tells the bar it is the Duo's.
            MediaQuery.removePadding(
              context: context,
              removeTop: true,
              child: NavigationBarWindow(
                size: size,
                child: GlassBarView(
                  host: standalone,
                  only: GlassBarKind.navigation,
                  sides: sides,
                ),
              ),
            ),
          if (inBar != null)
            MotionTransition(
              opacity: _itemsShown,
              child: CustomSingleChildLayout(
                delegate: _TitleLayout(
                  link.titleRoom,
                  Directionality.of(context),
                  sides: sides,
                  inset: inset,
                  capsuleCenter: capsuleCenter,
                  covered: GlassBarInset.of(context),
                  leading: true,
                ),
                child: _inBarTitle(inBar, look, color, context),
              ),
            )
          else if (title != null && widget.titleItem == null)
            MotionScope(
              motion: _title,
              child: MotionTransition(
                opacity: _itemsShown,
                child: CustomSingleChildLayout(
                  delegate: _TitleLayout(
                    link.titleRoom,
                    Directionality.of(context),
                    sides: sides,
                    inset: inset,
                    capsuleCenter: capsuleCenter,
                    covered: GlassBarInset.of(context),
                  ),
                  child: _CrampedTitleDrops(
                    link: link,
                    opensMenu: widget.titleMenu != null,
                    shown: _title.progressListenable,
                    child: MotionTransition(
                      pose: _titleLook,
                      child: _titleBlock(title, look, color, context),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
    final lift = PageLift.maybeOf(context);
    final filled = background == null
        ? null
        : GlassDynamicColor.resolve(background, context);
    Widget fill(Widget child, {double above = 0}) => CustomPaint(
      painter: filled == null ? null : _Fill(filled, above: above),
      child: child,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MotionTransition(
          translateY: _rowRise,
          // In a page, the row stands under the status bar.
          child: fill(row, above: lift == null ? 0 : rowTop),
        ),
        if (largeTitle != null || field != null)
          MotionTransition(
            translateY: lift,
            child: fill(
              Padding(
                padding: EdgeInsets.only(
                  left: below.left - margin,
                  right: below.right - margin,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (largeTitle != null)
                      SizedBox(
                        height: widget._large,
                        child: _ScrollAway(
                          shift: _awayAfter(
                            field == null
                                ? 0
                                : StackedSearchMetrics.addedHeight,
                          ),
                          opacity: _largeShown,
                          child: Padding(
                            padding: EdgeInsetsDirectional.only(
                              start: margin,
                              end: margin,
                              top: _Metrics.largeTitleTop,
                            ),
                            child: Stack(
                              children: [
                                Align(
                                  alignment: AlignmentDirectional.topStart,
                                  child: largeScale.apply(
                                    DefaultTextStyle(
                                      style: largeScale.resolve(
                                        _Metrics.largeTitle
                                            .merge(look.largeTitleTextStyle)
                                            .copyWith(color: color),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      child: Semantics(
                                        header: true,
                                        child: largeTitle,
                                      ),
                                    ),
                                  ),
                                ),
                                if (widget.largeSubtitle case final line?)
                                  PositionedDirectional(
                                    top: _Metrics.largeSubtitleTop,
                                    start: 0,
                                    end: 0,
                                    child: _largeSubtitle(line, context),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    if (field != null)
                      StackedSearch(
                        field: field,
                        supplied: widget.searchField == null,
                        offset: _offset,
                        travel: _rowHeight + widget._large,
                        lift: lift,
                        fade: _fade,
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// The bar's background: [color] over its box and [above] it.
class const _Fill(final Color color, {required final double above})
    extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) => canvas.drawRect(
    Rect.fromLTRB(0, -above, size.width, size.height),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_Fill oldDelegate) =>
      oldDelegate.color != color || oldDelegate.above != above;
}

abstract final class _Metrics() {
  /// The space between the top of the large title area and its text.
  static const double largeTitleTop = 3.67;

  // A large title in the bar (UIKit `.inline`, bars passport recheck): its
  // top below the row's top, and its size at the accessibility sizes.
  static const double inBarTitleTop = 11.67;
  static const double inBarTitleMax = 38;

  /// The inline title: UIKit's headline, 17 points semibold, in the line
  /// box UIKit's bar labels lay out in.
  static const title = TextStyle(height: 1.2);

  /// The inline title over a subtitle: a subheadline, 15 points, in
  /// semibold, and the subtitle a caption, 12 points regular (bars passport,
  /// 27.2).
  static const subtitledTitle = TextStyle(
    fontWeight: FontWeight.w600,
    height: 18.33 / 15,
  );
  static const subtitle = TextStyle(height: 14.67 / 12);

  /// The large subtitle: a small caption, 11 points, in medium, 13.33 tall,
  /// its top 38.33 below the large title's (bars passport, iOS 27.2
  /// simulator).
  static const largeSubtitle = TextStyle(
    fontWeight: FontWeight.w500,
    height: 13.33 / 11,
  );
  static const double largeSubtitleTop = 38.33;

  /// The large title: 34 points bold, a font of its own, not the large
  /// title text style, which is regular (typography passport).
  static const largeTitle = TextStyle(
    fontSize: 34,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );
}

/// Lays the inline title out as UIKit does: on the bar's center, on the
