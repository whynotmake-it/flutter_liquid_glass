import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

/// The geometry of a slider: its box, its track, the thumb at rest and
/// lifted, and its tick marks; iOS's by default.
///
/// A design system of another size gives a raw slider its own: the thumb
/// travels the track less its own width, the ticks sit under the thumb's
/// stops, and the rubber band past an end scales with the thumb's height,
/// so the motion keeps its feel in the other box. The finger's distances
/// (the pan's slop, the reach around the thumb, the projection that picks a
/// stop) belong to the finger and do not scale, nor do the springs and the
/// glide, which are times.
///
/// See also:
///
///  * `SliderMotion`, which moves the thumb over it.
///  * `GlassSlider`, the widget drawn at it.
@immutable
final class const GlassSliderMetrics({
  /// The height of the slider's box; the track runs through its middle.
  required final double height,

  /// The height of the resting track.
  required final double trackHeight,

  /// The height of the track of a slider that draws no thumb.
  required final double thumblessTrackHeight,

  /// The height the track of a slider that draws no thumb grows to under a
  /// finger.
  required final double pressedThumblessTrackHeight,

  /// The resting thumb.
  required final Size thumbSize,

  /// The thumb lifted under a finger.
  required final Size liftedThumbSize,

  /// The diameter of a tick mark.
  required final double tickSize,

  /// How far below the track's center the tick centers sit.
  required final double tickOffset,
}) with Diagnosticable {
  /// Describes a slider's geometry.
  this;

  /// iOS 27's `UISlider`: a 34 point box, a 6 point track (7 without a thumb,
  /// radius 3.5, 16.8 while pressed), a 37 x 24 thumb lifted to 57.35 x 37.2
  /// and 3 point ticks 8.5 below the track's center.
  ///
  /// Measured on an iPhone 16 Pro and the simulator (slider passport, "Spec"
  /// and "Thumbless and default drag mapping, overdrag stretch"). Source not
  /// recorded: the box's height.
  static const ios = GlassSliderMetrics(
    height: 34,
    trackHeight: 6,
    thumblessTrackHeight: 7,
    pressedThumblessTrackHeight: 16.8,
    thumbSize: Size(37, 24),
    liftedThumbSize: Size(57.35, 37.2),
    tickSize: 3,
    tickOffset: 8.5,
  );

  /// The scale of the visual distances against iOS's: this thumb's height
  /// over iOS's.
  double get scale => thumbSize.height / ios.thumbSize.height;

  /// The distance of the first tick center from the track's start: half a
  /// point, scaled, before the thumb's center at the first stop, 18 on iOS.
  ///
  /// Measured (slider passport, "Spec").
  double get tickInset => thumbSize.width / 2 - 0.5 * scale;

  /// The tick centers along the unstretched track of a slider [width] wide
  /// with [ticks] stops, spaced by the thumb's travel; empty with fewer
  /// than two.
  List<double> tickCenters(double width, int ticks) {
    if (ticks < 2) return const [];
    final travel = travelIn(width);
    return [
      for (var i = 0; i < ticks; i++) tickInset + i * travel / (ticks - 1),
    ];
  }

  /// How far the thumb center travels between the ends of a slider [width]
  /// wide.
  double travelIn(double width) => math.max(0, width - thumbSize.width);

  /// Where the resting thumb's center stands along a slider [width] wide
  /// that shows [position], 0 at its start to 1 at its end.
  double thumbCenterAt(double width, double position) =>
      thumbSize.width / 2 + position * travelIn(width);

  /// These metrics with the given fields replaced.
  GlassSliderMetrics copyWith({
    double? height,
    double? trackHeight,
    double? thumblessTrackHeight,
    double? pressedThumblessTrackHeight,
    Size? thumbSize,
    Size? liftedThumbSize,
    double? tickSize,
    double? tickOffset,
  }) => GlassSliderMetrics(
    height: height ?? this.height,
    trackHeight: trackHeight ?? this.trackHeight,
    thumblessTrackHeight: thumblessTrackHeight ?? this.thumblessTrackHeight,
    pressedThumblessTrackHeight:
        pressedThumblessTrackHeight ?? this.pressedThumblessTrackHeight,
    thumbSize: thumbSize ?? this.thumbSize,
    liftedThumbSize: liftedThumbSize ?? this.liftedThumbSize,
    tickSize: tickSize ?? this.tickSize,
    tickOffset: tickOffset ?? this.tickOffset,
  );

  /// The metrics between [a] and [b] at [t]; a null end jumps to the other
  /// at the middle.
  static GlassSliderMetrics? lerp(
    GlassSliderMetrics? a,
    GlassSliderMetrics? b,
    double t,
  ) {
    if (identical(a, b)) return a;
    if (a == null || b == null) return t < 0.5 ? a : b;
    return GlassSliderMetrics(
      height: lerpDouble(a.height, b.height, t)!,
      trackHeight: lerpDouble(a.trackHeight, b.trackHeight, t)!,
      thumblessTrackHeight: lerpDouble(
        a.thumblessTrackHeight,
        b.thumblessTrackHeight,
        t,
      )!,
      pressedThumblessTrackHeight: lerpDouble(
        a.pressedThumblessTrackHeight,
        b.pressedThumblessTrackHeight,
        t,
      )!,
      thumbSize: Size.lerp(a.thumbSize, b.thumbSize, t)!,
      liftedThumbSize: Size.lerp(a.liftedThumbSize, b.liftedThumbSize, t)!,
      tickSize: lerpDouble(a.tickSize, b.tickSize, t)!,
      tickOffset: lerpDouble(a.tickOffset, b.tickOffset, t)!,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('height', height))
      ..add(DoubleProperty('trackHeight', trackHeight))
      ..add(DoubleProperty('thumblessTrackHeight', thumblessTrackHeight))
      ..add(
        DoubleProperty(
          'pressedThumblessTrackHeight',
          pressedThumblessTrackHeight,
        ),
      )
      ..add(DiagnosticsProperty<Size>('thumbSize', thumbSize))
      ..add(DiagnosticsProperty<Size>('liftedThumbSize', liftedThumbSize))
      ..add(DoubleProperty('tickSize', tickSize))
      ..add(DoubleProperty('tickOffset', tickOffset));
  }

  @override
  bool operator ==(Object other) =>
      other is GlassSliderMetrics &&
      other.height == height &&
      other.trackHeight == trackHeight &&
      other.thumblessTrackHeight == thumblessTrackHeight &&
      other.pressedThumblessTrackHeight == pressedThumblessTrackHeight &&
      other.thumbSize == thumbSize &&
      other.liftedThumbSize == liftedThumbSize &&
      other.tickSize == tickSize &&
      other.tickOffset == tickOffset;

  @override
  int get hashCode => Object.hash(
    height,
    trackHeight,
    thumblessTrackHeight,
    pressedThumblessTrackHeight,
    thumbSize,
    liftedThumbSize,
    tickSize,
    tickOffset,
  );
}
