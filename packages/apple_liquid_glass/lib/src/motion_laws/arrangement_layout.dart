import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// One of the two children of an arrangement.
///
/// UIKit: `UIArrangementViewController.ViewPlacement`.
enum GlassArrangementPlacement() {
  /// The child that leads, on top in an overlay, and survives a collapse
  /// unless the secondary has the higher layout priority.
  primary,

  /// The other child.
  secondary,
}

/// What a child of an arrangement is: which of the two, whether it shows,
/// and whether it is drawn over the other.
///
/// UIKit: `UIArrangementViewController.ViewState`, its `isHidden` and
/// `zIndex`.
///
/// See also:
///
///  * `GlassArrangement.maybeStateOf`, which reads the state of the child
///    around a context.
///  * [resolveGlassArrangement], which places the children by the same rule.
@immutable
final class const GlassArrangementState({
  /// Which of the two children it is.
  required final GlassArrangementPlacement placement,

  /// Whether the child shows: false for the child a collapsed split hides.
  required final bool shown,

  /// Whether the child is drawn over the other: an overlay's primary.
  required final bool onTop,
}) with Diagnosticable {
  /// The state of the child at [placement].
  this;

  @override
  bool operator ==(Object other) =>
      other is GlassArrangementState &&
      other.placement == placement &&
      other.shown == shown &&
      other.onTop == onTop;

  @override
  int get hashCode => Object.hash(placement, shown, onTop);

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<GlassArrangementPlacement>('placement', placement))
      ..add(FlagProperty('shown', value: shown, ifFalse: 'hidden'))
      ..add(FlagProperty('onTop', value: onTop, ifTrue: 'on top'));
  }
}

/// A length of a child along an axis of its arrangement.
///
/// UIKit: `UISplitArrangement.Dimension`.
///
/// See also:
///
///  * [GlassDimensionRange], the bounds built from them.
///  * [GlassSplitProperties], how a child takes its share.
@immutable
sealed class const GlassDimension() {
  /// [fraction] of the arrangement's length along the axis.
  const factory GlassDimension.fractional(double fraction) = _Fractional;

  /// [points] long.
  const factory GlassDimension.absolute(double points) = _Absolute;

  /// The arrangement's own choice: equal halves where it splits.
  static const GlassDimension automatic = _Automatic();

  /// The child's own size along the axis, its intrinsic width or height.
  static const GlassDimension intrinsic = _Intrinsic();

  // The length in [extent], [intrinsic] the child's own, or null where the
  // dimension leaves it to the arrangement.
  double? _resolve(double extent, double Function() intrinsic);
}

final class const _Automatic() extends GlassDimension {
  @override
  double? _resolve(double extent, double Function() intrinsic) => null;
}

final class const _Intrinsic() extends GlassDimension {
  @override
  double? _resolve(double extent, double Function() intrinsic) => intrinsic();
}

final class const _Fractional(final double fraction) extends GlassDimension {
  @override
  double? _resolve(double extent, double Function() intrinsic) =>
      extent * fraction;

  @override
  bool operator ==(Object other) =>
      other is _Fractional && other.fraction == fraction;

  @override
  int get hashCode => fraction.hashCode;
}

final class const _Absolute(final double points) extends GlassDimension {
  @override
  double? _resolve(double extent, double Function() intrinsic) => points;

  @override
  bool operator ==(Object other) =>
      other is _Absolute && other.points == points;

  @override
  int get hashCode => points.hashCode;
}

/// The least, preferred and most length of a child along an axis: the
/// preferred length, held to the most and then to the least, the least
/// winning.
///
/// UIKit: `UISplitArrangement.DimensionRange`.
///
/// See also:
///
///  * [GlassDimension], one of its bounds.
///  * [GlassSplitProperties], which holds a range per axis.
@immutable
final class const GlassDimensionRange({
  /// The least length.
  final GlassDimension minimum = GlassDimension.automatic,

  /// The length the child asks for.
  final GlassDimension preferred = GlassDimension.automatic,

  /// The most length.
  final GlassDimension maximum = GlassDimension.automatic,
}) {
  /// A range; every bound automatic by default.
  this;

  // The length in [extent], or null where the range leaves it to the
  // arrangement.
  double? _resolve(double extent, double Function() intrinsic) {
    final preferred = this.preferred._resolve(extent, intrinsic);
    final maximum = this.maximum._resolve(extent, intrinsic);
    final minimum = this.minimum._resolve(extent, intrinsic);
    if (preferred == null && maximum == null && minimum == null) return null;
    var length = preferred ?? extent / 2;
    if (maximum != null) length = math.min(length, maximum);
    if (minimum != null) length = math.max(length, minimum);
    return length.clamp(0.0, extent);
  }

  @override
  bool operator ==(Object other) =>
      other is GlassDimensionRange &&
      other.minimum == minimum &&
      other.preferred == preferred &&
      other.maximum == maximum;

  @override
  int get hashCode => Object.hash(minimum, preferred, maximum);

  @override
  String toString() =>
      'GlassDimensionRange(minimum: $minimum, preferred: $preferred, '
      'maximum: $maximum)';
}

