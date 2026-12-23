import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion/widgets.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/surfaces/container_slot.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/bar_room.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/chrome_page_scaffold.dart';
import 'package:apple_liquid_glass/src/widgets/navigation/tab_bar.dart';
import 'package:flutter/widgets.dart';

/// A [GlassTabBar] floating over the bottom of [child], which gets the room
/// the bar takes as its bottom padding.
///
/// UIKit: the tab bar of a `UITabBarController`. SwiftUI: the bar of a
/// `TabView`.
///
/// It is a `GlassTabScaffold` without the tabs' pages, for an app that
/// keeps them itself, with a navigation stack per tab or a rail on a wide
/// window, and switches them on the bar's `onDestinationSelected`.
///
/// ```dart
/// GlassFloatingTabBar(
///   tabBar: GlassTabBar(
///     destinations: destinations,
///     selectedIndex: tab,
///     onDestinationSelected: (index) => setState(() => tab = index),
///   ),
///   child: IndexedStack(index: tab, children: pages),
/// )
/// ```
///
/// The bar stands 21 points from the sides and the bottom, as wide as it
/// lays itself out and at the middle; a wide bar ([GlassTabBar.metricsOf])
/// 20 points above the bottom and at least 38 from the sides. A bar with a
/// search tab lays itself out over the whole of [child], whose bottom its
/// field rises from. The
/// media query padding of [child] grows at the bottom to clear the bar and
/// its bottom accessory, so content scrolls clear of the bar, and a
/// `GlassPageScaffold` or a `GlassContentScroll` under it sees the floating
/// bar at its bottom edge: the scroll edge under the bar and the bar's
/// minimizing follow the onstage content scroll. It draws nothing of its
/// own. The bar fades away in place while a page under it with
/// [GlassPageScaffold.hidesTabBar] shows, taking no touches, or turns into
/// the glass of that page where the page has a `GlassContainer` in the bar's
/// place ([GlassTabBar.maybeSlotOf]), and back as the page goes. That page is
/// laid out without the bar's room from its first frame, and the pages
/// under it keep it, as UIKit lays out a view controller that
/// `hidesBottomBarWhenPushed`.
///
/// [GlassFloatingTabBar.custom] floats an app's own bar the same way: it
/// stands where a tab bar would, the content clears its height, and it fades
/// for a [GlassPageScaffold.hidesTabBar] page, or turns as a tab bar does
/// where its glass is a `GlassContainer` in [GlassTabBar.maybeSlotOf]'s
/// place. The bar minimizes itself from
/// the scroll view the content follows,
/// `GlassContentScroll.maybeFollowedOf`, and expands on the status bar's
/// taps, `GlassContentScroll.maybeStatusBarTapsOf`, as [GlassTabBar] does.
///
/// Fidelity. Measured on iOS 27: the bar's 21 point inset, and on the iOS 27.2
/// simulator in landscape the wide bar's 20 above the bottom (tab bar passport,
/// "Geometry and look" and "Landscape on the iPhone"). Measured: the wide bar's
/// 38 at the sides (tab bar passport, "Geometry and look"). This package's: a
/// bar that turns into a page's glass, where UIKit's only fades or slides
/// away; it turns as the islands of one container do.
///
/// See also:
///
///  * `GlassTabScaffold`, which also keeps the tabs' pages.
///  * [GlassTabBar], the bar it floats.
class const GlassFloatingTabBar._({
  /// The bar: a [GlassTabBar], or an app's own.
  required final Widget bar,

  /// What the bar floats over: the selected tab's page.
  required final Widget child,

  /// How tall an app's own bar is, or null for a [GlassTabBar], whose
  /// metrics and bottom accessory give its height.
  final double? height,

  /// Where an app's own bar stands, or null for the metrics a [GlassTabBar]
  /// would take here ([GlassTabBar.metricsOf]).
  final GlassTabBarMetrics? metrics,

  /// The color of the pages under the bar, which the scroll edge under it fades
  /// into; [GlassColors.systemBackground] by default.
  ///
  /// It is not painted.
  final Color? backgroundColor,
  super.key,
}) extends StatefulWidget {
  /// Floats [tabBar] over [child].
  const GlassFloatingTabBar({
    required GlassTabBar tabBar,
    required Widget child,
    Color? backgroundColor,
    Key? key,
  }) : this._(
         bar: tabBar,
         child: child,
         backgroundColor: backgroundColor,
         key: key,
       );

  /// Floats an app's own [bar], [height] points tall, over [child], where
  /// [metrics] stand a tab bar.
  const GlassFloatingTabBar.custom({
    required Widget bar,
    required double height,
    required Widget child,
    GlassTabBarMetrics? metrics,
    Color? backgroundColor,
    Key? key,
  }) : this._(
         bar: bar,
         height: height,
         metrics: metrics,
         child: child,
         backgroundColor: backgroundColor,
         key: key,
       );

  @override
  State<GlassFloatingTabBar> createState() => _GlassFloatingTabBarState();
}

class _GlassFloatingTabBarState() extends State<GlassFloatingTabBar> {
  late final _hiding = GlassTabBarHiding(
    clock: MotionClockScope.of(context),
    floats: true,
    navigator: Navigator.maybeOf(context),
  );
  late final _takesTouches = MotionSelection(
    () => _hiding.shown.target == 1,
    clock: MotionClockScope.of(context),
  );

  @override
  Widget build(BuildContext context) {
    final bar = widget.bar;
    final tabBar = switch (bar) {
      final GlassTabBar bar when widget.height == null => bar,
      _ => null,
    };
    final metrics =
        widget.metrics ?? GlassTabBar.metricsOf(context, style: tabBar?.style);
    final inset = BarRoom.bottomOf(context, inset: metrics.bottomInset);
    final media = MediaQuery.of(context);
    final group =
        widget.height ??
        GlassTabBar.groupHeight(
          metrics,
          accessory: tabBar?.bottomAccessory != null,
        );
    final bottom = BarRoom.clearOf(
      context,
      inset: metrics.bottomInset,
      height: group,
    );
    final sides = BarRoom.sidesOf(context, inset: metrics.sideInset);
    Widget hiding(Widget bar) => MotionTransition(
      opacity: _hiding.turns.opacity,
      child: MotionVisibility(
        visible: _takesTouches,
        maintainPaint: true,
        child: TabBarPlace(turns: _hiding.turns, child: bar),
      ),
    );
    return ChromeHost(
      edges: ChromeEdges(
        top: null,
        topExtent: media.padding.top,
        scrolledUnderAfter: 0,
        bottom: GlassBarEdge.floating,
        bottomExtent: bottom,
        background: GlassDynamicColor.resolve(
          widget.backgroundColor ?? GlassColors.systemBackground,
          context,
        ),
      ),
      tabBar: _hiding,
      tabBarClearance: math.max(0, bottom - media.padding.bottom),
      child: Stack(
        fit: StackFit.expand,
        children: [
          MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(bottom: bottom),
            ),
            child: widget.child,
          ),
          Positioned.fill(child: SlotStage(turns: _hiding.turns)),
          if (tabBar?.trailing is GlassTabBarSearch)
            Positioned.fill(
              left: sides.left - metrics.sideInset,
              right: sides.right - metrics.sideInset,
              child: hiding(bar),
            )
          else
            Positioned(
              left: sides.left,
              right: sides.right,
              bottom: inset,
              child: Align(
                alignment: Alignment.bottomCenter,
                heightFactor: 1,
                child: hiding(bar),
              ),
            ),
        ],
      ),
    );
  }
}
