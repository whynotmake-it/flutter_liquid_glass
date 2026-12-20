import 'dart:math' as math;

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/foundation/popover_arrow_direction.dart';
import 'package:flutter/painting.dart';
import 'package:meta/meta.dart';

export 'package:apple_liquid_glass/foundation.dart'
    show GlassPopoverArrowDirection;

/// Where a popover sits relative to its source, as UIKit places an action
/// sheet presented from a source view on iOS 27.
///
/// See also:
///
///  * [placePopover], which computes it.
///  * `PopoverShape`, the outline drawn there.
@immutable
class const PopoverPlacement({
  /// The popover's content box, without the arrow.
  required final Rect content,

  /// The content edge the arrow sits on.
  required final GlassPopoverArrowDirection arrowDirection,

  /// The arrow's center along [arrowDirection], in the same coordinates as
  /// [content].
  required final double arrowCenter,
}) {
  /// Creates a placement.
  this;

  /// The tip of the arrow: the point the popover grows out of and shrinks
  /// back into.
  Offset get anchor => switch (arrowDirection) {
    GlassPopoverArrowDirection.down => Offset(
      arrowCenter,
      content.bottom + PopoverTuning.arrowLength,
    ),
    GlassPopoverArrowDirection.up => Offset(
      arrowCenter,
      content.top - PopoverTuning.arrowLength,
    ),
    GlassPopoverArrowDirection.left => Offset(
      content.left - PopoverTuning.arrowLength,
      arrowCenter,
    ),
    GlassPopoverArrowDirection.right => Offset(
      content.right + PopoverTuning.arrowLength,
      arrowCenter,
    ),
  };

  /// The popover's whole box, arrow included.
  Rect get bounds => content.expandToInclude(
    Rect.fromCenter(center: anchor, width: 0, height: 0),
  );

  @override
  bool operator ==(Object other) =>
      other is PopoverPlacement &&
      other.content == content &&
      other.arrowDirection == arrowDirection &&
      other.arrowCenter == arrowCenter;

  @override
  int get hashCode => Object.hash(content, arrowDirection, arrowCenter);

  @override
  String toString() =>
      'PopoverPlacement($content, ${arrowDirection.name}, $arrowCenter)';
}

/// The tuning of an iOS 27 popover.
///
/// Fidelity: a value from another source says so on itself.
///
/// Measured: the springs, the hidden scale and the arrow (alerts passport,
/// "Spec - action sheet popover"; popover passport, "Shape").
@internal
abstract final class PopoverTuning() {
  /// The spring a popover presents on: a `CASpringAnimation` of stiffness
  /// 331.9 and damping 29.15 (response 0.345 s, damping ratio 0.80),
  /// scaling the popover and fading it in together.
  static const presentSpring = Spring.response(0.3449, dampingRatio: 0.8);

  /// The spring a popover dismisses on: stiffness 283.97, damping 28.65
  /// (response 0.373 s, damping ratio 0.85).
  static const dismissSpring = Spring.response(0.3729, dampingRatio: 0.85);

  /// The scale a popover grows from and shrinks to, about its arrow tip.
  static const double hiddenScale = 0.01;

  /// The length of the arrow from the content's edge to its tip: UIKit's
  /// popover `arrowHeight`.
  static const double arrowLength = 13;

  /// The width of the arrow where its straight sides, extended, meet the
  /// content's edge: UIKit's popover `arrowBase`.
  static const double arrowBase = 26;

  /// How far beyond [arrowBase] on each side the fillet between the content's
  /// edge and the arrow's side starts, so the arrow leaves the edge over
  /// `arrowBase + 2 * arrowFilletReach` (37): measured on the path UIKit draws.
  static const double arrowFilletReach = 5.5;

  /// The least distance from the arrow's center at which a corner next to the
  /// arrow ends: half of [arrowBase] plus 3.
  ///
  /// A corner that would reach closer is drawn smaller, as UIKit draws it.
  static const double arrowCornerGap = arrowBase / 2 + 3;

  /// The corner radius of a popover's content, where the popover is large
  /// enough to hold it (`PopoverShape`).
  ///
  /// Measured on an action sheet presented from a source view on iOS 27
  /// (popover passport, "Shape").
  static const double cornerRadius = 34;