/// How a child of a split arrangement takes its share.
///
/// UIKit: `UISplitArrangement.ViewProperties`.
///
/// See also:
///
///  * [GlassSplitArrangement], whose children take them.
///  * [GlassDimensionRange], the width and height they hold.
@immutable
final class const GlassSplitProperties({
  /// The child's width where the children stand side by side.
  final GlassDimensionRange width = const GlassDimensionRange(),

  /// The child's height where the children stack.
  final GlassDimensionRange height = const GlassDimensionRange(),

  /// Which child stays where a split that lays its children side by side has a
  /// compact width and shows only one: the secondary if its priority is the
  /// higher, else the primary.
  ///
  /// A split that only stacks its children shows its primary alone in a regular
  /// width, whatever the priorities.
  final double layoutPriority = 0,
}) {
  /// The properties; the arrangement's own choices by default.
  this;

  @override
  bool operator ==(Object other) =>
      other is GlassSplitProperties &&
      other.width == width &&
      other.height == height &&
      other.layoutPriority == layoutPriority;

  @override
  int get hashCode => Object.hash(width, height, layoutPriority);

  @override
  String toString() => 'GlassSplitProperties($width, $height, $layoutPriority)';
}

/// How an arrangement places its two children.
///
/// UIKit: `UIArrangementViewController.Arrangement`.
///
/// See also:
///
///  * [resolveGlassArrangement], which places the children.
@immutable
sealed class const GlassArrangementLayout() {
  /// The children side by side, or stacked, as UIKit's split arrangement places
  /// them by its [axes] and the window's horizontal size class: along the
  /// horizontal axis a regular width stands them side by side, the primary
  /// leading, and a compact one shows only the child of the higher layout
  /// priority, the primary on a tie; along the vertical axis alone a compact
  /// width stacks them, the primary on top, and a regular one shows only the
  /// primary.
  ///
  /// Both axes split as the horizontal one.
  const factory GlassArrangementLayout.split({
    Set<Axis> axes,
    GlassSplitProperties primary,
    GlassSplitProperties secondary,
  }) = GlassSplitArrangement;

  /// Both children over the whole arrangement, the primary on top, as
  /// UIKit's overlay arrangement places them.
  const factory GlassArrangementLayout.overlay() = GlassOverlayArrangement;
}

/// [GlassArrangementLayout.split].
final class const GlassSplitArrangement({
  /// The axes the children may split along.
  final Set<Axis> axes = const {Axis.horizontal},

  /// How the primary takes its share.
  final GlassSplitProperties primary = const GlassSplitProperties(),

  /// How the secondary takes its share.
  final GlassSplitProperties secondary = const GlassSplitProperties(),
}) extends GlassArrangementLayout {
  /// Creates the split.
  this;

  @override
  bool operator ==(Object other) =>
      other is GlassSplitArrangement &&
      setEquals(other.axes, axes) &&
      other.primary == primary &&
      other.secondary == secondary;

  @override
  int get hashCode =>
      Object.hash(Object.hashAllUnordered(axes), primary, secondary);

  @override
  String toString() =>
      'GlassArrangementLayout.split(axes: $axes, primary: $primary, '
      'secondary: $secondary)';
}

/// [GlassArrangementLayout.overlay].
final class const GlassOverlayArrangement() extends GlassArrangementLayout {
  /// Creates the overlay.
  this;

  @override
  bool operator ==(Object other) => other is GlassOverlayArrangement;

  @override
  int get hashCode => (GlassOverlayArrangement).hashCode;

  @override
  String toString() => 'GlassArrangementLayout.overlay()';
}

/// Where an arrangement puts its children.
///
/// See also:
///
///  * [resolveGlassArrangement], which returns them.
@immutable
final class const GlassArrangementFrames({
  /// The primary child's frame, or null where the arrangement hides it.
  required final Rect? primary,

  /// The secondary child's frame, or null where the arrangement hides it.
  required final Rect? secondary,

  /// Whether the primary child is drawn over the secondary.
  required final bool primaryOnTop,
}) {
  /// Creates the frames.
  this;

  @override
  bool operator ==(Object other) =>
      other is GlassArrangementFrames &&
      other.primary == primary &&
      other.secondary == secondary &&
      other.primaryOnTop == primaryOnTop;

  @override
  int get hashCode => Object.hash(primary, secondary, primaryOnTop);

  @override
  String toString() =>
      'GlassArrangementFrames($primary, $secondary, '
      'primaryOnTop: $primaryOnTop)';
}

