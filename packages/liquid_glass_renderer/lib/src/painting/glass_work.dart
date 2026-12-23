import 'package:flutter/foundation.dart';
import 'package:liquid_glass_renderer/src/painting/liquid_glass_pass_work.dart';

/// What a frame did beyond its plan, counted where it happens.
///
/// A renderer adds one to a count each time it does that work, in debug and
/// profile builds; a frame's report reads the counts and starts them again
/// from zero. The counts run from the end of the last reported frame to the
/// end of this one, so they hold what paint recorded and what the scene
/// added too.
@internal
abstract final class GlassWork {
  /// Image filters made.
  static int filters = 0;

  /// Pictures recorded for glass.
  static int pictures = 0;

  /// Images drawn for reads.
  static int images = 0;

  /// Layers a read added again to the scene.
  static int replayed = 0;

  /// Filtered layers the image copies of a frame were drawn in.
  static int blurLayers = 0;

  /// Repaints the frame's planner asked for.
  static int marks = 0;

  /// Those of [marks] asked after paint, which land a frame late: the glass
  /// shows its content where it is now and its silhouette, shadows and clip
  /// where they were for one frame.
  static int lateMarks = 0;

  /// What the frame's glass passes drew once, by kind: the images its reads
  /// drew. What a layer of the scene draws every frame the scene holds it is
  /// counted into that layer's own work ([countInto]).
  static final Map<LiquidGlassPassKind, LiquidGlassPassWork> passes = {};

  static Map<LiquidGlassPassKind, LiquidGlassPassWork> _counting = passes;

  /// Adds [work] of [kind] to [passes], or to the work [countInto] counts.
  static void addPass(LiquidGlassPassKind kind, LiquidGlassPassWork work) =>
      _counting[kind] = (_counting[kind] ?? const LiquidGlassPassWork()) + work;

  /// Runs [body], which adds a layer to a scene, counting what it adds into
  /// [into], emptied first: what the layer draws every frame the scene holds
  /// it, which a frame that keeps the layer draws again though it adds
  /// nothing.
  static T countInto<T>(
    Map<LiquidGlassPassKind, LiquidGlassPassWork> into,
    T Function() body,
  ) {
    if (kReleaseMode) return body();
    final outer = _counting;
    into.clear();
    _counting = into;
    try {
      return body();
    } finally {
      _counting = outer;
    }
  }

  /// Starts every count again from zero.
  static void clear() {
    passes.clear();
    filters = 0;
    pictures = 0;
    images = 0;
    replayed = 0;
    blurLayers = 0;
    marks = 0;
    lateMarks = 0;
  }
}
