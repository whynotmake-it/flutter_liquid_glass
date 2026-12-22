import 'package:flutter/rendering.dart';
import 'package:liquid_glass_renderer/src/painting/screen_place.dart';
import 'package:meta/meta.dart';

/// How a site's coordinates lie on the screen, which [toScreen] takes them
/// to, in logical pixels: what its ask is made from, and where it draws the
/// copy that serves it.
@internal
@immutable
final class const SitePlacement._(
  /// What takes them to the screen.
  final Matrix4 toScreen,

  /// Whether they are shifted, scaled or turned there.
  final ScreenPlace place,
) {
  /// The placement of coordinates [toScreen] takes to the screen.
  factory SitePlacement(Matrix4 toScreen) =>
      SitePlacement._(toScreen, ScreenPlace.of(toScreen));

  /// The one scale a blur follows there ([Scaled.blurScale]), or null where
  /// there is none.
  double? get scale => switch (place) {
    Shifted() => 1,
    Scaled(:final blurScale) => blurScale,
    Turned() => null,
  };

  /// The rect of the screen that [local] covers.
  Rect shown(Rect local) => switch (place) {
    Shifted(:final offset) => local.shift(offset),
    Scaled() || Turned() => MatrixUtils.transformRect(toScreen, local),
  };

  /// The screen's logical coordinates in the site's, in a matrix of the
  /// caller's own.
  Matrix4 toLocal() => switch (place) {
    Shifted(:final offset) => Matrix4.translationValues(
      -offset.dx,
      -offset.dy,
      0,
    ),
    Scaled() || Turned() => Matrix4.inverted(toScreen),
  };

  @override
  bool operator ==(Object other) =>
      other is SitePlacement &&
      other.place == place &&
      (place is Shifted || other.toScreen == toScreen);

  @override
  int get hashCode => place.hashCode;
}
