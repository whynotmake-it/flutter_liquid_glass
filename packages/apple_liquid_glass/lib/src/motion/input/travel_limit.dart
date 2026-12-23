import 'package:apple_liquid_glass/src/motion/input/interaction_input.dart';
import 'package:apple_liquid_glass/src/motion/input/press_reach.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// How far a finger may stray from where a tap or a long press started and
/// still count for it.
///
/// UIKit: `UILongPressGestureRecognizer.allowableMovement`, and how far a
/// tap's finger may move. Flutter: a recognizer's slop tolerance, such as
/// `LongPressGestureRecognizer.postAcceptSlopTolerance`.
///
/// See also:
///
///  * `TapInteraction.slop` and `LongPressInteraction.allowableMovement`,
///    which take one.
///  * [PressReach], where the [reach] limit holds a finger.
@immutable
final class const TravelLimit._({
  final double? _distance,
  final bool _byReach = false,
}) {
  /// A finger may travel [distance] logical pixels.
  const TravelLimit.distance(double distance) : this._(distance: distance);

  /// The touch's own slop ([PointerDownInput.tapSlop]).
  static const TravelLimit touchSlop = TravelLimit._();

  /// As far as the region holds a press: the finger strays once it leaves
  /// the touch's [PointerDownInput.reach] around the region's box, where a
  /// `PressInteraction` drops its highlight, however far it travelled.
  static const TravelLimit reach = TravelLimit._(byReach: true);

  /// Whether a finger at [position] has strayed past the limit from
  /// [origin], for the touch that started with [down], while the region's
  /// box is [regionBox].
  bool strays(
    PointerDownInput down, {
    required Offset origin,
    required Offset position,
    required Rect regionBox,
  }) {
    if (_byReach) return !down.reach.contains(regionBox, position);
    return (position - origin).distance > (_distance ?? down.tapSlop);
  }

  @override
  bool operator ==(Object other) =>
      other is TravelLimit &&
      other._distance == _distance &&
      other._byReach == _byReach;

  @override
  int get hashCode => Object.hash(_distance, _byReach);

  @override
  String toString() => switch ((_distance, _byReach)) {
    (_, true) => 'TravelLimit.reach',
    (final distance?, _) => 'TravelLimit.distance($distance)',
    (null, _) => 'TravelLimit.touchSlop',
  };
}
