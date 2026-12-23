import 'dart:math' as math;

import 'package:apple_liquid_glass/motion.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/surfaces/container_slot.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome_content_scroll.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome_safe_area_bar.dart';
import 'package:apple_liquid_glass/surfaces.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show HitTestResult;
import 'package:flutter/widgets.dart';

/// How a [GlassContentScroll] separates its content where it passes under
/// a bar.
///
/// UIKit: `UIScrollEdgeEffect.Style`. SwiftUI: `ScrollEdgeEffectStyle`.
enum GlassScrollEdgeEffect() {
  /// What UIKit picks for the bar at the edge: hard under a navigation
  /// bar, none under a floating toolbar or tab bar, soft under any other
  /// bar or the status bar.
  automatic,

  /// A light blur over a band reaching [ScrollEdgeBand.softReach] past the
  /// bar, fading into the background along it.
  soft,

  /// The thin film of a navigation bar: a blur with raised saturation over
  /// the bar's own band and a hairline at its edge.
  hard,

  /// None.
  hidden,
}

/// The edge effects of the top and bottom edges of a [GlassContentScroll].
///
/// SwiftUI: `scrollEdgeEffectStyle(_:for:)`.
///
/// See also:
///
///  * [GlassContentScroll], which takes them.
///  * [GlassScrollEdgeEffect], the effect of one edge.
@immutable
final class const GlassScrollEdgeEffects({
  /// The effect at the top edge.
  final GlassScrollEdgeEffect top = GlassScrollEdgeEffect.automatic,

  /// The effect at the bottom edge.
  final GlassScrollEdgeEffect bottom = GlassScrollEdgeEffect.automatic,
}) {
  /// Creates the effects of both edges.
  this;

  @override
  bool operator ==(Object other) =>
      other is GlassScrollEdgeEffects &&
      other.top == top &&
      other.bottom == bottom;

  @override
  int get hashCode => Object.hash(top, bottom);

  @override
  String toString() => 'GlassScrollEdgeEffects($top, $bottom)';
}

/// How a page's scroll edge meets a bar, which picks the edge effect a
/// [GlassContentScroll] draws there when its effect is
/// [GlassScrollEdgeEffect.automatic].
///
/// See also:
///
///  * [GlassScaffoldBar.edge], the edge a bar asks for.
enum GlassBarEdge() {
  /// A navigation bar: a hard edge under it.
  navigation,

  /// A bar floating over the content, as a toolbar or a tab bar: no edge,
  /// the content runs on under the bar's glass to the page's edge.
  floating,

  /// Any other bar: a soft edge under it.
  plain,
}

/// A bar a `GlassPageScaffold` places in its navigation bar or toolbar slot,
/// pads its page by and gives an edge effect.
///
/// `GlassNavigationBar` and `GlassToolbar` are scaffold bars; an app's own
/// bar implements it to take part as they do. A bar that is only a
/// [PreferredSizeWidget] is a [GlassBarEdge.plain] bar its
/// [PreferredSizeWidget.preferredSize] tall.
///
/// [PreferredSizeWidget.preferredSize] stays the bar's size where Flutter's
/// own slots read it, with what the page around it cannot tell (the window's
/// row, a field a container gives the bar) left out.
abstract interface class GlassScaffoldBar() implements PreferredSizeWidget {
  /// How far the bar reaches into the page at [context], from where the page
  /// places it: a top bar from the top of its row, under the status bar; a
  /// [GlassBarEdge.floating] bottom bar from the page's bottom edge; any
  /// other bottom bar from the top of the system's bottom inset.
  ///
  /// The page pads its content by it, and by at least the system's inset.
  double extentOf(BuildContext context);

  /// How the page's scroll edge meets the bar.
  GlassBarEdge get edge;

  /// How far the content of a top bar's page at [context] scrolls before it
  /// passes under the bar: what the bar scrolls away first, such as a large
  /// title, and 0 for a bar that scrolls nothing away.
  double scrolledUnderAfterOf(BuildContext context);
}

