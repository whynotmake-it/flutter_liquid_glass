import 'dart:ui';

import 'package:meta/meta.dart';

/// Whether [a] and [b] share any area.
@internal
bool meets(Rect a, Rect b) => !a.isEmpty && !b.isEmpty && a.overlaps(b);

/// Whether [outer] holds all of [inner].
@internal
bool encloses(Rect outer, Rect inner) =>
    outer.left <= inner.left &&
    outer.top <= inner.top &&
    outer.right >= inner.right &&
    outer.bottom >= inner.bottom;

/// How far off a move two places may lie and still count as moved by it, in
/// logical pixels: what adding offsets rounds off.
@internal
const double moveSlack = 1e-5;

/// [value], a place on the screen, without what moving there and back rounded
/// off, so that what is drawn from it stays equal: far less than any pixel
/// shows.
@internal
double steady(double value) => (value * _steps).roundToDouble() / _steps;

const double _steps = 1048576;

/// [offset] with both its places [steady].
@internal
Offset steadyOffset(Offset offset) =>
    Offset(steady(offset.dx), steady(offset.dy));

/// [size] with both its sides [steady].
@internal
Size steadySize(Size size) => Size(steady(size.width), steady(size.height));

/// [rect] with all its places [steady].
@internal
Rect steadyRect(Rect rect) => Rect.fromLTRB(
  steady(rect.left),
  steady(rect.top),
  steady(rect.right),
  steady(rect.bottom),
);

/// Whether [now] is [was] moved by [by].
@internal
bool isMoveOf(Rect now, Rect was, Offset by) =>
    (now.left - was.left - by.dx).abs() <= moveSlack &&
    (now.top - was.top - by.dy).abs() <= moveSlack &&
    (now.right - was.right - by.dx).abs() <= moveSlack &&
    (now.bottom - was.bottom - by.dy).abs() <= moveSlack;