  /// The nearest the arrow's center comes to a corner of the content:
  /// `cornerRadius (34) + 15 = 49` pt in Liquid Glass.
  ///
  /// Measured (popover passport, "Placement").
  static const double arrowCornerClearance = 49;
}

/// The motion of an iOS 27 popover: one progress that scales the popover
/// about its arrow tip from [PopoverTuning.hiddenScale] and fades it
/// in on [PopoverTuning.presentSpring], and shrinks and fades it back
/// on [PopoverTuning.dismissSpring].
///
/// Under Reduce Motion (the motion's [Motion.traits]) the popover keeps its
/// size and only fades, on the same springs. UIKit's popover animation uses the
/// identity transform instead of its shrink under Reduce Motion.
///
/// Android's predictive back runs the dismissal under the finger: the
/// popover shrinks into its arrow and fades with the gesture's progress,
/// a commit finishes on [PopoverTuning.dismissSpring] from the gesture's
/// velocity, and a cancel springs back on [PopoverTuning.presentSpring].
/// Android has no popover of iOS's to measure, so this is the dismissal's
/// own path, not a recording.
///
/// Measured: the shrink and the springs (alerts passport, "Spec - action sheet
/// popover"; popover passport, "Motion"), and Reduce Motion (states passport).
///
/// See also:
///
///  * [placePopover], where the popover sits.
///  * `showGlassPopover` and `glassPopoverRoute`, which run it.
final class PopoverMotion({
  /// The scale of the hidden popover.
  final double hiddenScale = PopoverTuning.hiddenScale,
  super.clock,
}) extends PresentedProgress {
  /// Creates the motion of a popover that is not shown yet, on [clock].
  this
    : super(
        openAnimation: PopoverTuning.presentSpring,
        leaveAnimation: PopoverTuning.dismissSpring,
        restDistance: () => _rest,
      );

  /// The space a popover keeps from the screen's sides, which
  /// [placePopover] keeps and a host leaves out of the width it offers the
  /// content.
  ///
  /// Measured (popover passport, "Sizes").
  static const double margin = 10;

  /// The size of a popover whose content has none of its own along a side:
  /// content that takes all the room it is offered there, as a list does.
  static const Size defaultContentSize = Size(320, 480);

  /// The most a popover's content takes along either side.
  static const double maxContentExtent = 1024;

  /// The progress rests within 1e-3 (NEAR): that lands the far edge of a
  /// 300 pt popover by up to 0.3 pt, looser than [MotionRest.length];
  /// resting at 0.1 pt keeps an action sheet's dismissal 64 ms longer.
  static const double _rest = 1e-3;

  /// The look the popover wears about its arrow tip: its scale and its
  /// opacity, under Reduce Motion its opacity alone.
  MotionPose get pose => MotionPose(
    scale: math.max(0, hiddenScale + (1 - hiddenScale) * progress),
    opacity: opacity,
  ).wornUnder(traits);
}

