import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart';
import 'package:apple_liquid_glass/motion_laws.dart';
import 'package:apple_liquid_glass/src/foundation/direction.dart';
import 'package:apple_liquid_glass/src/foundation/environment.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// How far in from its sides something covers the box the bars under it
/// stand in, such as a tab sidebar over a column's leading side or a
/// hinge's band at the side where a split's columns meet: their rows start
/// past it, and a bar's title centers on the rest, as UIKit's bars beside a
/// tab sidebar (iOS 27.2) and in a split on the iPhone Duo half open (fold
/// passport) do.
@internal
class const GlassBarInset({
  required super.child,

  /// The covered part of the leading side.
  final double leading = 0,

  /// The covered part of the trailing side.
  final double trailing = 0,
  super.key,
}) extends InheritedWidget {
  /// Starts the bars of [child] [leading] points in from the leading side
  /// and ends them [trailing] points in from the trailing side.
  this;

  /// The covered parts of the left and right sides around [context], 0 for
  /// none.
  static BarSides of(BuildContext context) {
    final inset = context.dependOnInheritedWidgetOfExactType<GlassBarInset>();
    if (inset == null) return (left: 0, right: 0);
    return context.isRightToLeft
        ? (left: inset.trailing, right: inset.leading)
        : (left: inset.leading, right: inset.trailing);
  }

  @override
  bool updateShouldNotify(GlassBarInset oldWidget) =>
      leading != oldWidget.leading || trailing != oldWidget.trailing;
}

/// The height of an iPhone's and an iPad's navigation bar row under the status
/// bar.
///
/// Measured (bars passport, "Metrics").
@internal
const double navigationRowHeight = 54;

/// The navigation bar iOS 27 gives the pages of a window, the same for the
/// whole window: a split view's columns keep it whatever their own width.
@internal
enum NavigationBarSize() {
  /// An iPhone's, and a tablet or desktop window's while it is compact
  /// across: a [navigationRowHeight] row of [GlassBarMetrics.navigation]
  /// buttons, [BarRoom.navigationMarginOf] in from its box's sides.
  compact,

  /// A tablet or desktop window's regular across, as an iPad's: the buttons of
  /// [compact], 10 points in from its box's sides in every column, and past a
  /// tab sidebar beside them.
  ///
  /// Measured on the iOS 27.2 simulator, on an iPad Pro 11 inch (bars passport,
  /// "In an iPad window"; split view passport, "iPad 11 inch, full window").
  tablet,

  /// iPhone Duo's, on either display, with its bar column or without, and in
  /// its sheets: a 58 point row of [GlassBarMetrics.tallNavigation] buttons 20
  /// points in from its box's sides, in every column.
  ///
  /// Measured on the iOS 27.2 simulator (fold passport, "Tabs of navigation
  /// controllers" and "Split view in a tab").
  tall;

  /// The height of the row.
  double get height => switch (this) {
    compact || tablet => navigationRowHeight,
    tall => 58,
  };

  /// The bar's buttons.
  GlassBarMetrics get metrics => switch (this) {
    compact || tablet => GlassBarMetrics.navigation,
    tall => GlassBarMetrics.tallNavigation,
  };
}

