import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:liquid_glass_renderer/src/plan/impeller.dart';
import 'package:meta/meta.dart';

/// Filter layers that start at a corner of their own and keep their size
/// whatever they hold: the layers a filter reads by fragments counted from
/// the layer's corner, as glass reads a copy and its levels are drawn under
/// it. The only code that pins a layer so.
///
/// Impeller sizes a layer by what is drawn in it. A pinned layer's first
/// draw is a clear over all of it, which Impeller takes as the clear colour
/// of the layer's pass, so it draws nothing. It is one draw: a scene
/// recorded with an R-tree, as macOS records it, sizes a layer by those
/// draws of a picture that meet the clip alone, so a pin of a pixel at two
/// corners would lose the one past the clip and shrink to what it holds.
///
/// A clip still cuts a pinned layer as [ImpellerLayers.keepsPinnedWhole] tells.
/// What the layer holds is clipped to its pin, so that what Impeller weighs
/// against that clip is the pin alone: a blur inside grows what the layer
/// holds past it, the clip cut a layer it would have kept whole, and the
/// layer started at the clip's pixel instead of its own, a column aside
/// (read_source_fuzz_test).
abstract final class PinnedLayers {
  /// Pushes a layer filtered by [filter] onto [builder] that starts at
  /// [origin] and is [size] large, in the coordinates [builder] draws in.
  /// End it with [pop].
  static void push(
    ui.SceneBuilder builder,
    ui.ImageFilter filter,
    Offset origin,
    Size size,
  ) {
    builder
      ..pushImageFilter(filter)
      ..addPicture(origin, pinOf(size))
      ..pushClipRect(origin & _pinned(size), clipBehavior: Clip.hardEdge);
  }

  /// Ends what [push] began.
  static void pop(ui.SceneBuilder builder) => builder
    ..pop()
    ..pop();

  static Size _pinned(Size size) => Size(
    size.width + ImpellerLayers.pinPast,
    size.height + ImpellerLayers.pinPast,
  );

  static final _pins = <Size, ui.Picture>{};
  static final _made = Expando<bool>();

  /// The picture that pins a layer of [size]: the layer cleared whole.
  /// Chrome keeps its few sizes across frames.
  @visibleForTesting
  static ui.Picture pinOf(Size size) {
    if (_pins[size] case final held?) return held;
    if (_pins.length >= 32) {
      for (final picture in _pins.values) {
        picture.dispose();
      }
      _pins.clear();
    }
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(
      Offset.zero & _pinned(size),
      Paint()..blendMode = BlendMode.clear,
    );
    final pin = recorder.endRecording();
    _made[pin] = true;
    return _pins[size] = pin;
  }

  /// Whether [picture] pins a layer.
  @visibleForTesting
  static bool isPin(ui.Picture picture) => _made[picture] ?? false;
}

/// Pinned layers one inside the other, each filtered by one of [filters],
/// the first outermost: what is drawn until [pop] comes out through all of
/// them.
///
/// A layer a filter, not one layer with them all: each is then cut by a clip
/// above it as what it filters is, where the second of two filters on one
/// layer takes what the first left for the whole of it.
@internal
base class PinnedPasses {
  /// Creates the passes of [filters].
  const PinnedPasses(this.filters);

  /// The filters, outermost first.
  final List<ui.ImageFilter> filters;

  /// Pushes the layers, each pinned to [size] from [origin].
  void push(ui.SceneBuilder builder, Offset origin, Size size) {
    for (final filter in filters) {
      PinnedLayers.push(builder, filter, origin, size);
    }
  }

  /// Ends what [push] began.
  void pop(ui.SceneBuilder builder) {
    for (var i = 0; i < filters.length; i++) {
      PinnedLayers.pop(builder);
    }
  }
}
