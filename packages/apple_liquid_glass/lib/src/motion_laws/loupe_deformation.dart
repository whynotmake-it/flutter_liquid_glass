import 'dart:ui';

import 'package:apple_liquid_glass/motion/animation.dart';
import 'package:apple_liquid_glass/src/motion_laws/flex_integrator.dart';
import 'package:apple_liquid_glass/src/motion_laws/flex_interaction.dart';
import 'package:apple_liquid_glass/src/motion_laws/flex_spec.dart';
import 'package:meta/meta.dart';

/// The deformation of a loupe that moves along a track, by UIKit's flex
/// movement law for a loupe of its size ([FlexSpec.loupeForSize]): the
/// filter over its visible position ([FlexIntegrator]) and the three
/// channels the law drives, its scale along and across the track and its
/// drift along it.
///
/// The host owns the channels, with their springs and rests, and steps the
/// filter once per frame of its loop.
@internal
final class LoupeDeformation({
  /// The scale along the track.
  required final MotionValue<double> scaleX,

  /// The scale across the track.
  required final MotionValue<double> scaleY,

  /// The drift along the track.
  required final MotionValue<double> drift,
}) {
  /// Drives [scaleX], [scaleY] and [drift], which the host owns.
  this;

  final FlexIntegrator _filter = FlexIntegrator();
  Size? _loupeSize;
  FlexSpec _loupe = FlexSpec.smallLoupe;

  /// How far the loupe shows shifted along the track at time [t]: the
  /// drift times the scale, as UIKit scales the drifted surface
  /// ([FlexValues.lean]).
  double shiftAt(double t) => drift.valueAt(t) * scaleX.valueAt(t);

  /// Whether the filter has a position: once primed by [reset] or stepped.
  bool get primed => _filter.pf != null;

  /// Feeds the filter the visible position of the previous frame, [frame]
  /// seconds per frame.
  void step(double previousVisible, double frame) =>
      _filter.step(previousVisible, frame);

  /// Sends the channels at time [t] toward the law's targets for a loupe
  /// [size] moving as the filter last read, or toward rest when [reduced].
  void retarget(double t, {required Size size, required bool reduced}) {
    if (reduced) {
      scaleX.retarget(t, 1);
      scaleY.retarget(t, 1);
      drift.retarget(t, 0);
      return;
    }
    if (size != _loupeSize) {
      _loupeSize = size;
      _loupe = FlexSpec.loupeForSize(size);
    }
    final v = FlexInteraction.withMovement(
      FlexInteraction.rest,
      spec: _loupe,
      size: size,
      acceleration: Offset(_filter.af, 0),
      velocity: Offset(_filter.vf, 0),
    );
    scaleX.retarget(t, v.scaleX);
    scaleY.retarget(t, v.scaleY);
    drift.retarget(t, v.driftX);
  }

  /// Whether the channels rest undeformed at [t]: their targets and their
  /// values within their rests of none.
  bool restsUndeformedAt(double t) =>
      (scaleX.target - 1).abs() < scaleX.restDistance &&
      (scaleY.target - 1).abs() < scaleY.restDistance &&
      drift.target.abs() < drift.restDistance &&
      scaleX.restsAt(t) &&
      scaleY.restsAt(t) &&
      drift.restsAt(t);

  /// Primes the filter at rest on [position], the channels as they are.
  void prime(double position) => _filter.reset(position);

  /// Snaps the channels undeformed at [t] and primes the filter at rest on
  /// [position].
  void reset(double t, double position) {
    _filter.reset(position);
    scaleX.snap(t, 1);
    scaleY.snap(t, 1);
    drift.snap(t, 0);
  }
}

/// Shared frame-stepped [MotionLoop] for loupe deformation motions
/// (`LensMotion` and `SmallLensMotion`).
@internal
final class LensDeformationLoop({
  /// Advances one frame at `t`; returns true while another frame is needed.
  required final bool Function(double t) onStep,

  /// Called when the loop settles into rest.
  required final VoidCallback onRest,
}) extends MotionLoop {
  /// Creates a loop delegating each step to [onStep] and rest snap to [onRest].
  this;

  @override
  bool step(double t) => onStep(t);

  @override
  void restFrom(double t) {
    super.restFrom(t);
    onRest();
  }
}