/// What a page's chrome tells the scroll views and bars under it.
@internal
@immutable
final class const ChromeEdges({
  /// The bar at the top, or null for none.
  required final GlassBarEdge? top,

  /// The distance from the page's top to the top bar's far edge.
  required final double topExtent,

  /// How far the content scrolls before it passes under the top bar.
  required final double scrolledUnderAfter,

  /// The bar at the bottom, or null for none.
  required final GlassBarEdge? bottom,

  /// The distance from the page's bottom to the bottom bar's far edge.
  required final double bottomExtent,

  /// The page's background, resolved.
  required final Color background,

  /// How much of [topExtent] the system's own bar takes (the status bar
  /// above a navigation bar), or null when all of it is the system's.
  final double? topSystemExtent,
}) {
  /// Describes the edges of a page.
  this;

  /// These edges with a bar [height] tall added at [edge] past the page's
  /// bars, as a [GlassSafeAreaBar] adds it: the extent grows by it, and
  /// the edge takes a plain bar's effect ([GlassBarEdge.plain]) unless a
  /// navigation bar's is there.
  ChromeEdges adding(AxisDirection edge, double height) {
    GlassBarEdge withBar(GlassBarEdge? bar) => bar == GlassBarEdge.navigation
        ? GlassBarEdge.navigation
        : GlassBarEdge.plain;
    final top = edge == AxisDirection.up;
    return ChromeEdges(
      top: top ? withBar(this.top) : this.top,
      topExtent: top ? topExtent + height : topExtent,
      topSystemExtent: topSystemExtent,
      scrolledUnderAfter: scrolledUnderAfter,
      bottom: top ? bottom : withBar(bottom),
      bottomExtent: top ? bottomExtent : bottomExtent + height,
      background: background,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ChromeEdges &&
      other.top == top &&
      other.topExtent == topExtent &&
      other.topSystemExtent == topSystemExtent &&
      other.scrolledUnderAfter == scrolledUnderAfter &&
      other.bottom == bottom &&
      other.bottomExtent == bottomExtent &&
      other.background == background;

  @override
  int get hashCode => Object.hash(
    top,
    topExtent,
    topSystemExtent,
    scrolledUnderAfter,
    bottom,
    bottomExtent,
    background,
  );
}

/// The floating tab bar a page hides: it slides away while any page asks.
@internal
final class GlassTabBarHiding({
  required MotionClock clock,

  /// Whether a bar floats there, whose place a page may take; a sidebar has
  /// none to give.
  required final bool floats,

  /// The navigator the bar stands in, or null without one: a route of it over
  /// a page beside the bar is over the bar too, and does not bring it back.
  final NavigatorState? navigator,
}) {
  /// Creates the hiding of a bar that shows, on [clock].
  this : shown = MotionValue<double>(1, clock: clock);

  /// How far the bar shows, from 0 hidden to 1.
  final MotionValue<double> shown;

  /// The place of the bar, which the bar and the pages that hide it take in
  /// turns.
  late final SlotTurns turns = SlotTurns(clock: shown.clock, shown: shown);

  /// The place of the bar for the containers of pages, or null where no bar
  /// floats.
  GlassContainerSlot? get slot => floats ? turns.ofPages : null;

  final _askers = <Object>{};
  final _pages = <VoidCallback>[];

  /// Adds a page with the bar, which hears with [pageCame] of each one that
  /// comes after it, until [leave].
  void enter(VoidCallback pageCame) {
    for (final came in List.of(_pages)) {
      came();
    }
    _pages.add(pageCame);
  }

  /// Takes out the page that [enter] added with [pageCame].
  void leave(VoidCallback pageCame) => _pages.remove(pageCame);

  /// Hides the bar while [asker] asks with [hidden] true, or another asker
  /// does.
  void ask(Object asker, {required bool hidden}) {
    final changed = hidden ? _askers.add(asker) : _askers.remove(asker);
    if (!changed) return;
    TabBarHidingMotion.hide(shown, hidden: _askers.isNotEmpty);
    turns.showOwn(shown: _askers.isEmpty);
  }
}

/// The place of a floating tab bar, over the bar that stands in it.
@internal
class const TabBarPlace({
  /// The turns the bar and the pages that hide it take there.
  required final SlotTurns turns,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// Stands [child], a floating tab bar, in the place of [turns].
  this;

  /// The turns of the place the bar at [context] stands in, or null for a bar
  /// that floats over no page.
  static SlotTurns? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<TabBarPlace>()?.turns;

  @override
  bool updateShouldNotify(TabBarPlace oldWidget) =>
      !identical(turns, oldWidget.turns);
}

/// The scroll view the bars of a chrome follow, the latest onstage
/// [GlassContentScroll] to claim it, and what a tap on the status bar does
/// to it.
@internal
final class FollowedScroll() extends ValueNotifier<MotionScroll?> {
  /// Creates a follower of no scroll view.
  this : super(null);

  VoidCallback? _toTop;

  /// Follows [scroll], which [toTop] sends to its top on a tap on the status
  /// bar.
  void follow(MotionScroll scroll, VoidCallback toTop) {
    _toTop = toTop;
    value = scroll;
  }

  /// Follows nothing, if it follows [scroll].
  void release(MotionScroll scroll) {
    if (!identical(value, scroll)) return;
    _toTop = null;
    value = null;
  }

  /// Sends the followed scroll view to its top.
  void scrollToTop() => _toTop?.call();
}

/// The taps on the status bar under a chrome root, the chrome with no chrome
/// around it: the root observes the binding once for every chrome under it.
///
/// A page registers its status-bar band, and a content scroll outside any
/// page its own box. On a tap, each band in front sends the scroll view its
/// page follows, or the content scroll itself, to its top; the listeners
/// hear the tap first, in its frame, before any scroll moves, and only when
/// one does.
@internal
final class ChromeTaps() extends ChangeNotifier with WidgetsBindingObserver {
  /// Creates the taps of a root.
  this;

  final _bands = <GlobalKey, FollowedScroll>{};

  /// Registers the band whose box [band] keys, for the scroll view
  /// [followed] follows.
  void addBand(GlobalKey band, FollowedScroll followed) =>
      _bands[band] = followed;

  /// Takes back what [addBand] registered.
  void removeBand(GlobalKey band, FollowedScroll followed) {
    if (identical(_bands[band], followed)) _bands.remove(band);
  }

  @override
  void handleStatusBarTap() {
    final front = [
      for (final MapEntry(key: band, value: followed) in _bands.entries)
        if (followed.value != null && _foreground(band)) followed,
    ];
    if (front.isEmpty) return;
    notifyListeners();
    for (final followed in front) {
      followed.scrollToTop();
    }
  }

  // Only a page in front takes the tap: its band is what a touch at the top
  // of the screen hits, above a navigation row that shares the status row.
  static bool _foreground(GlobalKey band) {
    final context = band.currentContext;
    final box = context?.findRenderObject();
    if (context == null || box is! RenderBox || !box.attached || !box.hasSize) {
      return false;
    }
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(
      result,
      box.localToGlobal(
        box.size.topCenter(Offset(0, math.min(1, box.size.height / 2))),
      ),
      View.of(context).viewId,
    );
    return result.path.any((entry) => identical(entry.target, box));
  }
}

/// Builds the [GlassChrome] of a page, a floating tab bar or a tab
/// scaffold: it keeps the scroll view the chrome's bars follow, registers
/// a page's status-bar band with its root, and as a root observes the status
/// bar's taps for every chrome under it.
@internal
class const ChromeHost({
  /// The chrome's edges.
  required final ChromeEdges edges,
  required final Widget child,

  /// The floating tab bar of this chrome, or null for none.
  final GlassTabBarHiding? tabBar,

  /// The room a floating tab bar takes at the bottom of the padding below
  /// the chrome: what the bar adds over the padding around it, or what a page
  /// leaves of it after it gives it back; null to keep the chrome around
  /// this one's.
  final double? tabBarClearance,

  /// The box a touch on the status bar hits while the chrome's page is in
  /// front, or null for a chrome that is no page.
  final GlobalKey? band,
  super.key,
}) extends StatefulWidget {
  /// Creates the host of a chrome.
  this;

  @override
  State<ChromeHost> createState() => _ChromeHostState();
}

class _ChromeHostState() extends State<ChromeHost> {
  final _followed = FollowedScroll();
  GlassChrome? _outer;
  ChromeTaps? _own;
  ChromeTaps? _taps;
  GlobalKey? _band;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _outer = GlassChrome.maybeOf(context);
    _place();
  }

  @override
  void didUpdateWidget(ChromeHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.band != widget.band) _place();
  }

  // A root keeps taps of its own; a chrome under one registers with its
  // root's.
  void _place() {
    final root = _outer == null;
    final taps = root ? (_own ??= ChromeTaps()) : _outer!.taps;
    final band = widget.band;
    if (identical(taps, _taps) && identical(band, _band)) return;
    if (_band case final old?) _taps?.removeBand(old, _followed);
    if (!identical(taps, _taps)) {
      if (identical(_taps, _own)) {
        _drop();
      } else if (root) {
        WidgetsBinding.instance.addObserver(taps);
      }
    }
    _taps = taps;
    _band = band;
    if (band != null) taps.addBand(band, _followed);
  }

  void _drop() {
    if (_own case final own?) {
      WidgetsBinding.instance.removeObserver(own);
      own.dispose();
      _own = null;
    }
  }

  @override
  void dispose() {
    if (_band case final band?) _taps?.removeBand(band, _followed);
    _drop();
    _followed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GlassChrome(
    edges: widget.edges,
    active: _followed,
    taps: _taps!,
    band: widget.band,
    outer: _outer,
    tabBar: widget.tabBar,
    tabBarClearance: widget.tabBarClearance,
    child: widget.child,
  );
}

/// The chrome of a page: its edges, and the scroll view its bars follow,
/// the latest onstage [GlassContentScroll] to claim it.
@internal
class const GlassChrome({
  /// The page's edges.
  required final ChromeEdges edges,

  /// The scroll view the bars follow.
  required final FollowedScroll active,

  /// The taps on the status bar under this chrome's root.
  required final ChromeTaps taps,

  /// The page's status-bar band, or null for a chrome that is no page.
  required final GlobalKey? band,

  /// The chrome around this one, such as a tab scaffold's around a page:
  /// its bars follow the same scroll view.
  required final GlassChrome? outer,
  required super.child,

  /// The floating tab bar this chrome is under, or null for none.
  final GlassTabBarHiding? tabBar,

  /// The room a floating tab bar takes at the bottom of the padding below
  /// the chrome, or null to keep the chrome around this one's.
  final double? tabBarClearance,
  super.key,
}) extends InheritedWidget {
  /// Creates the chrome scope.
  this;

  GlassChrome? get _tabBarChrome {
    for (GlassChrome? at = this; at != null; at = at.outer) {
      if (at.tabBar != null) return at;
    }
    return null;
  }

  /// The floating tab bar of this chrome or of one around it.
  GlassTabBarHiding? get nearestTabBar => _tabBarChrome?.tabBar;

  /// The room a floating tab bar takes at the bottom of the padding below
  /// this chrome, or 0 for none: a page that hid the bar leaves the pages in
  /// it none to give back.
  double get nearestTabBarClearance {
    for (GlassChrome? at = this; at != null; at = at.outer) {
      if (at.tabBarClearance case final clearance?) return clearance;
    }
    return 0;
  }

  /// This chrome with [edges] in place of its own, over [child].
  GlassChrome withEdges(ChromeEdges edges, {required Widget child}) =>
      GlassChrome(
        edges: edges,
        active: active,
        taps: taps,
        band: band,
        outer: outer,
        tabBar: tabBar,
        tabBarClearance: tabBarClearance,
        child: child,
      );

  /// The nearest chrome, or null outside a page.
  static GlassChrome? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GlassChrome>();

  @override
  bool updateShouldNotify(GlassChrome oldWidget) =>
      edges != oldWidget.edges ||
      active != oldWidget.active ||
      taps != oldWidget.taps ||
      outer != oldWidget.outer ||
      tabBar != oldWidget.tabBar ||
      tabBarClearance != oldWidget.tabBarClearance;
}
