import 'dart:math' as math;

import 'package:apple_liquid_glass/foundation.dart' show GlassSizeClass;
import 'package:apple_liquid_glass/src/foundation/sheet_detent.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

export 'package:apple_liquid_glass/foundation.dart'
    show GlassSheetDetent, GlassSizeClass;

/// What a sheet's host tells its law (`SheetMotion.layout`): the room the
/// sheet has and the detents it rests at.
///
/// See also:
///
///  * `SheetMotion`, the law it is told to.
///  * [GlassSheetDetent], the heights it lists.
///  * [SheetStance], where a sheet stands in its window.
@immutable
final class const SheetLayout({
  /// The container the sheet is laid out in, in pixels.
  required final Size size,

  /// The sheet's detents, in the app's order.
  required final List<GlassSheetDetent> detents,

  /// The detent the app's sheet rests at: the sheet's first layout rests
  /// there, and the sheet returns there when a keyboard hides.
  required final GlassSheetDetent selected,

  /// The safe area of the container; only its top and bottom count.
  final EdgeInsets padding = EdgeInsets.zero,

  /// The height of the keyboard over the container's bottom, 0 without
  /// one.
  final double keyboard = 0,

  /// The height of the content a [GlassSheetDetent.fitted] detent follows,
  /// null until the content has laid out.
  final double? fittedHeight,

  /// The largest detent that leaves the page undimmed, or null when every
  /// detent dims.
  final GlassSheetDetent? largestUndimmed,

  /// How the sheet stands in its window: hung from the bottom edge (the
  /// default), floating clear of the window's edges, a form sheet's card or
  /// full screen.
  final SheetStance stance = const EdgeAttachedSheetStance(),

  /// UIKit's top offset, in points: how far below a docked sheet's top a
  /// sheet stacked on it docks, so a band of the lower one shows above it,
  /// and how far short of the large detent a drag finishes docking the
  /// sheet ([topOffsetFor]).
  final double topOffset = phoneTopOffset,

  /// How much room the sheet's window has across, which a custom detent
  /// reads ([GlassSheetDetentContext.horizontalSizeClass]).
  final GlassSizeClass horizontalSizeClass = GlassSizeClass.compact,

  /// How much room the sheet's window has from top to bottom, which a
  /// custom detent reads ([GlassSheetDetentContext.verticalSizeClass]).
  final GlassSizeClass verticalSizeClass = GlassSizeClass.regular,
}) {
  /// Creates a layout.
  this;

  /// Whether the sheet covers the whole container at every detent, as
  /// UIKit's does where the window is compact in height (a phone in
  /// landscape): docked, its corners the display's, no drag handle.
  bool get fullScreen => stance is FullScreenSheetStance;

  /// Whether the sheet hangs from the container's bottom edge across it, as
  /// every sheet on a phone does (UIKit's edge-attached sheet); false for a
  /// sheet that stands clear of the window's edges ([detachedFrame]), whose
  /// container is the sheet's frame across and the window from its top to its
  /// bottom.
  ///
  /// Such a sheet stands on the container's bottom safe area, rests at its
  /// detents with no bottom safe area under it, never docks and keeps glass and
  /// [detachedRadius] at every corner. A full-screen sheet is edge-attached.
  bool get edgeAttached => switch (stance) {
    EdgeAttachedSheetStance() || FullScreenSheetStance() => true,
    FloatingSheetStance() || FormSheetStance() => false,
  };

  /// Whether the sheet is a form sheet's card ([FormSheetStance]).
  bool get form => stance is FormSheetStance;

  /// The height of the keyboard over the sheet's bottom edge: [keyboard],
  /// less the bottom safe area a sheet that is not [edgeAttached] stands
  /// above.
  double get keyboardOverSheet =>
      edgeAttached ? keyboard : math.max<double>(0, keyboard - padding.bottom);

  /// [topOffset] on a phone with a home indicator, compact in width.
  ///
  /// Measured.
  static const double phoneTopOffset = 10;

  /// UIKit's top offset for a window: [phoneTopOffset] on a phone with a
  /// home indicator ([homeIndicator]), compact in width; 8 where the window
  /// is compact in height; 20 elsewhere, on a tablet or a phone with a Home
  /// button.
  ///
  /// Measured.
  static double topOffsetFor({
    required bool phone,
    required bool homeIndicator,
    required bool compactWidth,
    required bool compactHeight,
  }) {
    if (compactHeight) return 8;
    return phone && homeIndicator && compactWidth ? phoneTopOffset : 20;
  }

  /// The width of a detached sheet's content at the default text size, in
  /// points: the sheet is this and a margin each side wide (936 with 20, 928
  /// with 16).
  ///
  /// Measured on the iOS 27.2 simulator's iPad windows.
  static const double detachedContentWidth = 896;

  /// The least room, in points, a detached sheet leaves to each side of
  /// the window past its side safe areas: a window narrower than the sheet
  /// and twice this hangs the sheet from its bottom edge across it.
  ///
  /// Measured.
  static const double detachedWindowMargin = 25;

  /// The radius of every corner of a detached sheet.
  ///
  /// Measured on a form sheet on the iOS 27.2 simulator (sheets passport,
  /// "Spec - laws").
  static const double detachedRadius = 32;

  /// How much lower, in points, a detached sheet's top stands in a window
  /// wider than tall, under the safe area's top it takes in portrait.
  ///
  /// Measured on the iOS 27.2 simulator's iPad windows.
  static const double detachedLandscapeDrop = 44;

  /// The frame, in a window of [size] with the safe area [padding], of a
  /// page sheet that stands clear of the window's edges, as iOS 27.2 draws
  /// it in a tablet's window regular in width and height; null where the
  /// sheet hangs from the window's bottom edge across it instead.
  ///
  /// The sheet is [detachedContentWidth] and a margin each side wide: 16
  /// in a window wider than tall and at least 1024 points tall, or with a
  /// safe area at both sides, 20 otherwise. It stands clear where that
  /// width fits the window less its side safe areas and
  /// [detachedWindowMargin] each side, centered in that room; so the iPad
  /// Pro 11's 834 point window in portrait hangs its sheet across. Its top
  /// is the safe area's, [detachedLandscapeDrop] lower in a window wider
  /// than tall, and its bottom the safe area's, flush with the window's
  /// bottom where it has none.
  ///
  /// Measured on the iOS 27.2 simulator's iPad windows. A window with a
  /// safe area at both sides and one with no bottom safe area were not
  /// measured.
  static Rect? detachedFrame(Size size, EdgeInsets padding) {
    final landscape = size.width > size.height;
    final margin =
        (landscape && size.height >= 1024) ||
            (padding.left > 0 && padding.right > 0)
        ? 16.0
        : 20.0;
    final width = detachedContentWidth + 2 * margin;
    final room = size.width - padding.horizontal - 2 * detachedWindowMargin;
    if (room < width) return null;
    final left = padding.left + detachedWindowMargin + (room - width) / 2;
    final top = padding.top + (landscape ? detachedLandscapeDrop : 0);
    return Rect.fromLTRB(
      left,
      top,
      left + width,
      math.max(top, size.height - padding.bottom),
    );
  }

  /// The share of the page's dim a stacked sheet lays over the sheet it
  /// stacks on, in step with its own dim: 0.12 under the page's 0.2.
  ///
  /// Measured (sheets passport, "Spec - sheet on sheet, dimming, Reduce
  /// Motion").
  static const double stackCover = 0.6;

  /// The share of the page's dim over a sheet two levels below the top: as
  /// a third sheet comes in, the cover of the lowest one deepens from
  /// [stackCover] to this in step with the third one's dim, 0.16 under the
  /// page's 0.2.
  ///
  /// Measured (sheets passport, "Spec - sheet on sheet, dimming, Reduce
  /// Motion").
  static const double deepStackCover = 0.8;

  /// The side margin a docked sheet [width] wide recedes by on each side
  /// behind a sheet stacked on it that is all the way in: 16 points, or 20
  /// on a phone wider than 402 points whose window does not have a safe area
  /// on both of its sides ([insetBothSides]).
  ///
  /// Measured; the 16 also on a 402 point phone (sheets passport, "Spec - sheet
  /// on sheet, dimming, Reduce Motion").
  static double recedeMargin(double width, {bool insetBothSides = false}) =>
      width > 402 && !insetBothSides ? 20 : 16;

  /// How far a docked sheet recedes behind a sheet stacked on it that a
  /// finger holds [depth] of its way in docked, 0 to 1: UIKit's perspective
  /// law 2 (1 - 0.5^depth), 0.586 half way.
  ///
  /// Measured (a perspective ratio of 0.5); a drag of a sheet stacked on a
  /// large one on the iOS 27.2 simulator follows it to 0.0001 of the scale
  /// (sheets passport, "Spec - sheet on sheet, dimming, Reduce Motion").
  static double perspective(double depth) =>
      2 * (1 - math.pow(0.5, depth.clamp(0.0, 1.0)).toDouble());

  /// How a docked sheet [width] wide whose top is at [top], [fullTop] at rest,
  /// recedes behind a sheet stacked on it that has come [depth] of its way in,
  /// 0 to 1, and presses it back by [recede]: a uniform scale about its
  /// horizontal center of 1 - 2 m [recede] / width, m its [recedeMargin], and
  /// a shift that keeps its top at [fullTop] while [recede] rides [depth], so
  /// the stacked one shows a [topOffset] band of it.
  ///
  /// Where [recede] runs ahead of [depth], as while a finger holds the
  /// stacked sheet, the top rises by [topOffset] times the lead. A [banded]
  /// sheet, one that already rests a [topOffset] band below another docked
  /// sheet, rises by [topOffset] times [recede] instead, so the band above
  /// the sheet stacked on it shows this one. [insetBothSides] says whether
  /// the window has a safe area on both of its sides.
  ///
  /// Measured; the scale and the top on the iOS 27.2 simulator (sheets
  /// passport, "Spec - sheet on sheet, dimming, Reduce Motion").
  static SheetRecede recede({
    required double depth,
    required double recede,
    required double width,
    required double top,
    required double fullTop,
    required double topOffset,
    bool banded = false,
    bool insetBothSides = false,
  }) {
    final margin = recedeMargin(width, insetBothSides: insetBothSides);
    final s = width <= 0 ? 1.0 : 1 - 2 * margin * recede / width;
    final rise = banded
        ? topOffset * recede
        : topOffset * (recede - depth.clamp(0.0, 1.0));
    final newTop = s * top + (1 - s) * fullTop - rise;
    return SheetRecede(
      scale: s,
      shift: Offset(width / 2 * (1 - s), newTop - s * top),
    );
  }

  /// The release speed down, in points per second, from which a drag on a
  /// form sheet dismisses it, however short.
  ///
  /// Measured on the iOS 27.2 simulator: releases up to 984 points a second
  /// returned, and from 1032 they dismissed.
  static const double formDismissVelocity = 1000;

  /// The travel down, in points past the drag's slop, from which a drag on a
  /// form sheet dismisses it, however slow the release.
  ///
  /// Measured on the iOS 27.2 simulator on a 580 x 660 card.
  static const double formDismissTravel = 450;

  /// Whether a drag on a form sheet, which never follows the finger,
  /// dismisses it when the finger lifts [travel] points down past the slop
  /// moving [velocity] points per second down: at [formDismissVelocity] or
  /// faster, or at [formDismissTravel] or further, each on its own (no sum
  /// of travel and velocity separates the measured releases).
  static bool formReleaseDismisses({
    required double travel,
    required double velocity,
  }) => velocity >= formDismissVelocity || travel >= formDismissTravel;

  /// The largest detent value: the container less its top and bottom safe
  /// areas.
  double get maximum =>
      math.max<double>(0, size.height - padding.top - padding.bottom);

  /// The height of a sheet at [maximum], bottom safe area included where
  /// the sheet is [edgeAttached].
  double get fullHeight => maximum + (edgeAttached ? padding.bottom : 0);

  /// A copy with the given fields replaced.
  SheetLayout copyWith({double? keyboard, GlassSheetDetent? selected}) =>
      SheetLayout(
        size: size,
        padding: padding,
        keyboard: keyboard ?? this.keyboard,
        fittedHeight: fittedHeight,
        detents: detents,
        selected: selected ?? this.selected,
        largestUndimmed: largestUndimmed,
        stance: stance,
        topOffset: topOffset,
        horizontalSizeClass: horizontalSizeClass,
        verticalSizeClass: verticalSizeClass,
      );

  /// The tallest detent, in points, that draws as a capsule: no bottom
  /// safe area under it, floating 28 points from the sides and the bottom,
  /// its corners half its height.
  ///
  /// Measured (sheets passport, "Spec - laws").
  static const double capsuleHeight = 100;

  /// The detents resolved for this layout: their heights in pixels, ascending,
  /// each raised by the keyboard up to the maximum as UIKit's sheet raises it,
  /// the bottom safe area included but under a capsule or a sheet that is not
  /// [edgeAttached].
  ///
  /// A custom detent its resolver turns inactive has no height. Where every
  /// detent is inactive, each stands at the maximum, so the sheet still has a
  /// height; a sheet keeps the heights it resolved last instead.
  ///
  /// In [fullScreen] every height is the container's and none is a capsule, in
  /// the order the detents take otherwise, as UIKit resolves every detent to
  /// the maximum there. Only an edge-attached sheet has capsules and docks.
  ///
  /// Measured on the iOS 27 simulator and an iPhone 16 Pro: the keyboard's
  /// rise (sheets passport, "Spec - keyboard and scrolling").
  SheetDetentHeights resolve() {
    late final GlassSheetDetentContext context;
    context = GlassSheetDetentContext(
      maximum: maximum,
      container: size,
      horizontalSizeClass: horizontalSizeClass,
      verticalSizeClass: verticalSizeClass,
      resolvedValueOf: (detent) =>
          detent.valueIn(context, fittedHeight: fittedHeight),
    );
    final resolved = [
      for (final d in detents) d.valueIn(context, fittedHeight: fittedHeight),
    ];
    final active = resolved.any((r) => r != null);
    final raw = [
      for (final r in resolved)
        if (active) r else maximum,
    ];
    final raise = keyboardOverSheet;
    // A detent the keyboard raises past the capsule height is a sheet
    // again, and comes back a capsule when it goes.
    final capsule = [
      for (final r in raw)
        r != null &&
            edgeAttached &&
            math.min(r + raise, maximum) <= capsuleHeight,
    ];
    final values = [
      for (var i = 0; i < raw.length; i++)
        if (raw[i] case final r?)
          math.min(r + raise, maximum) +
              (capsule[i] || !edgeAttached ? 0 : padding.bottom)
        else
          0.0,
    ];
    final order = [
      for (var i = 0; i < detents.length; i++)
        if (raw[i] != null) i,
    ];
    order.sort((a, b) => values[a].compareTo(values[b]));
    final docked = edgeAttached
        ? order.indexWhere((i) => detents[i].isLarge)
        : -1;
    final undimmed = largestUndimmed;
    final undimmedAt = undimmed == null
        ? -1
        : order.indexWhere((i) => detents[i] == undimmed);
    return SheetDetentHeights(
      heights: fullScreen
          ? List.filled(order.length, size.height)
          : [for (final i in order) values[i]],
      capsules: [for (final i in order) !fullScreen && capsule[i]],
      order: order,
      docked: docked < 0 ? null : docked,
      undimmed: undimmedAt < 0 ? null : undimmedAt,
      active: active,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is SheetLayout &&
      other.size == size &&
      other.padding == padding &&
      other.keyboard == keyboard &&
      other.fittedHeight == fittedHeight &&
      listEquals(other.detents, detents) &&
      other.selected == selected &&
      other.largestUndimmed == largestUndimmed &&
      other.stance == stance &&
      other.topOffset == topOffset &&
      other.horizontalSizeClass == horizontalSizeClass &&
      other.verticalSizeClass == verticalSizeClass;

  @override
  int get hashCode => Object.hash(
    size,
    padding,
    keyboard,
    fittedHeight,
    Object.hashAll(detents),
    selected,
    largestUndimmed,
    stance,
    topOffset,
    horizontalSizeClass,
    verticalSizeClass,
  );

  @override
  String toString() =>
      'SheetLayout($size, detents: $detents, selected: $selected, '
      'stance: $stance, keyboard: $keyboard)';
}

/// A sheet's detents as [SheetLayout.resolve] resolves them: their heights,
/// ascending, and what each height is.
///
/// [capsules] and [order] run parallel to [heights]; [docked] and
/// [undimmed] index into it.
@immutable
final class const SheetDetentHeights({
  /// The heights, in pixels, ascending.
  required final List<double> heights,

  /// Whether each height draws as a capsule.
  required final List<bool> capsules,

  /// The position in [SheetLayout.detents] of each height's detent; a detent
  /// its resolver turns inactive has no height, and its position is left out.
  required final List<int> order,

  /// The index in [heights] of the large detent, where an edge-attached
  /// sheet docks; null where it has none.
  required final int? docked,

  /// The index in [heights] of [SheetLayout.largestUndimmed]; null where it
  /// has none.
  required final int? undimmed,

  /// Whether any detent is active; where none is, each stands at the
  /// maximum.
  required final bool active,
}) {
  /// Creates the resolved detents.
  this;

  @override
  bool operator ==(Object other) =>
      other is SheetDetentHeights &&
      listEquals(other.heights, heights) &&
      listEquals(other.capsules, capsules) &&
      listEquals(other.order, order) &&
      other.docked == docked &&
      other.undimmed == undimmed &&
      other.active == active;

  @override
  int get hashCode => Object.hash(
    Object.hashAll(heights),
    Object.hashAll(capsules),
    Object.hashAll(order),
    docked,
    undimmed,
    active,
  );

  @override
  String toString() =>
      'SheetDetentHeights($heights, capsules: $capsules, order: $order, '
      'docked: $docked, undimmed: $undimmed, active: $active)';
}

/// How a docked sheet recedes behind a sheet stacked on it: drawn at
/// [scale], then moved by [shift].
///
/// See also:
///
///  * [SheetLayout.recede], which answers it.
@immutable
final class const SheetRecede({
  /// The uniform scale of the sheet.
  required final double scale,

  /// How far the scaled sheet moves, in points.
  required final Offset shift,
}) {
  /// Creates the recede.
  this;

  @override
  bool operator ==(Object other) =>
      other is SheetRecede && other.scale == scale && other.shift == shift;

  @override
  int get hashCode => Object.hash(scale, shift);

  @override
  String toString() => 'SheetRecede($scale, $shift)';
}

/// Where a sheet stands in its window, decided in one place from the window
/// and what the sheet asks for, as UIKit's sheet presentation decides it.
///
/// One of [EdgeAttachedSheetStance], [FloatingSheetStance],
/// [FormSheetStance] and [FullScreenSheetStance]; [SheetStance.of] picks it.
///
/// See also:
///
///  * [SheetLayout], what the sheet's law is told afterwards.
///  * `GlassSheetPlacement`, the placement an app asks for.
@immutable
sealed class const SheetStance._() {
  /// The stance of a sheet in a [window] with the safe area [padding] and
  /// the view's padding [viewPadding], its size classes and whether it is on a
  /// [phone]; [form] asks for the form sizing, which a phone or a window
  /// compact in either size class turns into the page sizing.
  ///
  /// [screen] is the screen's longer side and [keyboard] the keyboard's height
  /// over the window's bottom, in points, which place a form sheet;
  /// [cardSize] sizes its card in place of UIKit's [formSize].
  ///
  /// A form sheet floats at [formFrame]; else a window compact in height
  /// shows the sheet full screen; else a tablet window regular in width
  /// floats it where [SheetLayout.detachedFrame] gives it room; else it
  /// hangs from the bottom edge.
  factory SheetStance.of({
    required Size window,
    required EdgeInsets padding,
    required EdgeInsets viewPadding,
    required bool regularWidth,
    required bool regularHeight,
    required bool phone,
    bool form = false,
    double screen = 0,
    double keyboard = 0,
    Size? cardSize,
  }) {
    if (form && !phone && regularWidth && regularHeight) {
      return FormSheetStance(
        formFrame(
          window,
          padding,
          cardSize ?? formSize(screen),
          keyboard: keyboard,
        ),
      );
    }
    if (!regularHeight) return const FullScreenSheetStance();
    if (regularWidth && !phone) {
      final frame = SheetLayout.detachedFrame(window, viewPadding);
      if (frame != null) return FloatingSheetStance(frame);
    }
    return const EdgeAttachedSheetStance();
  }

  /// A form sheet's card on a screen whose longer side is [screen] points:
  /// UIKit's sizes, 540 x 600 up to 1024, 580 x 640 up to 1590 and
  /// 620 x 680 past it, each drawn 20 points taller.
  ///
  /// Measured.
  static Size formSize(double screen) => screen <= 1024
      ? const Size(540, 620)
      : screen < 1590
      ? const Size(580, 660)
      : const Size(620, 700);

  /// The card of [size] in a [window] with [padding], over a keyboard
  /// [keyboard] tall: inside the window less its side insets and the larger
  /// of its top and bottom ones on both, centered, its center raised to
  /// half the keyboard's top while that is higher, and kept inside.
  static Rect formFrame(
    Size window,
    EdgeInsets padding,
    Size size, {
    double keyboard = 0,
  }) {
    final margin = math.max(padding.top, padding.bottom);
    final room = Rect.fromLTRB(
      padding.left,
      margin,
      math.max(padding.left, window.width - padding.right),
      math.max(margin, window.height - margin),
    );
    final width = math.min(room.width, size.width);
    final height = math.min(room.height, size.height);
    var center = room.center.dy;
    if (keyboard > 0) {
      center = math.min(center, (window.height - keyboard) / 2);
    }
    // A card that fills the room's height leaves one place for its center;
    // rounding may put the bounds a hair apart the wrong way.
    final low = room.top + height / 2;
    center = center.clamp(low, math.max(low, room.bottom - height / 2));
    return Rect.fromCenter(
      center: Offset(room.center.dx, center),
      width: width,
      height: height,
    );
  }
}

/// A sheet that hangs from the window's bottom edge across it, as every
/// sheet on a phone in portrait does (UIKit's edge-attached sheet).
final class const EdgeAttachedSheetStance() extends SheetStance {
  /// Creates the stance.
  this : super._();

  @override
  bool operator ==(Object other) => other is EdgeAttachedSheetStance;

  @override
  int get hashCode => (EdgeAttachedSheetStance).hashCode;

  @override
  String toString() => 'EdgeAttachedSheetStance()';
}

/// A sheet with detents that stands clear of the window's edges at [frame],
/// every corner [SheetLayout.detachedRadius], as a page sheet does in a
/// tablet's wide window and a form sheet with detents in a regular one.
final class const FloatingSheetStance(
  /// Where the sheet stands in the window.
  final Rect frame,
) extends SheetStance {
  /// Creates the stance.
  this : super._();

  @override
  bool operator ==(Object other) =>
      other is FloatingSheetStance && other.frame == frame;

  @override
  int get hashCode => Object.hash(FloatingSheetStance, frame);

  @override
  String toString() => 'FloatingSheetStance($frame)';
}

/// A form sheet's card at [frame] ([SheetStance.formFrame]): it stands clear
/// of the window's edges, never follows a finger and leaves on
/// [SheetLayout.formReleaseDismisses].
final class const FormSheetStance(
  /// Where the card stands in the window.
  final Rect frame,
) extends SheetStance {
  /// Creates the stance.
  this : super._();

  @override
  bool operator ==(Object other) =>
      other is FormSheetStance && other.frame == frame;

  @override
  int get hashCode => Object.hash(FormSheetStance, frame);

  @override
  String toString() => 'FormSheetStance($frame)';
}

/// A sheet that covers the window at every detent, as UIKit's sheet does
/// where the window is compact in height (a phone in landscape).
final class const FullScreenSheetStance() extends SheetStance {
  /// Creates the stance.
  this : super._();

  @override
  bool operator ==(Object other) => other is FullScreenSheetStance;

  @override
  int get hashCode => (FullScreenSheetStance).hashCode;

  @override
  String toString() => 'FullScreenSheetStance()';
}
