import 'package:apple_liquid_glass/src/motion_laws/bar_layout.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Where one item of a bar sits in a [GlassBarCapsuleLayout].
@immutable
class const GlassBarItemLayout(
  /// The identity of the item across layouts.
  final Object id,

  /// The item's box in the bar's coordinates.
  final Rect rect,
) {
  /// Creates an item layout.
  this;

  @override
  bool operator ==(Object other) =>
      other is GlassBarItemLayout && other.id == id && other.rect == rect;

  @override
  int get hashCode => Object.hash(id, rect);

  @override
  String toString() => 'GlassBarItemLayout($id, $rect)';
}

/// One glass capsule of a bar layout: a group of items that share one piece
/// of glass, as [layoutGlassBar] lays them out.
///
/// An app that draws its own bar can stand a `GlassIsland` per item at its
/// slice of the capsule, with the capsule's [id] as the islands' `union`.
@immutable
class const GlassBarCapsuleLayout(
  /// The identity of the capsule across layouts.
  final Object id,

  /// The capsule's box in the bar's coordinates.
  final Rect rect, {

  /// The items in the capsule, in the bar's coordinates.
  final List<GlassBarItemLayout> items = const [],

  /// The side of the bar the capsule belongs to, such as its leading or
  /// trailing groups; null puts every such capsule on one side.
  ///
  /// A capsule changes only into a capsule of its own segment: an [id]
  /// found in another segment is a new capsule, and a newborn grows out of
  /// a capsule of its segment that stays only. When a segment keeps no
  /// capsule through the change, its capsules appear and leave in place.
  final Object? segment,

  /// Whether the capsule has no identity of its own, as a group without an
  /// id: it then continues the capsule without one of its segment whose
  /// center lies nearest, as UIKit's bar groups carry no identity across a
  /// push.
  ///
  /// Measured on an iPhone 16 Pro (bars passport, "Spec - the birth and
  /// death law").
  final bool anonymous = false,
}) {
  /// Creates a capsule layout.
  this;

  @override
  bool operator ==(Object other) =>
      other is GlassBarCapsuleLayout &&
      other.id == id &&
      other.rect == rect &&
      listEquals(other.items, items) &&
      other.segment == segment &&
      other.anonymous == anonymous;

  @override
  int get hashCode =>
      Object.hash(id, rect, Object.hashAll(items), segment, anonymous);

  @override
  String toString() =>
      'GlassBarCapsuleLayout($id, $rect, items: $items, segment: $segment, '
      'anonymous: $anonymous)';
}

/// A capsule of a bar's items' motion in one frame: where its items stand
/// and swell, not the glass the bar draws.
@internal
@immutable
class const BarCapsuleFrame(
  /// The identity of the capsule.
  final Object id,

  /// The capsule's box, swell included.
  final Rect rect, {

  /// Whether the capsule is on its way out.
  required final bool leaving,

  /// The segment of the capsule's layout.
  final Object? segment,

  /// How present the capsule's glass is, 0 to 1.
  final double opacity = 1,

  /// Whether the capsule appears or leaves in place: UIKit draws it in a
  /// glass container of its own, so it never fuses with the other
  /// capsules of the bar.
  final bool apart = false,
}) {
  /// Creates a frame.
  this;
}

/// An item of a bar in one frame.
@internal
@immutable
class const BarItemFrame(
  /// The identity of the item.
  final Object id, {

  /// The center of the item.
  required final Offset center,

  /// The item's laid-out size; [scale] applies on top.
  required final Size size,

  /// The size the item's box stands at now: [size], but while a change
  /// resizes the box, as it does a field that fills its capsule.
  required final Size drawn,

  /// The scale the item is drawn at.
  required final double scale,

  /// How present the item is, 0 gone and 1 fully there; UIKit draws it at
  /// this opacity.
  required final double presence,

  /// The blur the item is drawn with, in logical pixels.
  required final double blur,

  /// Whether the item is on its way out.
  required final bool leaving,
}) {
  /// Creates a frame.
  this;

  /// This frame with its [center] moved by [offset], for a box whose
  /// origin is not the bar's.
  BarItemFrame movedBy(Offset offset) => BarItemFrame(
    id,
    center: center + offset,
    size: size,
    drawn: drawn,
    scale: scale,
    presence: presence,
    blur: blur,
    leaving: leaving,
  );
}

/// The identity a capsule on its way out takes when a capsule of the new
/// layout carries the id it had.
@internal
class GlassBarDepartedId(
  /// The id the capsule had.
  final Object id,
) {
  /// Wraps the [id] a leaving capsule had.
  this;

  @override
  String toString() => 'GlassBarDepartedId($id)';
}
