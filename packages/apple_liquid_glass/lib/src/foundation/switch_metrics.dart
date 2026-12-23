import 'dart:ui';

import 'package:flutter/foundation.dart';

/// The geometry of a switch: its track, the thumb at rest and lifted, and
/// the thumb's inset; iOS's by default.
///
/// A design system of another size gives a raw switch its own: the thumb
/// travels its track's width, and the drag's dead zone, flip distance and
/// rubber band scale with that travel, so the motion keeps its feel in the
/// other box. The springs are times and do not scale.
///
/// See also:
///
///  * `GlassSwitch`, the widget drawn at it.
///  * `SwitchMotion`, which moves the thumb over it.
@immutable
final class const GlassSwitchMetrics({
  /// The track, the switch's box.
  required final Size trackSize,

  /// The space between the resting thumb and the track's ends.
  required final double inset,

  /// The resting thumb.
  required final Size thumbSize,

  /// The thumb lifted under a finger.
  required final Size liftedThumbSize,
}) with Diagnosticable {
  /// Describes a switch's geometry.
  this;

  /// iOS 27's `UISwitch`: a 63 x 28 track and a 37 x 24 thumb 2 points in,
  /// lifted to 58 x 38.33.
  ///
  /// Measured on an iPhone 16 Pro (switch passport, "Spec").
  static const ios = GlassSwitchMetrics(
    trackSize: Size(63, 28),
    inset: 2,
    thumbSize: Size(37, 24),
    liftedThumbSize: Size(58, 38.33),
  );

  /// How far the thumb travels between off and on: the track's width less
  /// the thumb's and both insets, 22 on iOS.
  double get travel => trackSize.width - thumbSize.width - 2 * inset;

  /// The scale of the drag's distances against iOS's: this travel over
  /// iOS's.
  double get scale => travel / ios.travel;

  /// These metrics with the given fields replaced.
  GlassSwitchMetrics copyWith({
    Size? trackSize,
    double? inset,
    Size? thumbSize,
    Size? liftedThumbSize,
  }) => GlassSwitchMetrics(
    trackSize: trackSize ?? this.trackSize,
    inset: inset ?? this.inset,
    thumbSize: thumbSize ?? this.thumbSize,
    liftedThumbSize: liftedThumbSize ?? this.liftedThumbSize,
  );

  /// The metrics between [a] and [b] at [t]; a null end jumps to the other
  /// at the middle.
  static GlassSwitchMetrics? lerp(
    GlassSwitchMetrics? a,
    GlassSwitchMetrics? b,
    double t,
  ) {
    if (identical(a, b)) return a;
    if (a == null || b == null) return t < 0.5 ? a : b;
    return GlassSwitchMetrics(
      trackSize: Size.lerp(a.trackSize, b.trackSize, t)!,
      inset: lerpDouble(a.inset, b.inset, t)!,
      thumbSize: Size.lerp(a.thumbSize, b.thumbSize, t)!,
      liftedThumbSize: Size.lerp(a.liftedThumbSize, b.liftedThumbSize, t)!,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<Size>('trackSize', trackSize))
      ..add(DoubleProperty('inset', inset))
      ..add(DiagnosticsProperty<Size>('thumbSize', thumbSize))
      ..add(DiagnosticsProperty<Size>('liftedThumbSize', liftedThumbSize));
  }

  @override
  bool operator ==(Object other) =>
      other is GlassSwitchMetrics &&
      other.trackSize == trackSize &&
      other.inset == inset &&
      other.thumbSize == thumbSize &&
      other.liftedThumbSize == liftedThumbSize;

  @override
  int get hashCode => Object.hash(trackSize, inset, thumbSize, liftedThumbSize);
}
