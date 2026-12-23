import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

/// Where a press counts: the area a region takes a finger in, and how far
/// beyond its body the finger may stray and still count as inside.
///
/// UIKit: a control's hit area and `UIControl`'s touch-inside test.
///
/// See also:
///
///  * `PressInteraction`, which highlights while the finger is inside.
///  * `InputRegion.reach`, where a region takes pointers.
@immutable
final class const PressReach({
  /// The smallest area that takes a finger, centred on the body, or null
  /// for the body.
  final Size? minimumHit,

  /// How far outside the body, in logical pixels, a finger still counts as
  /// inside.
  final double holdMargin = 0,
}) {
  /// Creates a reach that takes a finger in the body grown to at least
  /// [minimumHit] and holds it within [holdMargin] of the body.
  this;

  /// The body alone: it takes and holds a finger only inside itself.
  static const PressReach box = PressReach();

  /// The opacity below which painted content takes no press: a zone fading
  /// in starts to take input at it, a zone fading out stops, and content
  /// that moves takes no touch while drawn fainter.
  ///
  /// UIKit: `UIView.hitTest(_:with:)` skips a view with an alpha below it.
  ///
  /// Measured.
  static const double minimumOpacity = 0.01;

  /// The area a press on [body] starts in: [body] grown about its centre to
  /// at least [minimumHit].
  Rect hitRect(Rect body) {
    final minimum = minimumHit;
    if (minimum == null) return body;
    return Rect.fromCenter(
      center: body.center,
      width: math.max(body.width, minimum.width),
      height: math.max(body.height, minimum.height),
    );
  }

  /// Where a press at [position] hits what lies in [body]: [position] in
  /// [body], the nearest point of [body] elsewhere in [hitRect], and null
  /// outside it.
  Offset? hitPoint(Rect body, Offset position) {
    if (body.contains(position)) return position;
    if (!hitRect(body).contains(position)) return null;
    return Offset(
      position.dx.clamp(
        body.left,
        math.max(body.left, body.right - precisionErrorTolerance),
      ),
      position.dy.clamp(
        body.top,
        math.max(body.top, body.bottom - precisionErrorTolerance),
      ),
    );
  }

  /// Whether a finger at [position] counts as inside [body]: in [hitRect], or
  /// within [holdMargin] of [body].
  ///
  /// Edges count as `CGRectContainsPoint` counts them: the right and bottom
  /// ones are out.
  bool contains(Rect body, Offset position) =>
      hitRect(body).contains(position) ||
      body.inflate(holdMargin).contains(position);

  @override
  bool operator ==(Object other) =>
      other is PressReach &&
      other.minimumHit == minimumHit &&
      other.holdMargin == holdMargin;

  @override
  int get hashCode => Object.hash(minimumHit, holdMargin);

  @override
  String toString() =>
      'PressReach(minimumHit: $minimumHit, holdMargin: $holdMargin)';
}