/// Places a popover of [size] next to [source] inside [screen], the way
/// UIKit places an iOS 27 popover with any arrow direction.
///
/// Each side of the source is a candidate in the order above, below, then
/// the trailing and the leading side: the popover centers on the source
/// along that side, then slides as little as it must to stay
/// [PopoverMotion.margin] from the screen's sides and inside
/// [padding] (the safe area, keyboard included). Toward the source it may
/// slide by up to the arrow's length, so the arrow tip overlaps the
/// source a little rather than the popover changing sides. A side where
/// that is not enough is skipped, and so is one where the slide would
/// bring the arrow, which stays on the source's center, within
/// [PopoverTuning.arrowCornerClearance] of a corner. Of the rest the
/// one that slides least in total wins, earlier candidates on ties.
///
/// When no side holds the popover it goes to the side, of those in the same
/// order, where it keeps the most of its area: above or below the source,
/// from the source's edge, or beside it, from the source's middle across,
/// centered on the source along it and pressed into the room. There it is
/// squeezed into the room, unless [canOverlapSource]: then it keeps its
/// size and slides over the source as far as the room needs, its arrow on
/// the same side (UIKit `canOverlapSourceViewRect`). Only the sides in
/// [permittedArrowDirections] are tried (UIKit `permittedArrowDirections`,
/// every side by default).
///
/// Fidelity: the margins, the arrow's overlap and the sizes are UIKit's; its
/// side choice is fitted to placements. NEAR: a 375 point popover centered on
/// its source stands at 13.5 here, at 14 in UIKit.
///
/// Fitted to the iOS 27 simulator's placements: the order of the sides and
/// the pick among them (alerts passport, "Spec - action sheet popover"),
/// the side a popover that fits nowhere takes and where a squeezed popover
/// beside or below its source starts (popover passport, "Runtime check").
///
/// See also:
///
///  * [PopoverPlacement], what it returns.
///  * [GlassPopoverArrowDirection], the sides it tries.
PopoverPlacement placePopover({
  required Size size,
  required Rect source,
  required Size screen,
  EdgeInsets padding = EdgeInsets.zero,
  TextDirection textDirection = TextDirection.ltr,
  Set<GlassPopoverArrowDirection> permittedArrowDirections =
      GlassPopoverArrowDirection.any,
  bool canOverlapSource = false,
}) {
  assert(
    permittedArrowDirections.isNotEmpty,
    'at least one permitted arrow direction',
  );
  const margin = PopoverMotion.margin;
  final room = (
    left: margin + padding.left,
    right: screen.width - margin - padding.right,
    top: padding.top,
    bottom: screen.height - padding.bottom,
  );
  final candidates = textDirection == TextDirection.ltr
      ? const [
          GlassPopoverArrowDirection.down,
          GlassPopoverArrowDirection.up,
          GlassPopoverArrowDirection.left,
          GlassPopoverArrowDirection.right,
        ]
      : const [
          GlassPopoverArrowDirection.down,
          GlassPopoverArrowDirection.up,
          GlassPopoverArrowDirection.right,
          GlassPopoverArrowDirection.left,
        ];
  final edges = candidates.where(permittedArrowDirections.contains);
  return _leastShifted(edges, size, source, room) ??
      _mostKept(edges, size, source, room, overlap: canOverlapSource);
}

/// The room a popover may take: its sides, top and bottom on the screen.
typedef _Room = ({double left, double right, double top, double bottom});

// The popover on the edge, of [edges], that fits with the arrow on the
// source and moves it least: along its main axis, the one the arrow
// points along, by at most the arrow's length, and across it while the
// arrow keeps clear of the corners; null where none fits.
PopoverPlacement? _leastShifted(
  Iterable<GlassPopoverArrowDirection> edges,
  Size size,
  Rect source,
  _Room room,
) {
  const arrow = PopoverTuning.arrowLength;
  const clearance = PopoverTuning.arrowCornerClearance;
  PopoverPlacement? best;
  var bestShift = double.infinity;
  for (final edge in edges) {
    final vertical =
        edge == GlassPopoverArrowDirection.down ||
        edge == GlassPopoverArrowDirection.up;
    final double ideal;
    final double low;
    final double high;
    final double center;
    final double start;
    final double end;
    final double length;
    final double crossLength;
    if (vertical) {
      ideal = edge == GlassPopoverArrowDirection.down
          ? source.top - arrow - size.height
          : source.bottom + arrow;
      low = room.top;
      high = room.bottom;
      length = size.height;
      start = room.left;
      end = room.right;
      center = source.center.dx;
      crossLength = size.width;
    } else {
      ideal = edge == GlassPopoverArrowDirection.right
          ? source.left - arrow - size.width
          : source.right + arrow;
      low = room.left;
      high = room.right;
      length = size.width;
      start = room.top;
      end = room.bottom;
      center = source.center.dy;
      crossLength = size.height;
    }
    if (high - low < length || end - start < crossLength) continue;
    final main = ideal.clamp(low, high - length);
    final slide = (main - ideal).abs();
    if (slide > arrow) continue;
    final crossIdeal = center - crossLength / 2;
    final cross = crossIdeal.clamp(start, end - crossLength);
    if (center - cross < clearance ||
        cross + crossLength - center < clearance) {
      continue;
    }
    final shift = slide + (cross - crossIdeal).abs();
    if (shift < bestShift) {
      bestShift = shift;
      best = _placement(edge, size, main: main, cross: cross, center: center);
    }
  }
  return best;
}