/// The frames of [layout]'s children in an arrangement of [size], under a
/// regular horizontal size class when [regularWidth], mirrored when
/// [textDirection] is right-to-left;
/// [intrinsic] answers a child's own length along an axis.
///
/// An automatic split takes equal halves; a fraction is of the arrangement, an
/// absolute length is in points, and the minimum wins over the preferred
/// length, the maximum clamping it.
///
/// Measured on the iOS 27.2 simulator (arrangement passport, "Split,
/// horizontal axis, regular width").
///
/// See also:
///
///  * [GlassArrangementLayout], the layout it resolves.
///  * [GlassArrangementFrames], what it returns.
GlassArrangementFrames resolveGlassArrangement(
  GlassArrangementLayout layout, {
  required Size size,
  required bool regularWidth,
  TextDirection textDirection = TextDirection.ltr,
  double Function(GlassArrangementPlacement placement, Axis axis)? intrinsic,
}) {
  final states = glassArrangementStates(layout, regularWidth: regularWidth);
  final onTop = states.primary.onTop;
  if ((layout, states.splitAxis) case (
    GlassSplitArrangement(:final primary, :final secondary),
    final axis?,
  )) {
    final horizontal = axis == Axis.horizontal;
    final extent = horizontal ? size.width : size.height;
    double own(GlassArrangementPlacement placement) =>
        intrinsic?.call(placement, axis) ?? 0;
    GlassDimensionRange range(GlassSplitProperties properties) =>
        horizontal ? properties.width : properties.height;
    final lead =
        range(primary)._resolve(
          extent,
          () => own(GlassArrangementPlacement.primary),
        ) ??
        switch (range(secondary)._resolve(
          extent,
          () => own(GlassArrangementPlacement.secondary),
        )) {
          final trail? => extent - trail,
          null => extent / 2,
        };
    if (!horizontal) {
      return GlassArrangementFrames(
        primary: Rect.fromLTWH(0, 0, size.width, lead),
        secondary: Rect.fromLTWH(0, lead, size.width, size.height - lead),
        primaryOnTop: onTop,
      );
    }
    return textDirection == TextDirection.rtl
        ? GlassArrangementFrames(
            primary: Rect.fromLTWH(size.width - lead, 0, lead, size.height),
            secondary: Rect.fromLTWH(0, 0, size.width - lead, size.height),
            primaryOnTop: onTop,
          )
        : GlassArrangementFrames(
            primary: Rect.fromLTWH(0, 0, lead, size.height),
            secondary: Rect.fromLTWH(lead, 0, size.width - lead, size.height),
            primaryOnTop: onTop,
          );
  }
  final whole = Offset.zero & size;
  return GlassArrangementFrames(
    primary: states.primary.shown ? whole : null,
    secondary: states.secondary.shown ? whole : null,
    primaryOnTop: onTop,
  );
}

/// The part of [resolveGlassArrangement] that holds at any size: the state
/// of each child of [layout] under a regular horizontal size class when
/// [regularWidth], and the axis the two stand along, or null where one
/// shows alone or both over the whole arrangement.
@internal
({
  GlassArrangementState primary,
  GlassArrangementState secondary,
  Axis? splitAxis,
})
glassArrangementStates(
  GlassArrangementLayout layout, {
  required bool regularWidth,
}) {
  var primaryShown = true;
  var secondaryShown = true;
  var primaryOnTop = false;
  Axis? splitAxis;
  switch (layout) {
    case GlassOverlayArrangement():
      primaryOnTop = true;
    case GlassSplitArrangement(:final axes, :final primary, :final secondary):
      final horizontal = axes.contains(Axis.horizontal);
      if (horizontal ? regularWidth : !regularWidth) {
        splitAxis = horizontal ? Axis.horizontal : Axis.vertical;
      } else {
        final secondaryWins =
            horizontal && secondary.layoutPriority > primary.layoutPriority;
        primaryShown = !secondaryWins;
        secondaryShown = secondaryWins;
      }
  }
  return (
    primary: GlassArrangementState(
      placement: GlassArrangementPlacement.primary,
      shown: primaryShown,
      onTop: primaryOnTop,
    ),
    secondary: GlassArrangementState(
      placement: GlassArrangementPlacement.secondary,
      shown: secondaryShown,
      onTop: false,
    ),
    splitAxis: splitAxis,
  );
}
