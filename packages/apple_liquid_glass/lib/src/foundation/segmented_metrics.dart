import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

/// The geometry of a segmented control: its height, the gap between its
/// track and the resting lens, and the padding a segment sized by its
/// content gives its item; iOS's by default.
///
/// A design system of another size gives a raw selector its own. The lens
/// rests by it and lifts over its segment by iOS's points, 24 wider and 16
/// taller; its rubber band, the finger's distances (the 70 points a release
/// may stray) and the springs keep iOS's values.
///
/// See also:
///
///  * `SegmentedSelectorLayout`, the layout that reads it.
///  * `GlassSegmentedControl`, the widget drawn at it.
@immutable
final class const GlassSegmentedMetrics({
  /// The height of the control.
  required final double height,

  /// The gap between the track and its resting lens.
  required final double inset,

  /// The padding on each side of a segment's item when segments size by
  /// content.
  required final double padding,
}) with Diagnosticable {
  /// Describes a segmented control's geometry.
  this;

  /// iOS 27's `UISegmentedControl`: 32 points tall with the lens 2 points
  /// in, and 9.15 points a side around a segment's label when segments size
  /// by content (UIKit pads a label by 9; the rest covers Flutter's label
  /// widths).
  ///
  /// Fitted to a device's content-sized rows: the padding. Measured: the height
  /// and the inset (segmented-control passport, "Spec").
  static const ios = GlassSegmentedMetrics(height: 32, inset: 2, padding: 9.15);

  /// The height of the resting lens.
  double get lensHeight => height - 2 * inset;

  /// What a segment of an item [item] wide claims: the item and its padding
  /// a side, at least the height.
  double claim(double item) => math.max(height, item + 2 * padding);

  /// These metrics with the given fields replaced.
  GlassSegmentedMetrics copyWith({
    double? height,
    double? inset,
    double? padding,
  }) => GlassSegmentedMetrics(
    height: height ?? this.height,
    inset: inset ?? this.inset,
    padding: padding ?? this.padding,
  );

  /// The metrics between [a] and [b] at [t]; a null end jumps to the other
  /// at the middle.
  static GlassSegmentedMetrics? lerp(
    GlassSegmentedMetrics? a,
    GlassSegmentedMetrics? b,
    double t,
  ) {
    if (identical(a, b)) return a;
    if (a == null || b == null) return t < 0.5 ? a : b;
    return GlassSegmentedMetrics(
      height: lerpDouble(a.height, b.height, t)!,
      inset: lerpDouble(a.inset, b.inset, t)!,
      padding: lerpDouble(a.padding, b.padding, t)!,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('height', height))
      ..add(DoubleProperty('inset', inset))
      ..add(DoubleProperty('padding', padding));
  }

  @override
  bool operator ==(Object other) =>
      other is GlassSegmentedMetrics &&
      other.height == height &&
      other.inset == inset &&
      other.padding == padding;

  @override
  int get hashCode => Object.hash(height, inset, padding);
}