// Where no edge holds the popover: the edge, of [edges], where the room
// keeps most of its area, from the source's edge above or below it and from
// its middle beside it; squeezed into that room, or at its own size over the
// source with [overlap].
PopoverPlacement _mostKept(
  Iterable<GlassPopoverArrowDirection> edges,
  Size size,
  Rect source,
  _Room room, {
  required bool overlap,
}) {
  const arrow = PopoverTuning.arrowLength;
  const clearance = PopoverTuning.arrowCornerClearance;
  final (:left, :right, :top, :bottom) = room;
  final wide = math.min(size.width, math.max<double>(0, right - left));
  final tall = math.min(size.height, math.max<double>(0, bottom - top));
  // Where the popover starts toward its edge and the room it has there.
  (double, double) reach(GlassPopoverArrowDirection edge) => switch (edge) {
    GlassPopoverArrowDirection.down => (
      source.top - arrow,
      source.top - arrow - top,
    ),
    GlassPopoverArrowDirection.up => (
      source.bottom + arrow,
      bottom - source.bottom - arrow,
    ),
    GlassPopoverArrowDirection.left => (
      source.center.dx + arrow,
      right - source.center.dx - arrow,
    ),
    GlassPopoverArrowDirection.right => (
      source.center.dx - arrow,
      source.center.dx - arrow - left,
    ),
  };
  bool vertical(GlassPopoverArrowDirection edge) =>
      edge == GlassPopoverArrowDirection.down ||
      edge == GlassPopoverArrowDirection.up;
  Size kept(GlassPopoverArrowDirection edge) {
    final room = math.max<double>(0, reach(edge).$2);
    return vertical(edge)
        ? Size(wide, math.min(size.height, room))
        : Size(math.min(size.width, room), tall);
  }

  var edge = edges.first;
  var most = -1.0;
  for (final candidate in edges) {
    final area = kept(candidate);
    if (area.width * area.height > most) {
      most = area.width * area.height;
      edge = candidate;
    }
  }
  final shown = overlap ? Size(wide, tall) : kept(edge);
  final start = reach(edge).$1;
  final double main;
  final double cross;
  final double center;
  if (vertical(edge)) {
    final y = edge == GlassPopoverArrowDirection.down
        ? start - shown.height
        : start;
    main = y.clamp(top, math.max(top, bottom - shown.height)).toDouble();
    cross = (source.center.dx - shown.width / 2)
        .clamp(left, math.max(left, right - shown.width))
        .toDouble();
    final inset = math.min(clearance, shown.width / 2);
    center = source.center.dx.clamp(cross + inset, cross + shown.width - inset);
  } else {
    final x = edge == GlassPopoverArrowDirection.right
        ? start - shown.width
        : start;
    main = x.clamp(left, math.max(left, right - shown.width)).toDouble();
    cross = (source.center.dy - shown.height / 2)
        .clamp(top, math.max(top, bottom - shown.height))
        .toDouble();
    final inset = math.min(clearance, shown.height / 2);
    center = source.center.dy.clamp(
      cross + inset,
      cross + shown.height - inset,
    );
  }
  return _placement(edge, shown, main: main, cross: cross, center: center);
}

// A popover of [size] on [edge]: [main] along the axis the arrow points,
// [cross] across it, the arrow centered at [center].
PopoverPlacement _placement(
  GlassPopoverArrowDirection edge,
  Size size, {
  required double main,
  required double cross,
  required double center,
}) {
  final vertical =
      edge == GlassPopoverArrowDirection.down ||
      edge == GlassPopoverArrowDirection.up;
  final content = vertical
      ? Rect.fromLTWH(cross, main, size.width, size.height)
      : Rect.fromLTWH(main, cross, size.width, size.height);
  return PopoverPlacement(
    content: content,
    arrowDirection: edge,
    arrowCenter: center,
  );
}