/// Gives the bars of [child] the navigation bar of the window around it,
/// whatever the environment below says: a split view's column reads the
/// size class of its own width, and iOS keeps the window's bar in it.
@internal
class const NavigationBarWindow({
  /// The window's navigation bar.
  required final NavigationBarSize size,
  required super.child,

  /// The least top of the navigation row in the box, or null for the top
  /// padding: a sheet's bar stands [sheetRowTop] below the sheet's top.
  final double? rowTop,

  /// Whether the box is a sheet's, where a tab bar takes the sheet's
  /// insets once the sheet ends above the window's bottom
  /// ([GlassTabBarMetrics.sheetBottomInset]).
  final bool sheet = false,
  super.key,
}) extends InheritedWidget {
  /// Gives [child]'s bars [size].
  this;

  /// Whether the bars of [context] stand in a sheet's box.
  static bool sheetOf(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<NavigationBarWindow>()
          ?.sheet ??
      false;

  /// How far a sheet's navigation row stands below the sheet's top, past the
  /// band its drag handle sits in: 16 of the sheet's unscaled points, so the
  /// content starts 70 points down under a 54 point bar, in a floating, a
  /// compact and a docked sheet alike.
  ///
  /// Measured on the iOS 27.2 simulator (sheets passport, "A sheet with its own
  /// bar, and the compact detent").
  static const double sheetRowTop = 16;

  @override
  bool updateShouldNotify(NavigationBarWindow oldWidget) =>
      size != oldWidget.size ||
      rowTop != oldWidget.rowTop ||
      sheet != oldWidget.sheet;
}

/// How far a row of bar items stands from its box's left and right sides.
@internal
typedef BarSides = ({double left, double right});

/// What the window leaves a row of bars: the side padding, a sidebar over
/// the box ([GlassBarInset]), the window buttons
/// ([GlassEnvironment.windowControls]) and what the hardware covers
/// ([GlassEnvironment.occlusions]), as UIKit's bars make room for each.
@internal
abstract final class BarRoom() {
  /// The navigation row's top on a phone without a status bar across its top:
  /// an iPhone in landscape and the iPhone Duo, whose row shares the status row
  /// with the status cluster.
  ///
  /// Measured on the iOS 27.2 simulator (bars passport, "Landscape on the
  /// iPhone"; fold passport, "The vertical bar column").
  static const double statusRowTop = 24;

  /// How far a bar's items reach into a side's safe area: UIKit's stand 38
  /// points in from an iPhone's 62 point inset in landscape.
  ///
  /// Measured on the iOS 27.2 simulator (bars passport, "Landscape on the
  /// iPhone").
  static const double safeAreaReach = 24;

  /// The gap UIKit leaves between a bar's items and the iPhone Duo's column or
  /// status cluster: they end at 378 before a column at 382, and at 262 before
  /// a status cluster at 266.
  ///
  /// Measured on the iOS 27.2 simulator (fold passport, "Vertical bar knobs").
  static const double coverGap = 4;

  static const double _tolerance = 0.5;

  /// The space between the window buttons and the first item past them,
  /// whatever the row's own inset: iOS stands the item's glass 16 past them in
  /// a compact iPad window, whose bar otherwise keeps 20, and in a regular
  /// one's tab sidebar, whose bar otherwise keeps 10.
  ///
  /// Measured on the iOS 27.2 simulator (iPad window passport, "Bars around the
  /// window controls" and "Tab sidebar in a window").
  static const double controlsGap = 16;

  /// The navigation bar of the window around [context], or the one a
  /// [NavigationBarWindow] gives.
  ///
  /// The environment has no iPhone Duo of its own: a phone is one where
  /// its system wants the bar column ([GlassBarColumn.side]), where its
  /// status cluster stands in the top row ([rowTopOf]), and where it is
  /// regular both across and up and down, as only the Duo's inner display
  /// is. A phone in landscape keeps the compact bar, as the 16 Pro's does.
  static NavigationBarSize navigationSizeOf(BuildContext context) {
    if (context.dependOnInheritedWidgetOfExactType<NavigationBarWindow>()
        case final window?) {
      return window.size;
    }
    final environment = GlassEnvironment.of(context);
    return switch (environment.formFactor) {
      GlassFormFactor.phone =>
        environment.barColumn.side != null ||
                _clusterInRow(context) ||
                (environment.isRegularWidth && environment.isRegularHeight)
            ? NavigationBarSize.tall
            : NavigationBarSize.compact,
      GlassFormFactor.tablet || GlassFormFactor.desktop =>
        environment.isRegularWidth
            ? NavigationBarSize.tablet
            : NavigationBarSize.compact,
    };
  }

  /// The navigation bar of a sheet or popover presented over the box of
  /// [context]: iPhone Duo's taller one, which its sheets keep, else the
  /// compact one, its sides set by the presentation's own box.
  ///
  /// An iPad's sheets and popovers and the Duo's popovers are not measured
  /// (NEAR).
  ///
  /// Measured on the iOS 27.2 simulator (fold passport, "Presentations and the
  /// crease").
  static NavigationBarSize presentedSizeOf(BuildContext context) =>
      navigationSizeOf(context) == NavigationBarSize.tall
      ? NavigationBarSize.tall
      : NavigationBarSize.compact;

  /// The space between the sides of the box of [context] and a navigation
  /// bar's outer items: 10 in a tablet's window regular across, 20 on
  /// iPhone Duo ([NavigationBarSize]), and else [navigationMarginOf].
  static double navigationInsetOf(BuildContext context) =>
      switch (navigationSizeOf(context)) {
        NavigationBarSize.compact => navigationMarginOf(context),
        NavigationBarSize.tablet => 10,
        NavigationBarSize.tall => 20,
      };

  /// The space between the sides of the box of [context] and a navigation bar's
  /// large title and stacked search field, and an iPhone's outer items.
  ///
  /// On a phone, 20 in a box wider than 402 points without a safe area at both
  /// its sides, as the 440 point iPhone Pro Max gives, and 16 otherwise: the
  /// 402 point iPhone 16 Pro, a sheet as narrow, and an iPhone in landscape,
  /// whose side safe areas take over. On iPhone Duo 20, a 320 point column's
  /// title included. Elsewhere 16: an iPad's large title stands about 20 in
  /// alone and 16 past a tab sidebar beside it, which no reading settles
  /// (NEAR).
  ///
  /// Measured (bars passport, "Metrics"; fold passport, "Split view in a tab").
  static double navigationMarginOf(BuildContext context) {
    if (navigationSizeOf(context) == NavigationBarSize.tall) return 20;
    final padding = MediaQuery.paddingOf(context);
    final phone =
        GlassEnvironment.of(context).formFactor == GlassFormFactor.phone;
    return phone && (padding.left <= 0 || padding.right <= 0)
        ? GlassEnvironment.phoneLayoutMargin(MediaQuery.sizeOf(context).width)
        : GlassEnvironment.compactPhoneMargin;
  }

  /// The top of the navigation row in the box of [context]: below the top
  /// padding, or [statusRowTop] on a phone where nothing runs across the
  /// top: no padding there with a side inset (landscape, the Duo's
  /// column), or a top padding that only the status cluster's occlusion
  /// takes (the Duo without its column).
  static double rowTopOf(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final least = context
        .dependOnInheritedWidgetOfExactType<NavigationBarWindow>()
        ?.rowTop;
    if (least != null) return math.max(padding.top, least);
    final environment = GlassEnvironment.of(context);
    if (environment.formFactor != GlassFormFactor.phone) return padding.top;
    if (padding.top <= 0 && (padding.left > 0 || padding.right > 0)) {
      return statusRowTop;
    }
    return _clusterInRow(context) ? statusRowTop : padding.top;
  }

  // Whether the Duo's status cluster takes the top padding of the box of
  // [context] beside the row: an occlusion from the top down to the
  // padding that ends at one side of the box and is short of its width. An
  // iPhone's status bar band spans the width, and its camera island, which
  // iOS 27.3 reports beside the band (148 x 62 at 127 of 402 on the 16
  // Pro), stands clear of both sides.
  static bool _clusterInRow(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    if (padding.top <= statusRowTop) return false;
    final width = MediaQuery.sizeOf(context).width;
    for (final occlusion in GlassEnvironment.of(context).occlusions) {
      if (occlusion.top <= _tolerance &&
          occlusion.bottom >= padding.top - _tolerance &&
          occlusion.width < width - _tolerance &&
          (occlusion.left <= _tolerance ||
              occlusion.right >= width - _tolerance)) {
        return true;
      }
    }
    return false;
  }

  /// The navigation row in the box of [context]: its [rowTopOf] top, and
  /// the [sidesOf] its items stand at, [navigationInsetOf] in from the
  /// box's sides.
  static ({double top, BarSides sides}) navigationRowOf(BuildContext context) {
    final top = rowTopOf(context);
    return (
      top: top,
      sides: sidesOf(
        context,
        inset: navigationInsetOf(context),
        top: top,
        height: navigationSizeOf(context).height,
      ),
    );
  }

  /// Whether the line of the window buttons in the box of [context] runs
  /// through a row from [top] down to [top] plus [height].
  static bool controlsCross(
    BuildContext context, {
    required double top,
    required double height,
  }) {
    final line = GlassEnvironment.of(
      context,
    ).windowControls.lineBelow(MediaQuery.paddingOf(context).top);
    return line >= top && line <= top + height;
  }

  /// The bottom padding of the box of [context] that clears a bar
  /// [height] tall floating [inset] over its bottom ([bottomOf]), or the
  /// box's own padding where that is more.
  static double clearOf(
    BuildContext context, {
    required double inset,
    required double height,
  }) => math.max(
    MediaQuery.paddingOf(context).bottom,
    bottomOf(context, inset: inset) + height,
  );

  /// How far a bar that floats over the bottom of the box of [context] stands
  /// above the box's bottom: [inset], in the home indicator's band as iOS
  /// stands its floating bars, or clear of the band where the system takes
  /// touches first, as Android's navigation buttons and swipe do.
  ///
  /// A box that ends above the window's bottom, whose bottom view padding is
  /// gone, keeps [inset].
  static double bottomOf(BuildContext context, {required double inset}) {
    return math.max(
      inset,
      math.min(
        MediaQuery.systemGestureInsetsOf(context).bottom,
        MediaQuery.viewPaddingOf(context).bottom,
      ),
    );
  }

  /// How far a row of items [inset] in from its box's sides at rest stands
  /// in the box of [context].
  ///
  /// The row keeps out of a side's safe area but [safeAreaReach] of it, and
  /// out of the Duo's column, and starts past what covers the box's sides
  /// ([GlassBarInset]). Given
  /// the row's [top] and [height], it also starts [controlsGap] past the
  /// window buttons whose line runs through it, unless [controls] is false,
  /// and keeps [coverGap] from what the hardware covers beside it.
  static BarSides sidesOf(
    BuildContext context, {
    required double inset,
    double? top,
    double height = 0,
    bool controls = true,
  }) {
    final padding = MediaQuery.paddingOf(context);
    final environment = GlassEnvironment.of(context);
    final column = environment.barColumn;
    double safe(double padding, GlassBarColumnSide side) =>
        column.side == side && column.reservedWidth > 0
        ? column.reservedWidth + coverGap
        : padding - safeAreaReach;
    var left = math.max(inset, safe(padding.left, GlassBarColumnSide.left));
    var right = math.max(inset, safe(padding.right, GlassBarColumnSide.right));
    final covered = GlassBarInset.of(context);
    if (covered.left > 0) left = math.max(left, covered.left + inset);
    if (covered.right > 0) right = math.max(right, covered.right + inset);
    if (top == null) return (left: left, right: right);
    final bottom = top + height;
    final buttons = environment.windowControls;
    if (controls && controlsCross(context, top: top, height: height)) {
      if (buttons.left case final reach?) {
        left = math.max(left, reach + controlsGap);
      }
      if (buttons.right case final reach?) {
        right = math.max(right, reach + controlsGap);
      }
    }
    final width = MediaQuery.sizeOf(context).width;
    for (final occlusion in environment.occlusions) {
      if (occlusion.top >= bottom || occlusion.bottom <= top) continue;
      if (occlusion.center.dx >= width / 2) {
        right = math.max(right, width - occlusion.left + coverGap);
      } else {
        left = math.max(left, occlusion.right + coverGap);
      }
    }
    return (left: left, right: right);
  }
}
