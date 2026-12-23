import 'package:apple_liquid_glass/motion/input.dart';
import 'package:flutter/painting.dart';

/// The size of the region the inputs of [pointerDown], [pointerMove] and
/// [pointerUp] land in.
const regionSize = Size(100, 40);

/// The middle of a region of [regionSize].
const regionCenter = Offset(50, 20);

/// The first pointer down at [position] in a region of [regionSize].
PointerDownInput pointerDown(
  double time,
  Offset position, {
  Set<Axis> scroll = const {},
  TextDirection textDirection = TextDirection.ltr,
}) => PointerDownInput(
  time: time,
  pointer: 1,
  position: position,
  regionSize: regionSize,
  scrollAxes: scroll,
  textDirection: textDirection,
);

/// The first pointer moved to [position] in a region of [regionSize] at the
/// origin.
PointerMoveInput pointerMove(double time, Offset position) => PointerMoveInput(
  time: time,
  pointer: 1,
  position: position,
  regionBox: Offset.zero & regionSize,
);

/// The first pointer lifted at [position] with [velocity], the region at
/// [box] (at the origin, of [regionSize], by default).
PointerUpInput pointerUp(
  double time,
  Offset position, {
  Offset velocity = Offset.zero,
  Rect? box,
}) => PointerUpInput(
  time: time,
  pointer: 1,
  position: position,
  regionBox: box ?? Offset.zero & regionSize,
  velocity: velocity,
);
